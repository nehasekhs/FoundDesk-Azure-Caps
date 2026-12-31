"use strict";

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
}=FoundDesk;

const el=id=>document.getElementById(id);
const itemsKey="founddesk-items-v1";
const reviewDateKey="founddesk-review-date-v2";

function showMessage(message){
  el("message").textContent=message;
}

function loadItems(){
  try{
    const raw=localStorage.getItem(itemsKey);
    if(!raw)return initialItems();

    const data=JSON.parse(raw);
    const valid=Array.isArray(data)&&data.every(item=>
      item&&
      ["id","description","location","category","foundDate","status"].every(key=>typeof item[key]==="string")&&
      ["Stationery","Electronics","Accessories"].includes(item.category)&&
      ["Unclaimed","Returned"].includes(item.status)&&
      validDate(item.foundDate)
    );
    if(valid)return data;

    showMessage("Saved item data was invalid; showing the sample items.");
  }catch{
    showMessage("Saved item data could not be read; showing the sample items.");
  }
  return initialItems();
}

function loadReviewDate(){
  try{
    const saved=localStorage.getItem(reviewDateKey);
    if(!saved)return DEFAULT_REVIEW_DATE;
    if(validDate(saved))return saved;
    showMessage("Saved review date was invalid; using the default review date.");
  }catch{
    showMessage("Saved review date could not be read; using the default review date.");
  }
  return DEFAULT_REVIEW_DATE;
}

let items=loadItems();

function save(){
  try{
    localStorage.setItem(itemsKey,JSON.stringify(items));
    localStorage.setItem(reviewDateKey,el("review-date").value);
  }catch{
    showMessage("Storage unavailable; changes last until reload.");
  }
}

function saveReviewDate(){
  try{
    localStorage.setItem(reviewDateKey,el("review-date").value);
  }catch{
    showMessage("Storage unavailable; the review date will reset after reload.");
  }
}

function make(tag,className,value){
  const node=document.createElement(tag);
  if(className)node.className=className;
  if(value!==undefined)node.textContent=value;
  return node;
}

function render(){
  const totals=summarize(items);
  for(const key of ["total","unclaimed","returned"]){
    el(key).textContent=totals[key];
  }

  const reviewDate=el("review-date").value;
  const list=el("items");
  list.replaceChildren();

  if(!validDate(reviewDate)){
    el("review-due-count").textContent="—";
    el("visible-count").textContent="0 items shown";
    list.append(make("p","muted","Choose a valid review as-of date to calculate ages."));
    return;
  }

  const dueItems=getAgingItems(items,reviewDate);
  const dueIds=new Set(dueItems.map(item=>item.id));
  el("review-due-count").textContent=dueItems.length;

  const visible=filterItems(
    items,
    el("category").value,
    el("search").value,
    el("review-due-only").checked,
    reviewDate
  );
  el("visible-count").textContent=`${visible.length} ${visible.length===1?"item":"items"} shown`;

  if(!visible.length){
    list.append(make("p","muted","No matching items."));
    return;
  }

  for(const item of visible){
    const card=make("article","item");
    const details=make("div");
    const tags=make("div","tags");
    tags.append(
      make("span","tag",item.category),
      make("span","tag "+item.status.toLowerCase(),item.status)
    );
    if(dueIds.has(item.id)){
      tags.append(make("span","tag review-due","Review due"));
    }

    const ageDays=getItemAgeDays(item.foundDate,reviewDate);
    const ageLabel=ageDays<0?
      `Found ${Math.abs(ageDays)} ${Math.abs(ageDays)===1?"day":"days"} after review date`:
      `Age ${ageDays} ${ageDays===1?"day":"days"} as of ${reviewDate}`;

    details.append(
      tags,
      make("h3","",item.description),
      make("p","",`${item.id} · ${item.location} · Found ${item.foundDate}`),
      make("p",ageDays<0?"future-date":"item-age",ageLabel)
    );

    const action=make(
      "button",
      item.status==="Returned"?"secondary":"",
      item.status==="Unclaimed"?"Mark returned":"Undo return"
    );
    action.type="button";
    action.setAttribute("aria-label",`${action.textContent} ${item.id}`);
    action.addEventListener("click",()=>{
      items=toggleReturn(items,item.id);
      showMessage(item.id+" updated.");
      save();
      render();
    });

    card.append(details,action);
    list.append(card);
  }
}

el("review-date").value=loadReviewDate();
el("review-date").addEventListener("change",()=>{
  if(!validDate(el("review-date").value)){
    showMessage("Enter a valid review as-of date.");
    render();
    return;
  }
  showMessage("Review date updated.");
  saveReviewDate();
  render();
});

el("register").addEventListener("submit",event=>{
  event.preventDefault();
  try{
    items=registerItem(items,{
      description:el("description").value,
      location:el("location").value,
      category:el("new-category").value,
      foundDate:el("found-date").value
    });
    showMessage("Item "+items.at(-1).id+" registered.");
    el("register").reset();
    save();
    render();
  }catch(error){
    showMessage(error.message);
  }
});

el("category").addEventListener("change",render);
el("search").addEventListener("input",render);
el("review-due-only").addEventListener("change",render);

el("reset").addEventListener("click",()=>{
  items=initialItems();
  el("category").value="";
  el("search").value="";
  el("review-due-only").checked=false;
  el("review-date").value=DEFAULT_REVIEW_DATE;
  el("register").reset();
  showMessage("Demo reset.");
  save();
  render();
});

fetch("version.json",{cache:"no-store"})
  .then(response=>{
    if(!response.ok)throw Error(`Version request failed with HTTP ${response.status}.`);
    return response.json();
  })
  .then(version=>{
    el("release").textContent="Release "+version.version;
  })
  .catch(error=>{
    el("release").textContent="Release unavailable";
    showMessage(error.message);
  });

render();
