# Derived figures quoted in the paper that finalize.py did not print: leave-one-application-out shares,
# per-application distinct counts, structural clusters, per-application AUC, locator types, Grafana selector subset.
import json,re,glob
from collections import Counter
R=json.load(open('raw/final_rows.json'))
app=lambda p:p.split('_')[0]
def auc(pos,neg): return sum((x>y)+0.5*(x==y) for x in pos for y in neg)/(len(pos)*len(neg)) if pos and neg else None
def share(rr,lab):
    c=Counter(r[lab] for r in rr); j=c['correct']+c['wrong']; return c['wrong'],j,(round(100*c['wrong']/j,1) if j else None)
print('ALL hlm',share(R,'hlm_label'),'sim',share(R,'sim_label'))
print('outcomes',sum(r['hlm_healed'] for r in R)+sum(r['sim_healed'] for r in R),'blind rows',sum(1 if r['same_pick'] else (r['hlm_healed']+r['sim_healed']) for r in R))
for a in dict.fromkeys(app(r['pair']) for r in R):
    rr=[r for r in R if app(r['pair'])!=a]; print(' LOO without',a,'hlm',share(rr,'hlm_label'),'sim',share(rr,'sim_label'))
# distinct per app
seen={}
for r in R: seen.setdefault((app(r['pair']),r['locator']),r)
D=list(seen.values()); print('distinct',len(D))
for a in dict.fromkeys(app(r['pair']) for r in R):
    print(' app',a,'ALLROWS hlm',share([r for r in R if app(r['pair'])==a],'hlm_label'),'DISTINCT hlm',share([r for r in D if app(r['pair'])==a],'hlm_label'))
# clusters
tab=[r for r in R if r['pair']=='grafana_9.5.21_11.3.0' and re.search(r'\btab\b',r['orig'],re.I)]
pro=[r for r in R if app(r['pair'])=='prometheus' and r['hlm_label']=='wrong']
ed=[r for r in R if re.match(r'gta1194_0(3[4-9]|4\d|5[0-3])$',r['id'])]
print('clusters tab',len(tab),Counter(r['hlm_label'] for r in tab),'pro',len(pro),'editor',len(ed),Counter(r['hlm_label'] for r in ed))
ids={r['id'] for r in tab+pro+ed}; rest=[r for r in R if r['id'] not in ids]
print('rest',len(rest),'HLM',Counter(r['hlm_label'] for r in rest),'SIM',Counter(r['sim_label'] for r in rest))
# per app auc
for a in dict.fromkeys(app(r['pair']) for r in R):
    rr=[r for r in R if app(r['pair'])==a]
    h=auc([r['hlm_score'] for r in rr if r['hlm_label']=='correct'],[r['hlm_score'] for r in rr if r['hlm_label']=='wrong'])
    s=auc([r['sim_score'] for r in rr if r['sim_label']=='correct'],[r['sim_score'] for r in rr if r['sim_label']=='wrong'])
    print(' AUC',a,None if h is None else round(h,3),None if s is None else round(s,3))
# locator type
GEN=re.compile(r'_aria_auto_id_\d+|^mantine-|^react-select-|^:r|^select-files-\d+|^inspector-.*-\d+$|^id-[a-z0-9]+-\d+$|^html5_|^checkbox-radio-switch-|^pf-[a-z\-]+-\d+$|-id-\d+(-|$)|^[A-Za-z0-9+/=]{60,}$|ember\d+')
tot=Counter();brk=Counter()
for f in sorted(glob.glob('harvest_*.json')):
    p=f[8:-5]
    if p=='gitea_1.20.6_1.22.3' or 'suite_' in p: continue
    seen2=set(); skip={'/admin/settings','/admin/orgs','/admin/stats','/profile'} if p=='grafana_9.5.21_11.3.0' else set()
    for x in json.load(open(f)):
        if x['page'] in skip: continue
        if x['locator']['by']=='id' and GEN.search(x['locator']['value']): continue
        k=x['locator']['by']+'|'+x['locator']['value']
        if k in seen2: continue
        seen2.add(k); tot[x['locator']['by']]+=1; brk[x['locator']['by']]+=x['count_after']==0
print('type totals',dict(tot),'broken',dict(brk),{k:round(100*brk[k]/tot[k],1) for k in tot})
def typ(l):
    m=re.match(r'\[([a-z\-]+)=',l); return m.group(1) if m else ('id' if l.startswith('#') else '?')
