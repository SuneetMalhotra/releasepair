// Similo-style weighted-attribute relocator, re-implemented from the description in Nass et al. (arXiv:2208.00677).
// 14 properties; weights 1.5 for tag,id,name,visible text,neighbor texts and 0.5 for the rest; highest score wins; no threshold.
// Choices the paper leaves open (documented in the paper's threats section): area/shape similarity = min/max ratio;
// location = max(0, 1 - d/100); neighbor texts = words of visible elements whose box lies within 50px, overlap / max word count.
const {chromium}=require('playwright'); const fs=require('fs');
const [scen,A,B,out]=process.argv.slice(2); const S=JSON.parse(fs.readFileSync(scen));
const LOGIN=process.env.LOGIN?JSON.parse(fs.readFileSync(process.env.LOGIN)):null;
const cap=fs.readFileSync(__dirname+'/harness/src/main/resources/capture.js','utf8').replace(/return\s+JSON\.stringify\(captureInPage\(arguments\[0\]\)\);?\s*$/,'');
const lib=`${cap}
window.captureInPage=captureInPage;
window.__props=function(e){const r=e.getBoundingClientRect();const tag=e.tagName.toLowerCase();const type=(e.getAttribute('type')||'').toLowerCase();const cls=e.getAttribute('class')||'';
 const xp=(el,useId)=>{const parts=[];for(let n=el;n&&n.nodeType===1;n=n.parentElement){if(useId&&n.id){parts.unshift('//*[@id="'+n.id+'"]');return parts.join('/');}let i=1;for(let s=n.previousElementSibling;s;s=s.previousElementSibling)if(s.tagName===n.tagName)i++;parts.unshift(n.tagName.toLowerCase()+'['+i+']');}return '/'+parts.join('/');};
 const vt=((e.innerText||'').trim()||e.value||e.getAttribute('placeholder')||'').toString().trim().slice(0,200);
 const isB=tag==='button'||(tag==='input'&&['button','submit','reset'].includes(type))||(tag==='a'&&/btn|button/i.test(cls))?'yes':'no';
 return {tag,cls,name:e.getAttribute('name')||'',id:e.id||'',href:e.getAttribute('href')||'',alt:e.getAttribute('alt')||'',xpath:xp(e,false),idxpath:xp(e,true),isButton:isB,x:r.left+scrollX,y:r.top+scrollY,w:r.width,h:r.height,vt,box:[r.left+scrollX,r.top+scrollY,r.right+scrollX,r.bottom+scrollY]};};
window.__all=function(){const out=[];for(const e of document.querySelectorAll('input,textarea,button,select,a,h1,h2,h3,h4,h5,h6,li,span,div,p,th,td,label,svg,img')){const r=e.getBoundingClientRect();if(r.width<=0||r.height<=0)continue;const st=getComputedStyle(e);if(st.visibility==='hidden'||st.display==='none')continue;out.push(e);}return out;};
window.__neigh=function(p,all){const w=[];for(const q of all){if(!q.vt||q.vt.length>60)continue;const b=q.box;if(b[2]<p.box[0]-50||b[0]>p.box[2]+50||b[3]<p.box[1]-50||b[1]>p.box[3]+50)continue;for(const x of q.vt.toLowerCase().split(/\\s+/))if(x)w.push(x);}return [...new Set(w)].slice(0,60);};
window.__lev=function(a,b){a=a.slice(0,200);b=b.slice(0,200);if(a===b)return 0;const m=a.length,n=b.length;if(!m)return n;if(!n)return m;let p=Array.from({length:n+1},(_,i)=>i);for(let i=1;i<=m;i++){const c=[i];for(let j=1;j<=n;j++)c[j]=Math.min(p[j]+1,c[j-1]+1,p[j-1]+(a[i-1]===b[j-1]?0:1));p=c;}return p[n];};
window.__sim=function(t,c){const eq=(a,b)=>a&&b&&a.toLowerCase()===b.toLowerCase()?1:0;const ned=(a,b)=>!a||!b?0:1-__lev(a,b)/Math.max(a.length,b.length);const ratio=(a,b)=>a>0&&b>0?Math.min(a,b)/Math.max(a,b):0;
 const d=Math.hypot(t.x-c.x,t.y-c.y);const tn=new Set(t.neigh||[]),cn=c.neigh||[];const common=cn.filter(x=>tn.has(x)).length;const nt=Math.max(tn.size,cn.length)?common/Math.max(tn.size,cn.length):0;
 return 1.5*eq(t.tag,c.tag)+1.5*eq(t.id,c.id)+1.5*eq(t.name,c.name)+1.5*ned(t.vt,c.vt)+1.5*nt+0.5*ned(t.cls,c.cls)+0.5*ned(t.href,c.href)+0.5*ned(t.alt,c.alt)+0.5*ned(t.xpath,c.xpath)+0.5*ned(t.idxpath,c.idxpath)+0.5*eq(t.isButton,c.isButton)+0.5*Math.max(0,1-d/100)+0.5*ratio(t.w*t.h,c.w*c.h)+0.5*ratio(t.w/(t.h||1),c.w/(c.h||1));};`;
