(function(root){
"use strict";

const categories=["Stationery","Electronics","Accessories"];
const DEFAULT_REVIEW_DATE="2026-12-28";

const seed=[
  {id:"F101",description:"Blue notebook",location:"Library",category:"Stationery",foundDate:"2026-12-18",status:"Unclaimed"},
  {id:"F102",description:"Black wireless mouse",location:"Computer lab",category:"Electronics",foundDate:"2026-12-20",status:"Unclaimed"},
  {id:"F103",description:"Green pencil case",location:"Classroom",category:"Stationery",foundDate:"2026-12-26",status:"Unclaimed"},
  {id:"F104",description:"Umbrella",location:"Library",category:"Accessories",foundDate:"2026-12-27",status:"Unclaimed"},
  {id:"F105",description:"USB cable",location:"Computer lab",category:"Electronics",foundDate:"2026-12-17",status:"Returned"},
  {id:"F106",description:"Grey scarf",location:"Cafeteria",category:"Accessories",foundDate:"2026-12-22",status:"Returned"}
];

function validDate(value){
  if(typeof value!=="string"||!/^\d{4}-\d{2}-\d{2}$/.test(value))return false;
  const date=new Date(value+"T00:00:00Z");
  return !Number.isNaN(date.valueOf())&&date.toISOString().slice(0,10)===value;
}

function initialItems(){
  return seed.map(item=>({...item}));
}

function summarize(items){
  const unclaimed=items.filter(item=>item.status==="Unclaimed").length;
  return {total:items.length,unclaimed,returned:items.length-unclaimed};
}

function getItemAgeDays(foundDate,reviewDate){
  if(!validDate(foundDate)||!validDate(reviewDate)){
    throw Error("Found date and review date must be valid calendar dates.");
  }

  const foundDay=Date.parse(foundDate+"T00:00:00Z")/86400000;
  const reviewDay=Date.parse(reviewDate+"T00:00:00Z")/86400000;
  return reviewDay-foundDay;
}

function getAgingItems(items,reviewDate,minDays=7){
  if(!validDate(reviewDate)){
    throw Error("Invalid review date.");
  }
  if(!Number.isInteger(minDays)||minDays<0){
    throw Error("Minimum days must be a non-negative integer.");
  }

  return items
    .filter(item=>item.status==="Unclaimed")
    .map(item=>({
      ...item,
      ageDays:getItemAgeDays(item.foundDate,reviewDate)
    }))
    .filter(item=>item.ageDays>=minDays)
    .sort((a,b)=>b.ageDays-a.ageDays);
}

function filterItems(items,category,query,reviewDueOnly=false,reviewDate=DEFAULT_REVIEW_DATE){
  const q=query.trim().toLowerCase();
  const dueIds=reviewDueOnly?
    new Set(getAgingItems(items,reviewDate).map(item=>item.id)):
    null;

  return items.filter(item=>
    (!category||item.category===category)&&
    (!dueIds||dueIds.has(item.id))&&
    [item.description,item.location,item.id].some(value=>value.toLowerCase().includes(q))
  );
}

function registerItem(items,input){
  const description=input.description.trim();
  const location=input.location.trim();

  if(!description||description.length>80||!location||location.length>60||
     !categories.includes(input.category)||!validDate(input.foundDate)){
    throw Error("Enter valid item details and found date.");
  }

  const max=items.reduce((number,item)=>Math.max(number,Number(item.id.slice(1))||0),100);

  return [...items,{
    id:"F"+(max+1),
    description,
    location,
    category:input.category,
    foundDate:input.foundDate,
    status:"Unclaimed"
  }];
}

function toggleReturn(items,id){
  return items.map(item=>item.id===id?
    {...item,status:item.status==="Unclaimed"?"Returned":"Unclaimed"}:item
  );
}

const api={
  DEFAULT_REVIEW_DATE,
  validDate,
  initialItems,
  summarize,
  getItemAgeDays,
  getAgingItems,
  filterItems,
  registerItem,
  toggleReturn
};

if(typeof module!=="undefined"&&module.exports){
  module.exports=api;
}else{
  root.FoundDesk=api;
}

})(typeof globalThis!=="undefined"?globalThis:this);
