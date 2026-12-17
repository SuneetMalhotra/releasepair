// Discover pages: links on release A's start page (after sign-in), same origin, capped at CRAWL_MAX (default 18).
// CRAWL_DEPTH=2 also follows the links found on those pages.
const {chromium}=require('playwright'); const fs=require('fs'); const [A,start,out]=process.argv.slice(2);
const LOGIN=process.env.LOGIN?JSON.parse(fs.readFileSync(process.env.LOGIN)):null;
(async()=>{const b=await chromium.launch({args:['--no-proxy-server']});const c=await b.newContext({viewport:{width:1280,height:900}});const p=await c.newPage();
 if(LOGIN){await p.goto(A+LOGIN.path,{waitUntil:'load'});await p.waitForTimeout(2500);await p.locator(LOGIN.userSel).first().fill(LOGIN.user);await p.locator(LOGIN.passSel).first().fill(LOGIN.pass);await p.locator(LOGIN.passSel).first().press('Enter');await p.waitForTimeout(5000);}
 const seen=new Set([start]); const bad=/logout|log_out|signout|sign_out|delete|remove|destroy|download|export|restart|shutdown|quiet|\/api\/|action=logout|\.(zip|gz|png|jpe?g|svg|css|js|xml|json|ico|txt|pdf)(\?|$)|^javascript:|^mailto:|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-|\/[0-9a-f]{24}(\/|$)/i; // last alternative: skip links that carry a per-installation UUID or 24-digit hex record id (the record does not exist on release B)
 const DEPTH=+(process.env.CRAWL_DEPTH||1), MAX=+(process.env.CRAWL_MAX||18); const q=[[start,1]];
 for(const [s,d] of q){ if(seen.size>=MAX&&d>1) break;await p.goto(A+s,{waitUntil:'load'}).catch(()=>{});await p.waitForTimeout(4500);
  const hs=await p.evaluate(()=>[...document.querySelectorAll('a[href]')].map(a=>a.getAttribute('href')));
  for(const h of hs){ if(!h||bad.test(h)) continue; let u; try{u=new URL(h,p.url());}catch(e){continue;} if(u.origin!==new URL(A).origin) continue; const path=u.pathname+u.search+u.hash; if(path==='/'||path.length>120) continue; if(seen.has(path)) continue; seen.add(path); if(d<DEPTH) q.push([path,d+1]); if(seen.size>=MAX) break; } }
 fs.writeFileSync(out,JSON.stringify([...seen])); console.log('pages',seen.size); await b.close();})();
