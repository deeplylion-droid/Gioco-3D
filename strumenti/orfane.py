#!/usr/bin/env python3
"""Texture del pacchetto che nessuno nomina: né un file di testo, né una scena o risorsa importata, né uno script (nemmeno per nome).
Uso (nella cartella godot/): orfane.py [MB minimi]"""
import os, re, sys, fnmatch, glob
R=os.getcwd(); minimo=float(sys.argv[1]) if len(sys.argv)>1 else 0.2
filtri=[f.strip().lower() for f in re.search(r'^exclude_filter="([^"]*)"',open("export_presets.cfg").read(),re.M).group(1).split(",")]
fuori=lambda r: any(fnmatch.fnmatchcase(r.lower(),f) or fnmatch.fnmatchcase(os.path.basename(r).lower(),f) for f in filtri)
tex={}
testi=[]; script=[]
for d,c,fs in os.walk(R):
    c[:]=[x for x in c if x!=".godot"]
    for f in fs:
        p=os.path.join(d,f); r=os.path.relpath(p,R)
        if f.endswith(".import"):
            t=open(p,encoding="utf-8",errors="replace").read()
            if 'importer="texture"' in t and not fuori(r[:-7]):
                m=re.findall(r'^path(?:\.\w+)?="res://([^"]+)"',t,re.M); u=re.search(r'^uid="([^"]+)"',t,re.M)
                tex[r[:-7]]=(sum(os.path.getsize(x) for x in m if os.path.exists(x))/1e6, u.group(1) if u else "")
        elif fuori(r): continue
        elif f.endswith((".gd",)): script.append(open(p,encoding="utf-8",errors="replace").read())
        elif f.endswith((".tscn",".tres",".gdshader",".gdshaderinc",".cfg",".godot",".json",".toml",".csv")): testi.append(open(p,encoding="utf-8",errors="replace").read())
        elif f.endswith(".gltf"): testi.append("CARTELLA:"+os.path.dirname(r)+"\n"+open(p,encoding="utf-8",errors="replace").read()[-400000:])
bin_=b"\0".join(open(x,"rb").read() for x in glob.glob(".godot/imported/*.scn")+glob.glob(".godot/imported/*.res"))
T="\n".join(testi); G="\n".join(script)
orf=[]
for r,(mb,u) in tex.items():
    if mb<minimo: continue
    b=os.path.basename(r); s=os.path.splitext(b)[0]
    if ("res://"+r) in T or (u and u in T) or ("res://"+r) in G or (u and u in G): continue
    if ("res://"+r).encode() in bin_: continue
    radice=re.sub(r"(_Color|_NormalGL|_Roughness|_AmbientOcclusion|_col|_nrm|_orm|_rgh|_\d+)$","",s)
    orf.append((mb,r,"nome negli script" if (s in G or b in G) else ("radice negli script" if len(radice)>5 and radice in G else "")))
orf.sort(reverse=True)
print("texture nel pacchetto",len(tex),"%.0f MB"%sum(v[0] for v in tex.values()),"| mai nominate",len(orf),"%.0f MB"%sum(o[0] for o in orf),"| di cui senza traccia negli script %.0f MB"%sum(o[0] for o in orf if not o[2]))
for o in orf[:90]: print("%.1f MB  %s  %s"%o)