T={}
for r in R: T.setdefault(typ(r['locator']),Counter())[r['hlm_label']]+=1
print('healed rows by type',{k:dict(v) for k,v in T.items()})
# Grafana: harvested locators whose value is a string in @grafana/e2e-selectors at release A.
# strict = attribute value equals a package string; loose = also equal after removing the package's "data-testid " prefix.
for v in ('9.5.21','10.4.10','11.2.0'):
    sel=set(json.load(open(f'e2esel/sel_{v}.json'))); strip={s[12:] if s.startswith('data-testid ') else s for s in sel}
    seen3=set(); c={'strict':[0,0],'loose':[0,0]}
    for x in json.load(open(f'harvest_grafana_{v}_11.3.0.json')):
        val=x['locator']['value']; k=x['locator']['by']+'|'+val
        if k in seen3: continue
        seen3.add(k); m=re.match(r'\[(aria-label|data-testid|name)="(.*)"\]$',val); raw=m.group(2) if m else val; b=x['count_after']==0
        if raw in sel: c['strict'][0]+=1; c['strict'][1]+=b
        if raw in sel or raw in strip: c['loose'][0]+=1; c['loose'][1]+=b
    print('e2e-selectors subset',v,'strict locators/broken',c['strict'],'loose',c['loose'])
# --- Similo authors' code (s2), added 2026-12-16
print('S2 all',share(R,'s2_label'),Counter(r['s2_label'] for r in R))
for a in dict.fromkeys(app(r['pair']) for r in R):
    rr=[r for r in R if app(r['pair'])==a]; print(' S2 app',a,len(rr),dict(Counter(r['s2_label'] for r in rr)),'| LOO without it',share([r for r in R if app(r['pair'])!=a],'s2_label'))
s2c=[r['s2_score'] for r in R if r['s2_label']=='correct']; s2w=[r['s2_score'] for r in R if r['s2_label']=='wrong']
import statistics as _st
print('S2 AUC',round(auc(s2c,s2w),3),'correct',round(min(s2c),2),round(_st.median(s2c),2),round(max(s2c),2),'wrong',round(min(s2w),2),round(_st.median(s2w),2),round(max(s2w),2))
for a in dict.fromkeys(app(r['pair']) for r in R):
    rr=[r for r in R if app(r['pair'])==a]; x=auc([r['s2_score'] for r in rr if r['s2_label']=='correct'],[r['s2_score'] for r in rr if r['s2_label']=='wrong']); print(' S2 AUC',a,None if x is None else round(x,3))
print('rest (outside three clusters) S2',Counter(r['s2_label'] for r in rest))
print('S2 same element as: Healenium',sum(r['s2_same_as']=='hlm' for r in R),'Similo-style only',sum(r['s2_same_as']=='sim' for r in R),'neither',sum(r['s2_healed'] and not r['s2_same_as'] for r in R))
print('S2 vs Similo-style labels',dict(Counter((r['sim_label'],r['s2_label']) for r in R)))
print('all three wrong',sum(r['hlm_label']==r['sim_label']==r['s2_label']=='wrong' for r in R),'at least one correct',sum('correct' in (r['hlm_label'],r['sim_label'],r['s2_label']) for r in R))
print('new pairs only (added 2026-12-16):',{k:dict(Counter(r[k] for r in R if app(r['pair']) in ('bookstack','ghost','keycloak','metabase'))) for k in ('hlm_label','sim_label','s2_label')})
# --- test-suite locators (reported apart from harvested locators)
import os
for f in sorted(glob.glob('harvest_*suite_*.json')):
    p=f[8:-5]; seenS={}
    for x in json.load(open(f)): seenS.setdefault(x['locator']['by']+'|'+x['locator']['value'],x)
    print('suite',p,'selectors in list',len(json.load(open('suite/selectors_'+p.split('suite_')[0]+'_'+p.split('_')[1]+'.json'))),'matched one visible element on a visited page',len(seenS),'broken',sum(x['count_after']==0 for x in seenS.values()))
if os.path.exists('raw/merged_suite.json'):
    MS=json.load(open('raw/merged_suite.json')); byloc={(app(r['pair']),r['locator']):r for r in R}
    for a in dict.fromkeys(app(r['pair']) for r in MS):
        c=Counter(); n=0
        for r in [r for r in MS if app(r['pair'])==a]:
            m=byloc.get((a.replace('suite',''),r['locator'])); n+=1
            ok=m is not None and m['hlm_html'][:300]==r['hlm_html'][:300]
            c[('hlm',m['hlm_label'] if ok else 'not in harvested set or different element')]+=1
            if m is not None and m['sim_html'][:300]==r['sim_html'][:300]: c[('sim',m['sim_label'])]+=1
            if m is not None and (m.get('s2_html') or '')[:300]==(r.get('s2_html') or '')[:300]: c[('s2',m['s2_label'])]+=1
        print(' suite breaks healed',a,n,{k[0]+':'+k[1]:v for k,v in sorted(c.items())})
