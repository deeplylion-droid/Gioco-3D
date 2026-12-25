import json, struct, sys
p='/home/user/Gioco-3D/assets_src/medusa/medusa.glb'
f=open(p,'rb'); f.read(12)
l,t=struct.unpack('<II',f.read(8)); j=json.loads(f.read(l))
acc=j['accessors']
for n in j['nodes']:
    if 'mesh' in n:
        m=j['meshes'][n['mesh']]
        print('NODE',n['name'],'mesh',m['name'],'skin' in n)
        tn=m.get('extras',{}).get('targetNames',[])
        for i,pr in enumerate(m['primitives']):
            a=pr['attributes']
            mat=j['materials'][pr['material']]['name'] if 'material' in pr else None
            pa=acc[a['POSITION']]
            print('  prim',i,mat,'v',pa['count'],'tri',acc[pr['indices']]['count']//3,'attr',sorted(a.keys()),'targets',len(pr.get('targets',[])),'min',[round(x,2) for x in pa['min']],'max',[round(x,2) for x in pa['max']])
        print('  targets',tn)
print()
for m in j['materials']:
    print(json.dumps(m)[:600])
print([i.get('name')+':'+str(i.get('mimeType')) for i in j['images']])
print('anims',[ (a['name'],len(a['channels'])) for a in j['animations']])
sk=j['skins'][0]; print('joints',len(sk['joints'])); print([j['nodes'][k]['name'] for k in sk['joints']])
