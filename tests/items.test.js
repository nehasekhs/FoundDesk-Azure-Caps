const test = require("node:test");
const assert = require("node:assert/strict");

const {
  DEFAULT_REVIEW_DATE,
  validDate,
  initialItems,
  summarize,
  getItemAgeDays,
  getAgingItems,
  filterItems,
  registerItem,
  toggleReturn
} = require("../site/items.js");

const sample = {
  description: "Blue water bottle",
  location: "Library",
  category: "Accessories",
  foundDate: "2026-12-28"
};

test("six seed items and independent copies", () => {
  const items = initialItems();
  assert.deepEqual(summarize(items), {
    total: 6,
    unclaimed: 4,
    returned: 2
  });

  items[0].status = "Returned";
  assert.equal(initialItems()[0].status, "Unclaimed");
});

test("category, location and case-insensitive ID filters", () => {
  assert.deepEqual(
    filterItems(initialItems(), "Stationery", " library ").map(item => item.id),
    ["F101"]
  );
  assert.equal(filterItems(initialItems(), "", "f103").length, 1);
});

test("register creates new unclaimed item without mutating old records", () => {
  const items = initialItems();
  const next = registerItem(items, sample);

  assert.equal(next.at(-1).id, "F107");
  assert.deepEqual(summarize(next), {
    total: 7,
    unclaimed: 5,
    returned: 2
  });
  assert.equal(items.length, 6);
});

test("reject blank, unknown category and invalid calendar date", () => {
  assert.throws(() =>
    registerItem(initialItems(), { ...sample, description: " " })
  );
  assert.throws(() =>
    registerItem(initialItems(), { ...sample, category: "Unknown" })
  );
  assert.throws(() =>
    registerItem(initialItems(), { ...sample, foundDate: "2026-02-30" })
  );
});

test("valid dates check real calendar dates", () => {
  assert.equal(validDate("2024-02-29"), true);
  assert.equal(validDate("2026-02-29"), false);
  assert.equal(validDate("12/28/2026"), false);
});

test("mark returned and undo restores summary", () => {
  const items = toggleReturn(initialItems(), "F101");

  assert.deepEqual(summarize(items), {
    total: 6,
    unclaimed: 3,
    returned: 3
  });
  assert.deepEqual(summarize(toggleReturn(items, "F101")), {
    total: 6,
    unclaimed: 4,
    returned: 2
  });
});

test("V2 defaults the review date and includes items at least seven UTC days old", () => {
  assert.equal(DEFAULT_REVIEW_DATE, "2026-12-28");
  const due = getAgingItems(initialItems(), DEFAULT_REVIEW_DATE);

  assert.deepEqual(due.map(item => item.id), ["F101", "F102"]);
  assert.deepEqual(due.map(item => item.ageDays), [10, 8]);
});

test("V2 uses whole UTC calendar days regardless of local timezone", () => {
  assert.equal(getItemAgeDays("2026-12-21", "2026-12-28"), 7);
  assert.equal(getItemAgeDays("2026-12-27", "2026-12-28"), 1);
  assert.equal(getItemAgeDays("2026-12-29", "2026-12-28"), -1);
});

test("V2 excludes returned, recent and future-dated items from review due", () => {
  const items = [
    ...initialItems(),
    { ...sample, id: "F107", foundDate: "2026-12-29", status: "Unclaimed" }
  ];
  const due = getAgingItems(items, DEFAULT_REVIEW_DATE);

  assert.deepEqual(due.map(item => item.id), ["F101", "F102"]);
  assert.equal(due.some(item => item.id === "F105"), false);
  assert.equal(due.some(item => item.id === "F106"), false);
  assert.equal(due.some(item => item.id === "F103"), false);
  assert.equal(due.some(item => item.id === "F107"), false);
  assert.equal(getItemAgeDays("2026-12-29", DEFAULT_REVIEW_DATE), -1);
});

test("V2 counts the exact seven-day threshold and updates with the review date", () => {
  const items = initialItems();

  assert.equal(getAgingItems(items, "2026-12-27").length, 2);
  assert.deepEqual(
    getAgingItems(items, "2026-12-27").map(item => item.ageDays),
    [9, 7]
  );
  assert.equal(getAgingItems(items, "2026-12-26").length, 1);
  assert.deepEqual(
    getAgingItems(items, "2026-12-26").map(item => item.id),
    ["F101"]
  );
});

test("V2 review-due filtering combines with category and text search", () => {
  const items = initialItems();
  const dueCount = getAgingItems(items, DEFAULT_REVIEW_DATE).length;

  assert.deepEqual(
    filterItems(items, "Stationery", "Library", true, DEFAULT_REVIEW_DATE)
      .map(item => item.id),
    ["F101"]
  );
  assert.equal(dueCount, 2);
  assert.equal(
    filterItems(items, "Accessories", "Library", true, DEFAULT_REVIEW_DATE).length,
    0
  );
});

test("V2 review count changes when an old item is registered, returned and restored", () => {
  const items = initialItems();
  const oldItem = {
    ...sample,
    foundDate: "2026-12-21"
  };
  const registered = registerItem(items, oldItem);

  assert.equal(getAgingItems(items, DEFAULT_REVIEW_DATE).length, 2);
  assert.equal(getAgingItems(registered, DEFAULT_REVIEW_DATE).length, 3);

  const returned = toggleReturn(registered, "F107");
  assert.equal(getAgingItems(returned, DEFAULT_REVIEW_DATE).length, 2);

  const restored = toggleReturn(returned, "F107");
  assert.equal(getAgingItems(restored, DEFAULT_REVIEW_DATE).length, 3);
});

test("V2 rejects invalid review dates, found dates and thresholds", () => {
  assert.throws(() => getAgingItems(initialItems(), "2026-02-30"));
  assert.throws(() => getAgingItems(initialItems(), DEFAULT_REVIEW_DATE, -1));
  assert.throws(() => getItemAgeDays("2026-02-30", DEFAULT_REVIEW_DATE));
});