# --- tables for the paper
print('TABLE heals per pair: breaks | HLM S D U N | SIM S D U | S2 S D U not-run')
for p in dict.fromkeys(r['pair'] for r in R):
    rr=[r for r in R if r['pair']==p]; h=Counter(r['hlm_label'] for r in rr); s=Counter(r['sim_label'] for r in rr); a=Counter(r['s2_label'] for r in rr)
    print(' ',p,len(rr),'|',h['correct'],h['wrong'],h['unclear'],h['declined'],'|',s['correct'],s['wrong'],s['unclear'],'|',a['correct'],a['wrong'],a['unclear'],a['declined'])
def typ4(by,v):
    if by=='id': return 'id'
    m=re.match(r'[a-z]*\[([a-z\-]+)=',v); return m.group(1) if m else '?'
tot4=Counter();brk4=Counter()
for f in sorted(glob.glob('harvest_*.json')):
    p=f[8:-5]
    if p=='gitea_1.20.6_1.22.3' or 'suite_' in p: continue
    seen4=set(); skip={'/admin/settings','/admin/orgs','/admin/stats','/profile'} if p=='grafana_9.5.21_11.3.0' else set()
    for x in json.load(open(f)):
        if x['page'] in skip: continue
        if x['locator']['by']=='id' and GEN.search(x['locator']['value']): continue
        k=x['locator']['by']+'|'+x['locator']['value']
        if k in seen4: continue
        seen4.add(k); t=typ4(x['locator']['by'],x['locator']['value']); tot4[t]+=1; brk4[t]+=x['count_after']==0
T4={}
for r in R:
    t='id' if not r['locator'].startswith(('[','input[','select[','textarea[','button[','a[')) and '[' not in r['locator'] else typ4('css',r['locator'])
    T4.setdefault(t,Counter())[r['hlm_label']]+=1
for t in tot4: print('TABLE type',t,'locators',tot4[t],'broken',brk4[t],round(100*brk4[t]/tot4[t]),'| HLM',dict(T4.get(t,{})))
for t in (4,5,6): print('  S2 thr',t,'wrong kept',sum(x>=t for x in s2w),'of',len(s2w),'correct lost',sum(x<t for x in s2c),'of',len(s2c))
print('S2 scores above the theoretical maximum of 11.5:',[(r['id'],round(r['s2_score'],2),r['s2_label']) for r in R if (r['s2_score'] or 0)>11.5])
print('three healers: identical element from all three',sum(r['same_pick'] and r['s2_same_as']=='hlm' for r in R),'| Healenium and authors Similo identical',sum(r['s2_same_as']=='hlm' for r in R),'| the two Similo versions identical',sum(r['sim_healed'] and r['s2_healed'] and (r['s2_same_as']=='sim' or (r['same_pick'] and r['s2_same_as']=='hlm')) for r in R))
print('correct only by: Healenium',sum(r['hlm_label']=='correct' and r['s2_label']!='correct' for r in R),'authors Similo',sum(r['s2_label']=='correct' and r['hlm_label']!='correct' for r in R),'| both wrong (HLM, S2)',sum(r['hlm_label']=='wrong' and r['s2_label']=='wrong' for r in R))
print('clusters under S2: tab',Counter(r['s2_label'] for r in tab),'prometheus',Counter(r['s2_label'] for r in pro),'editor',Counter(r['s2_label'] for r in ed))
print('pairs',len({f[8:-5] for f in glob.glob('harvest_*.json') if 'suite_' not in f and f[8:-5]!='gitea_1.20.6_1.22.3'}),'applications',len({f[8:-5].split('_')[0].replace('giteaauth','gitea') for f in glob.glob('harvest_*.json') if 'suite_' not in f}),'pairs with no break',sum(1 for l in open('finalize_output.txt') if l.startswith('  harvest') and l.split()[3]=='0') if os.path.exists('finalize_output.txt') else '?')
hs=[r['hlm_score'] for r in R if r['hlm_healed']]; print('lowest Healenium score',round(min(hs),3))
