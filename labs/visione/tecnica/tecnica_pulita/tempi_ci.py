import sys,re,datetime
f=sys.argv[1]
righe=open(f,encoding='utf-8-sig',errors='replace').read().splitlines()
pat=re.compile(r'^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)\.\d+Z (.*)$')
gr=[];ultimo=None;primo=None
for r in righe:
    m=pat.match(r)
    if not m: continue
    t=datetime.datetime.fromisoformat(m.group(1)); s=m.group(2)
    if primo is None: primo=t
    ultimo=t
    if s.startswith('##[group]Run '):
        gr.append([t,s[13:]])
tot=(ultimo-primo).total_seconds()/60
print(f, 'durata totale min %.1f'%tot,'passi',len(gr))
out=[]
for i,g in enumerate(gr):
    fine=gr[i+1][0] if i+1<len(gr) else ultimo
    out.append(((fine-g[0]).total_seconds()/60,g[1][:150]))
out2=sorted(out,reverse=True)
for d,s in out2[:45]: print('%6.1f  %s'%(d,s))
print('somma dei primi 45: %.1f'%sum(d for d,_ in out2[:45]))