async function mkctx(b,base){const c=await b.newContext({viewport:{width:1280,height:900}});await c.addInitScript(lib);if(LOGIN){const p=await c.newPage();await p.goto(base+LOGIN.path,{waitUntil:'load'});await p.waitForTimeout(2500);await p.locator(LOGIN.userSel).first().fill(LOGIN.user);await p.locator(LOGIN.passSel).first().fill(LOGIN.pass);await p.locator(LOGIN.passSel).first().press('Enter');await p.waitForTimeout(5000);await p.close();}return c;}
(async()=>{const b=await chromium.launch({args:['--no-proxy-server']});const cA=await mkctx(b,A),cB=await mkctx(b,B);const res=[];let pa,pb,cur=null;
 for(const s of S){const sel=s.locator.by==='id'?'#'+s.locator.value.replace(/([^\w-])/g,'\\$1'):s.locator.value;const r={id:s.id,page:s.page,locator:s.locator};
  try{ if(cur!==s.page){if(pa)await pa.close();if(pb)await pb.close();pa=await cA.newPage();pb=await cB.newPage();await pa.goto(A+s.page,{waitUntil:'load',timeout:30000}).catch(()=>{});await pb.goto(B+s.page,{waitUntil:'load',timeout:30000}).catch(()=>{});await pa.waitForTimeout(4500);await pb.waitForTimeout(4500);cur=s.page;}
   const t=await pa.evaluate(sel=>{const e=document.querySelector(sel);if(!e)return null;if(!window.__ta)window.__ta=__all().map(__props).filter(q=>q.vt&&q.vt.length<=60);const p=__props(e);p.neigh=__neigh(p,window.__ta);return {p,fp:captureInPage(e),html:e.outerHTML};},sel);
   if(!t){r.status='not_found_on_A';res.push(r);continue;}
   const h=await pb.evaluate(t=>{if(!window.__c){const els=__all();const ps=els.map(__props);const tx=ps.filter(q=>q.vt&&q.vt.length<=60);ps.forEach(c=>{c.neigh=__neigh(c,tx);});window.__c={els,ps};}const {els,ps}=window.__c;let best=-1,bi=-1,second=-1;ps.forEach((c,i)=>{const sc=__sim(t,c);if(sc>best){second=best;best=sc;bi=i;}else if(sc>second)second=sc;});if(bi<0)return null;const e=els[bi];return {score:best,second,n:els.length,fp:captureInPage(e),html:e.outerHTML.slice(0,1500)};},t.p);
   r.status='ok';r.before_fp=t.fp;r.before_html=t.html.slice(0,1500);r.healed=!!h;if(h){r.after_fp=h.fp;r.after_html=h.html;r.similo_score=h.score;r.similo_second=h.second;r.candidates=h.n;}
  }catch(e){r.status='error';r.error=String(e).slice(0,200);}
  res.push(r);fs.writeFileSync(out,JSON.stringify(res,null,1));console.log('SIM',r.id,r.status,r.similo_score?.toFixed(2),'|',r.before_fp?.role,JSON.stringify(r.before_fp?.name),'->',r.after_fp?.role,JSON.stringify(r.after_fp?.name));}
 fs.writeFileSync(out,JSON.stringify(res,null,1));await b.close();})();
