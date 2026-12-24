# Second round (rows added 2026-12-16: new pairs and the Similo authors' picks). Agreement among blind AI raters and with the first-pass AI labels in finalize.py.
# These are AI ratings. They are not the human labels and must not be reported as such.
import json,re,csv,io,itertools,subprocess,sys
from collections import Counter
# compare with the first-pass labels; raw/final_rows.json also holds the author's labels, which came later
subprocess.run([sys.executable,'finalize.py','--first-pass'],check=True)
R={r['id']:r for r in json.load(open('raw/_first_pass_rows.json'))}
M=json.load(open('ai_raters/row_key_map_v4_added.json'))
FP={'correct':'same','wrong':'different','unclear':'unclear'}
def first_pass(sid):
    i,h=sid.rsplit('-',1); return FP[R[i][{'H':'hlm_label','S':'sim_label','A':'s2_label'}[h]]]
def load(f):
    d={}
    for line in open(f):
        m=re.match(r'(n\d{3}),(same|different|unclear),([a-z_]+),(.*)$',line.strip())
        if m: d[m.group(1)]=(m.group(2),m.group(3),m.group(4))
    assert set(d)==set(M),(f,len(d)); return d
RAT={'chatgpt':load('ai_raters/out_v4/chatgpt.md'),'gemini':load('ai_raters/out_v4/gemini.md'),'claude':load('ai_raters/out_v4/claude.md')}
L={k:{r:v[0] for r,v in d.items()} for k,d in RAT.items()}; L['first_pass']={r:first_pass(s) for r,s in M.items()}
keys=sorted(M); app=lambda r:R[M[r].rsplit('-',1)[0]]['pair'].split('_')[0]
def kappa(a,b,ks):
    n=len(ks); po=sum(a[k]==b[k] for k in ks)/n; ca=Counter(a[k] for k in ks); cb=Counter(b[k] for k in ks)
    pe=sum(ca[c]*cb[c] for c in ca)/n/n; return po,(None if pe==1 else (po-pe)/(1-pe))
for k in L: print(k,dict(Counter(L[k].values())))
for a,b in itertools.combinations(L,2):
    po,ka=kappa(L[a],L[b],keys); print(f'{a} vs {b}: agreement {po:.3f} kappa {ka:.3f}')
ai=['chatgpt','gemini','claude']
maj={}
for r in keys:
    c=Counter(L[k][r] for k in ai).most_common(1)[0]; maj[r]=c[0] if c[1]>=2 else 'unclear'
L['ai_majority']=maj; print('all three AI raters agree',sum(len({L[k][r] for k in ai})==1 for r in keys),'of',len(keys))
po,ka=kappa(maj,L['first_pass'],keys); print(f'ai_majority vs first_pass: agreement {po:.3f} kappa {ka:.3f}', dict(Counter((L['first_pass'][r],maj[r]) for r in keys)))
for a in dict.fromkeys(app(r) for r in keys):
    ks=[r for r in keys if app(r)==a]; po,ka=kappa(maj,L['first_pass'],ks); print(' app',a,len(ks),f'agreement {po:.3f}','kappa',None if ka is None else round(ka,3))
w=csv.writer(open('ai_raters/ai_labels_v4_added.csv','w')); w.writerow(['row','sheet_id','first_pass','chatgpt','gemini','claude','ai_majority','chatgpt_kind','gemini_kind','claude_kind'])
for r in keys: w.writerow([r,M[r],L['first_pass'][r]]+[L[k][r] for k in ai]+[maj[r]]+[RAT[k][r][1] for k in ai])
