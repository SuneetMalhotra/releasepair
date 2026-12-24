import json,re,glob,sys
FIRST_PASS='--first-pass' in sys.argv  # write the rows with first-pass labels only (no author labels) and stop
from collections import Counter,defaultdict
GEN=re.compile(r'_aria_auto_id_\d+|^mantine-|^react-select-|^:r|^select-files-\d+|^inspector-.*-\d+$|^id-[a-z0-9]+-\d+$|^html5_|^checkbox-radio-switch-|^pf-[a-z\-]+-\d+$|-id-\d+(-|$)|^[A-Za-z0-9+/=]{60,}$|ember\d+')
d=json.load(open('raw/merged.json'))
W=lambda ns,pre:{f'{pre}{n:03d}' for n in ns}
H={} # healenium label overrides/new
H.update({'g016':'correct','g017':'correct'})
for i in W([1,2,4],'gta1206_'): H[i]='wrong'
for i in W([5,6,7],'gta1206_'): H[i]='correct'
for i in W([1,2,4,30,31,33,55,56]+list(range(34,54)),'gta1194_'): H[i]='wrong'
H['gta1194_054']='correct'
S={}
for i in W([5,28,43],'g'): S[i]='correct'
for i in W([7,8,9,13,17,19,20,24,29,30,32,33,34,36,44,45,46,47,48,49],'g'): S[i]='wrong'
for i in W([1,2,3,5,11],'gra10410_'): S[i]='wrong'
for i in W([1,2,3],'gra1120_'): S[i]='wrong'
for i in W(range(1,13),'pro2530_'): S[i]='wrong'
S['pro2530_013']='unclear'; S['php513_003']='wrong'; S['php513_004']='correct'
for i in W([1,2,5,8,9],'gta1206_'): S[i]='wrong'
for i in W([4,6,7],'gta1206_'): S[i]='correct'
for i in W([1,2,30,31,33,56,57,58]+list(range(34,54)),'gta1194_'): S[i]='wrong'
for i in W([4,54,55],'gta1194_'): S[i]='correct'

# --- WordPress 6.2 -> 6.6 and Nextcloud 27 -> 29 (first-pass labels)
for i in W([1,31,32,33,35,36,37,38],'wor62_'): H[i]='correct'
for i in W([8,9,10,11,12,23,26,27,28,29,30,34],'wor62_'): H[i]='wrong'
H['wor62_024']='unclear'
for i in W([1,9,10,23,31,32,33,35,36,37,38],'wor62_'): S[i]='correct'
for i in W([7,8,11,24,26,27,28,29,30,34],'wor62_'): S[i]='wrong'
S['wor62_012']='unclear'
for i in W([8,18,20,35,38,40,48,50,52,56],'nex27apa_'): H[i]='correct'
for i in W([1,2,3,4,5,6,7,19,21,22,23,24,32,53,54,55,57],'nex27apa_'): H[i]='wrong'
for i in W([33,34,36,37,39,41,42,43,44,45,46,47,49],'nex27apa_'): H[i]='unclear'
for i in W([18,20,32,35,48,50,52,54,56],'nex27apa_'): S[i]='correct'
for i in W([1,2,3,4,5,6,7,8,19,21,22,23,24,38,40,47,53,55,57],'nex27apa_'): S[i]='wrong'
for i in W([33,34,36,37,39,41,42,43,44,45,46,49],'nex27apa_'): S[i]='unclear'
# first-pass AI labels for pairs added later, and for elements returned by the Similo authors' code (s2)
S2={}
for f in sorted(glob.glob('labels_first_pass_ai_*.json')):
    for i,v in json.load(open(f))['labels'].items():
        if v.get('hlm'): H[i]=v['hlm']
        if v.get('sim'): S[i]=v['sim']
        if v.get('s2'): S2[i]=v['s2']
# labels given by the author (human) for the sheet rows the AI labels disputed; these override the first pass
AUTH={}
for f in [] if FIRST_PASS else sorted(glob.glob('labels_author_*.json')): AUTH.update(json.load(open(f))['labels'])
_D={r['id']:r for r in d}
for i,v in AUTH.items():
    r=_D[i]
    if 'hlm' in v:
        H[i]=v['hlm']['label']
        if r['same_pick'] and 'sim' not in v: S[i]=H[i]
        if r.get('s2_same_as')=='hlm' and 's2' not in v: S2[i]=H[i]
    if 'sim' in v:
        S[i]=v['sim']['label']
        if r.get('s2_same_as')=='sim' and 's2' not in v: S2[i]=S[i]
    if 's2' in v: S2[i]=v['s2']['label']
import subprocess
rows=[]
for r in d:
    hl=H.get(r['id'],r['hlm_label']); hl={'unlabelled':'unclear',None:None}.get(hl,hl)
    if not r['hlm_healed']: hl='declined'
    sl=S.get(r['id']) or (hl if r['same_pick'] else None)
    assert sl, r['id']; assert hl, r['id']
    r['hlm_label']=hl; r['sim_label']=sl; rows.append(r)
    if 's2_status' in r: r['s2_label']='declined' if not r['s2_healed'] else (S2.get(r['id']) or (hl if r['s2_same_as']=='hlm' else sl if r['s2_same_as']=='sim' else 'unlabelled'))
if FIRST_PASS:
    with open('raw/_first_pass_rows.json','w') as f: json.dump(rows,f)
    sys.exit()
