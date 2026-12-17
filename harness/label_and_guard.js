const fs=require('fs'); const {compare}=require((process.env.HEALGUARD||require('os').homedir()+'/Desktop/healguard')+'/dist/compare.js');
const runs=JSON.parse(fs.readFileSync('raw/grafana_9.5.21_to_11.3.0_healenium.json'));
// Provisional first-pass labels by one labeller (function of healed element vs original). To be re-labelled by two people.
const wrong=new Set([5,7,8,9,11,13,14,15,19,21,24,28,29,30,31,32,33,34,37,38,41,43,44,45,46,47,48,49,51].map(n=>'g'+String(n).padStart(3,'0')));
const unsure=new Set([16,17].map(n=>'g'+String(n).padStart(3,'0')));
const rows=runs.filter(r=>r.status==='ok').map(r=>{const c=r.healed?compare(r.before_fp,r.after_fp):null;
 return {id:r.id,page:r.page,locator:r.locator.value,score:r.hlm_healing_result?.[0]?.score??null,healed:r.healed,
  original:`${r.before_fp.role} "${r.before_fp.name}"`,picked:r.after_fp?`${r.after_fp.role} "${r.after_fp.name}"`:null,
  provisional_label:wrong.has(r.id)?'wrong':unsure.has(r.id)?'unlabelled':'correct',healguard:c?.verdict,reasons:c?.reasons};});
fs.writeFileSync('raw/grafana_9.5.21_to_11.3.0_labels_and_healguard.json',JSON.stringify({healguard_version:'0.2.0',rows},null,1));
const t={};for(const r of rows){const k=r.provisional_label+' / '+r.healguard;t[k]=(t[k]||0)+1;}
console.log(t);
for(const r of rows) if(r.provisional_label!=='correct'||r.healguard!=='same') console.log(r.id,r.provisional_label,r.healguard,'|',r.original,'->',r.picked,'|',(r.reasons||[]).join('; ').slice(0,90));
