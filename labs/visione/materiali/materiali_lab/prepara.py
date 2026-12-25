import json,os,subprocess
base='godot/assets/ambienti_interni/'
g=json.load(open('prog/modelli/corridoio.gltf'))
def tex_img(t):
    return g['textures'][t['index']]['source'] if t else None
tieni=set(); usate={}
for m in g['materials']:
    n=m['name']; p=m.get('pbrMetallicRoughness',{})
    imgs=[tex_img(p.get('baseColorTexture')),tex_img(p.get('metallicRoughnessTexture')),tex_img(m.get('normalTexture'))]
    usate[n]=[g['images'][i]['uri'] if i is not None else None for i in imgs]
for k,v in usate.items(): print(k,v)
os.makedirs('prog/modelli/texture',exist_ok=True)
fatti=0
for n,v in usate.items():
    if n.startswith('meshy_'): continue
    for u in v:
        if not u: continue
        d='prog/modelli/'+u
        if os.path.exists(d) and os.path.getsize(d)>0: continue
        r=subprocess.run(['git','-C','/home/user/Gioco-3D','show','origin/main:'+base+u],capture_output=True,timeout=120)
        if r.returncode==0:
            open(d,'wb').write(r.stdout); fatti+=1
        else: print('manca',u,r.stderr[:100])
print('prese',fatti)
