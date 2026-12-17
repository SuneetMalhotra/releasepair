// Test-suite locators: for each locator taken from the project's own tests at release A, record it on every
// visited page of A where it matches exactly one element, then count its matches on the same page of B.
// Output has the same shape as harvest.js, plus src. usage: node suite/harvest_suite.js A B pages.json selectors.json out.json
const {chromium}=require('playwright'); const fs=require('fs');
const [A,B,pagesF,selF,outF]=process.argv.slice(2); const pages=JSON.parse(fs.readFileSync(pagesF)), sels=JSON.parse(fs.readFileSync(selF));
const LOGIN=process.env.LOGIN?JSON.parse(fs.readFileSync(process.env.LOGIN)):null;
const probe=(sels)=>sels.map(l=>{let m=[];try{m=l.by==='id'?document.querySelectorAll('#'+CSS.escape(l.value)):document.querySelectorAll(l.value);}catch(e){return {n:-1};}
  if(m.length!==1) return {n:m.length}; const e=m[0]; const r=e.getBoundingClientRect();
  return {n:1,visible:r.width>0&&r.height>0,tag:e.tagName.toLowerCase(),text:(e.innerText||e.value||'').trim().slice(0,60),html:e.outerHTML.slice(0,300)};});
async function mkctx(b,base){const c=await b.newContext({viewport:{width:1280,height:900}}); if(LOGIN){const p=await c.newPage(); await p.goto(base+LOGIN.path,{waitUntil:'load'}); await p.waitForTimeout(2500); await p.locator(LOGIN.userSel).first().fill(LOGIN.user); await p.locator(LOGIN.passSel).first().fill(LOGIN.pass); await p.locator(LOGIN.passSel).first().press('Enter'); await p.waitForTimeout(5000); console.log('login',base,p.url()); await p.close();} return c;}
(async()=>{const b=await chromium.launch({args:['--no-proxy-server']});const res=[]; const cA=await mkctx(b,A), cB=await mkctx(b,B);
 for(const p of pages){const pa=await cA.newPage(); await pa.goto(A+p,{waitUntil:'load',timeout:30000}).catch(()=>{}); await pa.waitForTimeout(4500);
  const a=await pa.evaluate(probe,sels); await pa.close();
  const pb=await cB.newPage(); const rb=await pb.goto(B+p,{waitUntil:'load',timeout:30000}).catch(()=>null); await pb.waitForTimeout(4500);
  if(rb&&rb.status()>=400){console.log(p,'SKIPPED: release B answers',rb.status());await pb.close();continue;}
  const bb=await pb.evaluate(probe,sels); await pb.close(); let n=0,br=0;
  sels.forEach((l,i)=>{ if(a[i].n!==1||!a[i].visible) return; n++; if(bb[i].n===0) br++;
   res.push({locator:{by:l.by,value:l.value},src:l.src,tag:a[i].tag,text:a[i].text,html:a[i].html,page:p,count_after:bb[i].n}); });
  console.log(p,'suite locators',n,'broken',br);}
 fs.writeFileSync(outF,JSON.stringify(res,null,1)); await b.close();})();
