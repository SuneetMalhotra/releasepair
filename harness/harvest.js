// Harvest tester-style locators on release A, test them on release B.
const {chromium}=require('playwright'); const fs=require('fs');
const A=process.argv[2], B=process.argv[3], pages=JSON.parse(fs.readFileSync(process.argv[4]));
const collect=()=>{const out=[];const seen=new Set();
 const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0;};
 for(const e of document.querySelectorAll('button,a[href],input,select,textarea,[role=button],[role=link],[role=tab],[role=checkbox],[role=switch],[role=combobox],[role=menuitem]')){
  if(!vis(e))continue; const c=[];
  if(e.id&&!/^(react-select-|:r|rc-|downshift|option-|mantine-|radix-|headlessui-|mui-|ember\d|yui_|ext-gen|gwt-|__)|_aria_auto_id_|\d{3,}|[0-9a-f]{8}-[0-9a-f]{4}/.test(e.id))c.push({by:'id',value:e.id});
  const t=e.getAttribute('data-testid'); if(t)c.push({by:'css',value:`[data-testid="${t.replace(/"/g,'\\"')}"]`});
  const a=e.getAttribute('aria-label'); if(a)c.push({by:'css',value:`[aria-label="${a.replace(/"/g,'\\"')}"]`});
  const n=e.getAttribute('name'); if(n)c.push({by:'css',value:`${e.tagName.toLowerCase()}[name="${n}"]`});
  for(const l of c){const k=l.by+l.value; if(seen.has(k))continue; seen.add(k);
   const m=l.by==='id'?document.querySelectorAll('#'+CSS.escape(l.value)):document.querySelectorAll(l.value);
   if(m.length!==1)continue; // unique locators only
   out.push({locator:l,tag:e.tagName.toLowerCase(),text:(e.innerText||e.value||'').trim().slice(0,60),html:e.outerHTML.slice(0,300)});}
 } return out;};
const LOGIN=process.env.LOGIN?JSON.parse(fs.readFileSync(process.env.LOGIN)):null;
async function mkctx(b,base){const c=await b.newContext({viewport:{width:1280,height:900}}); if(LOGIN){const p=await c.newPage(); await p.goto(base+LOGIN.path,{waitUntil:'load'}); await p.waitForTimeout(2500); await p.locator(LOGIN.userSel).first().fill(LOGIN.user); await p.locator(LOGIN.passSel).first().fill(LOGIN.pass); await p.locator(LOGIN.passSel).first().press('Enter'); await p.waitForTimeout(5000); console.log('login',base,p.url()); await p.close();} return c;}
(async()=>{const b=await chromium.launch({args:['--no-proxy-server']});const res=[]; const cA=await mkctx(b,A), cB=await mkctx(b,B);
 for(const p of pages){const pa=await cA.newPage();
  await pa.goto(A+p,{waitUntil:'load',timeout:30000}).catch(()=>{});await pa.waitForTimeout(4500);
  const locs=await pa.evaluate(collect); const ua=pa.url(); await pa.close();
  const pb=await cB.newPage();
  const rb=await pb.goto(B+p,{waitUntil:'load',timeout:30000}).catch(()=>null);await pb.waitForTimeout(4500); if(rb&&rb.status()>=400){console.log(p,'SKIPPED: release B answers',rb.status());await pb.close();continue;}
  const ub=pb.url(); const nb=await pb.evaluate(()=>document.querySelectorAll('button,a[href],input,select,textarea').length);
  for(const l of locs){const sel=l.locator.by==='id'?'#'+l.locator.value.replace(/([^\w-])/g,'\\$1'):l.locator.value;
   l.page=p; l.count_after=await pb.evaluate(s=>{try{return document.querySelectorAll(s).length}catch(e){return -1}},sel); res.push(l);}
  await pb.close(); console.log(p,'A:',ua.replace(A,''),'B:',ub.replace(B,''),'locators',locs.length,'broken',locs.filter(l=>l.count_after===0).length,'B-els',nb);}
 fs.writeFileSync(process.argv[5],JSON.stringify(res,null,1)); await b.close();})();
