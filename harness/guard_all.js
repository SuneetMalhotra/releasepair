const fs=require('fs'); const {compare}=require((process.env.HEALGUARD||require('os').homedir()+'/Desktop/healguard')+'/dist/compare.js');
const L={ 'grafana_10.4.10_11.3.0':{wrong:[1,2,3,6,7,8]}, 'grafana_11.2.0_11.3.0':{wrong:[1,2,3]}, 'prometheus_2.53.0_3.0.0':{wrong:[1,2,3,4,5,6,7,8,9,10,11,12]}, 'phpmyadmin_5.1.3_5.2.1':{wrong:[3,4]} };
for(const p in L){const runs=JSON.parse(fs.readFileSync(`raw/${p}_healenium.json`));const t={};const rows=[];
 for(const r of runs){ if(!r.healed){t['declined']=(t['declined']||0)+1;continue;} const n=parseInt(r.id.split('_')[1]);
  const lab=L[p].unl?'unlabelled':L[p].wrong.includes(n)?'wrong':'correct'; const c=compare(r.before_fp,r.after_fp);
  rows.push({id:r.id,locator:r.locator.value,score:r.hlm_healing_result?.[0]?.score,original:`${r.before_fp.role} "${r.before_fp.name}"`,picked:`${r.after_fp.role} "${r.after_fp.name}"`,provisional_label:lab,healguard:c.verdict,reasons:c.reasons});
  const k=lab+'/'+c.verdict;t[k]=(t[k]||0)+1;}
 fs.writeFileSync(`raw/${p}_labels_and_healguard.json`,JSON.stringify({healguard_version:'0.2.0',rows},null,1)); console.log(p,t);
 if(p.startsWith('prom')) for(const r of rows.slice(0,4)) console.log('  ',r.original,'->',r.picked,'|',r.healguard,(r.reasons||[]).join(';').slice(0,100));
 for(const r of rows) if(r.provisional_label==='correct'&&r.healguard==='different') console.log('  FALSE REJECT',r.id,r.original,'->',r.picked,(r.reasons||[]).join(';').slice(0,100));
}
