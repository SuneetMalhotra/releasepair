# Wilson 95% intervals for the headline proportions reported in the paper.
# Counts are copied from harness/finalize_output.txt (lines noted).
from math import sqrt
def wilson(k,n,z=1.959964):
    p=k/n; d=1+z*z/n; c=(p+z*z/(2*n))/d; h=z*sqrt(p*(1-p)/n+z*z/(4*n*n))/d
    return 100*(c-h),100*(c+h)
rows=[("locators broken",412,2202,"harvest total 2202 412"),
("Healenium different-function, all",169,401,"TOTAL ... HLM wrong 169 correct 232"),
("Similo different-function, all",163,401,"S2 all (163, 401, 40.6)"),
("Healenium different-function, without Keycloak",124,205,"LOO without keycloak hlm (124, 205, 60.5)"),
("Similo different-function, without Keycloak",123,207,"S2 LOO without it (123, 207, 59.4)"),
("Healenium same-function, Keycloak",151,196,"keycloak hlm correct 151 of 196")]
for name,k,n,src in rows:
    lo,hi=wilson(k,n); print(f"{name}: {k}/{n} = {100*k/n:.1f}% (95% CI {lo:.1f}-{hi:.1f})   [{src}]")
