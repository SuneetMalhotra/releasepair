// Collect every string leaf from Grafana's own e2e selector package (pages + components).
const v=process.argv[2]; const m=require(`./v${v}/package/dist/index.js`);
const out=new Set(); const walk=(o,d=0)=>{ if(d>8||o==null) return; if(typeof o==='string'){ if(o.length>2&&o.length<120) out.add(o); return;} if(typeof o==='function'){ return;} if(typeof o==='object') for(const k of Object.keys(o)) walk(o[k],d+1); };
walk(m.selectors); require('fs').writeFileSync(`sel_${v}.json`,JSON.stringify([...out])); console.log(v,out.size);
