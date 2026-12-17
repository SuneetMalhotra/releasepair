#!/usr/bin/env python3
"""Build locator lists from projects' own end-to-end test code at release A.
  grafana <version>   from e2esel/sel_<version>.json (string leaves of @grafana/e2e-selectors, see e2esel/ext.js)
  keycloak <dir>      from the Cypress tests of the admin console (js/apps/admin-ui/cypress in the keycloak repository)
Output: suite/selectors_<app>_<version>.json, a list of {by, value, src}."""
import json,re,sys,os,glob
app,arg=sys.argv[1],sys.argv[2]; out=[]
if app=='grafana':
    ver=arg
    for s in json.load(open(f'e2esel/sel_{ver}.json')):
        if s.startswith('/') or '"' in s: continue
        attr='data-testid' if s.startswith('data-testid') else 'aria-label'
        out.append({'by':'css','value':f'[{attr}="{s}"]','src':'e2e-selectors'})
elif app=='keycloak':
    ver=sys.argv[3]; tid=set(); ids=set()
    for f in glob.glob(os.path.join(arg,'**','*.ts'),recursive=True):
        t=open(f,encoding='utf-8').read()
        tid.update(re.findall(r'''findByTestId\(\s*["'`]([A-Za-z0-9_:.\- ]+)["'`]''',t))
        tid.update(re.findall(r'''data-testid=\\?["']([A-Za-z0-9_:.\- ]+)\\?["']''',t))
        ids.update(re.findall(r'''["'`]#([A-Za-z][A-Za-z0-9_:.\-]*)["'`]''',t))
    out=[{'by':'css','value':f'[data-testid="{x}"]','src':'cypress testid'} for x in sorted(tid)]+[{'by':'id','value':x,'src':'cypress id'} for x in sorted(ids)]
json.dump(out,open(f'suite/selectors_{app}_{ver}.json','w'),indent=0); print(app,ver,len(out),'locators')
