#!/usr/bin/env python3
"""Porta le mie modifiche locali (congelo rispetto a <base>) sopra la punta di lavoro/stupore: base = il commit di cui congelo è la copia."""
import subprocess,hashlib,os,sys,shutil
base=sys.argv[1]; tip='origin/lavoro/stupore'; R='/home/user/wt/congelo/'; O='/tmp/claude-0/s/039842774802/scratchpad/miei/'
def blob(r,p):
    x=subprocess.run(['git','-C','/home/user/Gioco-3D','show',f'{r}:{p}'],capture_output=True); return x.stdout if x.returncode==0 else None
out=subprocess.run(['git','-C','/home/user/Gioco-3D','ls-tree','-r',base,'--','godot','tools/ci','docs/visione/bilanci'],capture_output=True,text=True).stdout
est=('.gd','.tscn','.json','.toml','.csv','.gdshader','.gdshaderinc','.py','.cfg','.tres')
args=[]; visti=set()
for l in out.splitlines():
    meta,p=l.split('\t',1); h=meta.split()[2]; visti.add(p)
    if not p.endswith(est) or p=='godot/project.godot': continue
    f=R+p
    if not os.path.exists(f): continue
    d=open(f,'rb').read()
    if hashlib.sha1(b'blob %d\0'%len(d)+d).hexdigest()==h: continue
    b=blob(base,p); t=blob(tip,p); dest=O+p.replace('/','__')
    if t==b or t is None or p.startswith('godot/assets/prova/'): open(dest,'wb').write(d); st='mio'
    else:
        open(O+'_b','wb').write(b); open(O+'_t','wb').write(t); open(O+'_o','wb').write(d)
        x=subprocess.run(['git','merge-file','-p',O+'_o',O+'_b',O+'_t'],capture_output=True); open(dest,'wb').write(x.stdout); st='unito, conflitti %d'%x.returncode
    if open(dest,'rb').read()==t: continue
    print(st,p); args.append(f'{p}={dest}')
for p in sys.argv[2:]:   # file nuovi
    if p not in visti or True:
        dest=O+p.replace('/','__'); shutil.copyfile(R+p,dest); args.append(f'{p}={dest}'); print('nuovo',p)
open(O+'_args','w').write('\n'.join(args))
