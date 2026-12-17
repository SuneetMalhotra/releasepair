import json,re,glob,sys
GEN=re.compile(r'_aria_auto_id_\d+|^mantine-|^react-select-|^:r|^select-files-\d+|^inspector-.*-\d+$|^id-[a-z0-9]+-\d+$|^html5_|^checkbox-radio-switch-|^pf-[a-z\-]+-\d+$|-id-\d+(-|$)|^[A-Za-z0-9+/=]{60,}$|ember\d+')
pairs=['grafana_9.5.21_11.3.0','grafana_10.4.10_11.3.0','grafana_11.2.0_11.3.0','prometheus_2.53.0_3.0.0','phpmyadmin_5.1.3_5.2.1','giteaauth_1.20.6_1.22.3','giteaauth_1.19.4_1.22.3','wordpress_6.2_6.6','nextcloud_27-apache_29-apache']
# pairs added on 2026-12-16 or later: every other pair that has both healer files (suite-locator pairs are kept apart)
SUITE=len(sys.argv)>1 and sys.argv[1]=='--suite'
pairs+=sorted(p for p in (f[4:-15] for f in glob.glob('raw/*_healenium.json')) if p not in pairs and p!='grafana_9.5.21_to_11.3.0' and __import__('os').path.exists(f'raw/{p}_similo.json') and 'suite_' not in p)
if SUITE: pairs=sorted(f[4:-15] for f in glob.glob('raw/*suite_*_healenium.json'))
def hl(p):
    f=f'raw/{p}_labels_and_healguard.json'
    if p=='grafana_9.5.21_11.3.0': f='raw/grafana_9.5.21_to_11.3.0_labels_and_healguard.json'
    try: return {r['id']:r for r in json.load(open(f))['rows']}
    except: return {}
def hraw(p):
    f=f'raw/{p}_healenium.json'
    if p=='grafana_9.5.21_11.3.0': f='raw/grafana_9.5.21_to_11.3.0_healenium.json'
    return {r['id']:r for r in json.load(open(f))}
def key(h): 
    h=re.sub(r' style="[^"]*"','',h or ''); return re.sub(r'\s+',' ',h)[:300]
out=[]; still=0
def s2raw(p):
    try: return {r['id']:r for r in json.load(open(f'raw/{p}_similo2.json'))}
    except Exception: return {}
for p in pairs:
    H=hraw(p); L=hl(p); S2=s2raw(p); S={r['id']:r for r in json.load(open(f'raw/{p}_similo.json'))}
    for i,h in H.items():
        if h['locator']['by']=='id' and GEN.search(h['locator']['value']): continue
        if h.get('status')!='ok': continue
        if h.get('locator_still_matches_without_healing'): still+=1; continue  # matched again when the healer ran: not a break
        s=S.get(i,{})
        row={'pair':p,'id':i,'page':h['page'],'locator':h['locator']['value'],'orig':f"{h['before_fp'].get('role')} \"{h['before_fp'].get('name')}\"",'before_html':h['before_html'][:500],
             'hlm_healed':bool(h.get('healed')),'hlm_score':(h.get('hlm_healing_result') or [{}])[0].get('score') if h.get('hlm_healing_result') else None,
             'hlm_pick':f"{h['after_fp'].get('role')} \"{h['after_fp'].get('name')}\"" if h.get('healed') else None,'hlm_html':(h.get('after_html') or '')[:500],
             'hlm_label':L.get(i,{}).get('provisional_label'),
             'sim_healed':bool(s.get('healed')),'sim_score':s.get('similo_score'),'sim_second':s.get('similo_second'),
             'sim_pick':f"{s['after_fp'].get('role')} \"{s['after_fp'].get('name')}\"" if s.get('healed') else None,'sim_html':(s.get('after_html') or '')[:500],
             'before_fp':h['before_fp'],'hlm_fp':h.get('after_fp'),'sim_fp':s.get('after_fp')}
        s2=S2.get(i)
        if s2 is not None:
            ok2=bool(s2.get('healed'))
            row.update({'s2_status':s2.get('status'),'s2_healed':ok2,'s2_score':s2.get('similo_score'),'s2_pick':f"{s2['after_fp'].get('role')} \"{s2['after_fp'].get('name')}\"" if ok2 and s2.get('after_fp') else None,'s2_html':(s2.get('after_html') or '')[:500],'s2_fp':s2.get('after_fp'),
              's2_same_as':('hlm' if ok2 and h.get('healed') and key(s2.get('after_html'))==key(h.get('after_html')) else 'sim' if ok2 and s.get('healed') and key(s2.get('after_html'))==key(s.get('after_html')) else None)})
        row['same_pick']=bool(h.get('healed') and s.get('healed') and key(h.get('after_html'))==key(s.get('after_html')))
        out.append(row)
json.dump(out,open('raw/merged_suite.json' if SUITE else 'raw/merged.json','w'),indent=1)
print('skipped because the locator matched again when the healer ran:',still)
print(len(out),'rows; same pick',sum(r['same_pick'] for r in out))
if len(sys.argv)>1 and not SUITE:
  for r in out:
    if r['pair'].startswith(sys.argv[1]) and not (r['same_pick'] and r['hlm_label']):
        print(r['id'],'|',r['orig'],'| HLM',r['hlm_label'],r['hlm_pick'],'| SIM',round(r['sim_score'] or 0,1),r['sim_pick'],'' if not r['same_pick'] else '(same)')
