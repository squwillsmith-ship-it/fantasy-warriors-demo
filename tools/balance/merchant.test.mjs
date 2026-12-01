import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
const require=createRequire(import.meta.url),M=require('../../merchant.js');
let seed=42,checks=0;
const random=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};
const check=(ok,message)=>{assert.ok(ok,message);checks++};
const flags=M.data.nodes.map(n=>n.id);
for(let k=0;k<500;k++){
 const t=k%5+1,shop=M.roll({tiers:Array.from({length:t},(_,i)=>i),slots:3+k%4,flags:k%2?flags:[]},random);
 check(shop.offers[0].packIndex===0&&M.price(shop.offers[0],shop)<=2,'affordable recruit');
 if(t>1)check(shop.offers[1].packIndex===t-1,'newest anchor');
 check(shop.offers.every(o=>o.packIndex<t&&(o.other===null||o.other<t)&&M.price(o,shop)>=o.qty),'tier eligibility and price floor');
 let coins=40;
 for(let i=0;i<shop.offers.length;i++){const v=M.buy(shop,i,coins);if(v!==null){coins=v;shop.offers[i].order=i;check(M.buy(shop,i,coins)===null,'no duplicate sale')}}
 const plan=M.resolve(JSON.parse(JSON.stringify(shop)),[0,0,0,0,0],random);
 check(plan.heroes.every(id=>M.data.heroes.some(h=>h.id===id)),'valid hero');
 check(plan.pity.every(v=>v>=0&&v<=7),'pity range');
}
for(let t=0;t<5;t++){const pity=[0,0,0,0,0];for(let i=0;i<7;i++)M.draw(t,pity,()=>0);check(M.draw(t,pity,()=>0)===M.data.packs[t].rarest,'eighth draw');}
const shop=M.roll({tiers:[0,1],slots:6,flags},random);
const anchor=JSON.stringify(shop.offers[0]);const i=shop.offers.findIndex(o=>!o.anchor);
check(i>=0,'non-anchor exists');check(M.reserve(shop,i),'reserve');const reserved=JSON.stringify(shop.offers[i]);
check(M.reroll(shop,40,random)===40,'free reroll');check(JSON.stringify(shop.offers[0])===anchor,'anchor preserved');check(JSON.stringify(shop.offers[i])===reserved,'reservation preserved');
check(M.buy(shop,i,40)!==null,'purchase reserved');const sold=JSON.stringify(shop.offers[i]);M.reroll(shop,40,random);check(JSON.stringify(shop.offers[i])===sold,'sold remains locked');
console.log(checks+' merchant assertions passed');

// Curated Shelf is distinct from individual contract/commission anchors.
check(M.data.nodes.find(n=>n.id==='R-M19').cost===4,'curated price');
for(let k=0;k<200;k++){
 const stock=M.roll({tiers:[0,1,2,3,4],slots:6,flags,commission:'dragonkin'},random);
 const curated=stock.offers.find(o=>o.anchor==='curated');
 check(stock.offers.length===6,'curated does not increase capacity');
 check(curated&&curated.qty>1,'curated independently guarantees bulk with commission');
 check(stock.offers.some(o=>o.anchor==='commission'&&o.heroId==='dragonkin'),'commission preserved');
 const before=JSON.stringify(curated);M.reroll(stock,40,random);
 check(JSON.stringify(stock.offers.find(o=>o.anchor==='curated'))===before,'curated anchor preserved');
}
const onlyIndividual=M.roll({tiers:[0,1],slots:6,flags:['R-M01','R-M10','R-M11','R-M18','R-M19']},random);
check(onlyIndividual.offers.some(o=>o.anchor==='curated'&&o.type==='individual'),'individual-only curated fallback');
const locked=M.roll({tiers:[0,1],slots:6,flags:['R-M01','R-M18','R-M19']},random);
check(!locked.offers.some(o=>o.type!=='standard'),'curated never bypasses locked products');
console.log(checks+' merchant assertions passed (including curated regressions)');

// Audit: one-slot access and finite rerolls; no artificial six-slot ceiling.
for(let slots=1;slots<=10;slots++)for(let tier=1;tier<=5;tier++)for(let k=0;k<100;k++){
 const coins=2+k%8,tiers=Array.from({length:tier},(_,i)=>i),stock=M.roll({tiers,slots,coins,flags:[]},random);
 check(stock.offers.length===slots,'capacity preserved');
 check(M.price(stock.offers[0],stock)<=coins,'affordable opening');
 check(stock.offers.every(o=>tiers.includes(o.packIndex)),'eligible tiers');
}
const single=M.roll({tiers:[0,1,2],slots:1,coins:4,flags:['R-M02']},random);
check(single.offers[0].packIndex===2,'newest affordable tier');
check(M.canReroll(single,4),'single-slot reroll available');
check(M.reroll(single,4,random)===4&&single.offers[0].packIndex!==2,'single-slot reroll changes pack');
check(M.reroll(single,4,random)===null,'no unlimited rerolls');
const paid=M.roll({tiers:[0,1],slots:1,coins:2,flags:['R-M06']},random);
check(!M.canReroll(paid,2),'paid reroll cannot leave unaffordable sole slot');
console.log(checks+' merchant assertions passed (including audit regressions)');