json.dump(rows,open('raw/final_rows.json','w'),indent=1)
# healguard verdicts via node
open('raw/_fp.json','w').write(json.dumps([{'id':r['id'],'b':r['before_fp'],'h':r['hlm_fp'],'s':r['sim_fp']} for r in rows]))
import os
ROOT=os.path.dirname(os.path.abspath(__file__)); HG=os.environ.get('HEALGUARD',os.path.expanduser('~/Desktop/healguard'))
js="const {compare}=require('"+HG+"/dist/compare.js');const d=require('"+ROOT+"/raw/_fp.json');console.log(JSON.stringify(d.map(x=>({id:x.id,h:x.h?compare(x.b,x.h).verdict:null,s:x.s?compare(x.b,x.s).verdict:null}))))"
V={v['id']:v for v in json.loads(subprocess.check_output(['node','-e',js]))}
for r in rows: r['hg_hlm']=V[r['id']]['h']; r['hg_sim']=V[r['id']]['s']
json.dump(rows,open('raw/final_rows.json','w'),indent=1)
def auc(pos,neg): return sum((x>y)+0.5*(x==y) for x in pos for y in neg)/(len(pos)*len(neg)) if pos and neg else None
out={}
for p in dict.fromkeys(r['pair'] for r in rows):
    rr=[r for r in rows if r['pair']==p]; out[p]={'breaks':len(rr),'hlm':dict(Counter(r['hlm_label'] for r in rr)),'sim':dict(Counter(r['sim_label'] for r in rr))}
    print(p,out[p])
print('TOTAL',len(rows),'HLM',Counter(r['hlm_label'] for r in rows),'SIM',Counter(r['sim_label'] for r in rows))
s2=[r for r in rows if 's2_label' in r]; print('SIMILO2 (authors code) rows',len(s2),Counter(r['s2_label'] for r in s2),'same element as Healenium',sum(r['s2_same_as']=='hlm' for r in s2),'as Similo-style',sum(r['s2_same_as']=='sim' for r in s2),'status',Counter(r['s2_status'] for r in s2))
app=lambda p:p.split('_')[0]
for a in dict.fromkeys(app(r['pair']) for r in rows):
    rr=[r for r in rows if app(r['pair'])==a]; print(' app',a,len(rr),'HLM',dict(Counter(r['hlm_label'] for r in rr)),'SIM',dict(Counter(r['sim_label'] for r in rr)))
# dedupe app+locator
seen={}
for r in rows: seen.setdefault((app(r['pair']),r['locator']),[]).append((r['hlm_label'],r['sim_label']))
print('distinct app+locator',len(seen),'HLM',Counter(v[0][0] for v in seen.values()),'SIM',Counter(v[0][1] for v in seen.values()),'inconsistent',sum(len(set(v))>1 for v in seen.values()))
hc=[r['hlm_score'] for r in rows if r['hlm_label']=='correct']; hw=[r['hlm_score'] for r in rows if r['hlm_label']=='wrong']
sc=[r['sim_score'] for r in rows if r['sim_label']=='correct']; sw=[r['sim_score'] for r in rows if r['sim_label']=='wrong']
import statistics as st
print('HLM AUC',round(auc(hc,hw),3),'correct',round(min(hc),2),round(st.median(hc),2),round(max(hc),2),'wrong',round(min(hw),2),round(st.median(hw),2),round(max(hw),2))
for t in (0.7,0.8,0.9): print('  cap',t,'wrong kept',sum(x>=t for x in hw),'of',len(hw),'correct lost',sum(x<t for x in hc),'of',len(hc))
print('SIM AUC',round(auc(sc,sw),3),'correct',round(min(sc),2),round(st.median(sc),2),round(max(sc),2),'wrong',round(min(sw),2),round(st.median(sw),2),round(max(sw),2))
for t in (4,5,6): print('  thr',t,'wrong kept',sum(x>=t for x in sw),'of',len(sw),'correct lost',sum(x<t for x in sc),'of',len(sc))
for k,lab,hg in (('HLM','hlm_label','hg_hlm'),('SIM','sim_label','hg_sim')):
    c=Counter((r[lab],r[hg]) for r in rows if r[lab] in('correct','wrong')); print(k,'healguard',dict(c))
    tp=c[('wrong','different')];fp=c[('correct','different')];fn=sum(v for (l,g),v in c.items() if l=='wrong' and g!='different'); print('   prec',round(tp/(tp+fp),3),'rec',round(tp/(tp+fn),3))
agree=Counter((r['hlm_label'],r['sim_label']) for r in rows); print('cross',dict(agree)); print('same pick',sum(r['same_pick'] for r in rows),'both wrong',agree[('wrong','wrong')],'either correct',sum(1 for r in rows if 'correct' in (r['hlm_label'],r['sim_label'])))
# harvest totals
tot=0;brk=0
for f in sorted(glob.glob('harvest_*.json')):
    p=f[8:-5]
    if p=='gitea_1.20.6_1.22.3' or 'suite_' in p: continue
    dd=json.load(open(f)); seen2=set(); b=0; skip={'/admin/settings','/admin/orgs','/admin/stats','/profile'} if p=='grafana_9.5.21_11.3.0' else set()
    for x in dd:
        if x['page'] in skip: continue
        if x['locator']['by']=='id' and GEN.search(x['locator']['value']): continue
        k=x['locator']['by']+'|'+x['locator']['value']
        if k in seen2: continue
        seen2.add(k); b+=x['count_after']==0
    tot+=len(seen2); brk+=b; print('  harvest',p,len(seen2),b,round(100*b/max(1,len(seen2))))
print('harvest total',tot,brk)
print('--- derived figures (derived.py)')
import runpy; runpy.run_path(os.path.join(ROOT,'derived.py'))
