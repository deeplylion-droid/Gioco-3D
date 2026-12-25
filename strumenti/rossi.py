#!/usr/bin/env python3
"""Rossi dei gruppi finiti di un run: rossi.py <run> (scarica i log che non ha ancora)."""
import subprocess,sys,re,os,json
S='/tmp/claude-0/s/039842774802/scratchpad/'
j=json.loads(subprocess.run(['gh','api',f'repos/deeplylion-droid/Gioco-3D/actions/runs/{sys.argv[1]}/jobs?per_page=30'],capture_output=True,text=True).stdout)['jobs']
for x in j:
    if x['status']!='completed' or x['conclusion'] in ('success','skipped'): continue
    f=S+f'pul_job_{x["id"]}.log'
    if not os.path.exists(f):
        t=subprocess.run(['gh','api',f'repos/deeplylion-droid/Gioco-3D/actions/jobs/{x["id"]}/logs'],capture_output=True).stdout.decode('utf-8','replace')
        t=re.sub(r'(?m)^\d{4}-\d\d-\d\dT[\d:.]+Z ','',t); t=re.sub(r'\x1b\[[0-9;]*m','',t); open(f,'w').write(t)
    t=open(f).read()
    print('######',x['name'],x['conclusion'],x['id'])
    for m in re.finditer(r'##\[group\]ROSSO +(\d+) s +(.*?)\n(.*?)##\[endgroup\]',t,re.S):
        print('=====',m.group(1),'s',m.group(2)[:130]); n=0
        for l in m.group(3).split('\n'):
            if re.search(r'FALLIT|\bKO\b|\bNO\b|\bFAIL\b|supera|SCRIPT ERROR|corrupted|core dumped|Traceback|Error:|DA CORREGGERE|staccat',l):
                print('   ',l.strip()[:280]); n+=1
                if n>9: break
        if n==0: print('    (coda)',' | '.join(m.group(3).strip().split('\n')[-4:])[:420])
