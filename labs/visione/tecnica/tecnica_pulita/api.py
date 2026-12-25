import json,sys,re
A=json.load(open('/tmp/claude-0/s/039842774802/scratchpad/tecnica/godot_bin/api/extension_api.json'))
C={c['name']:c for c in A['classes']}
def cls(n,full=False,filt=None):
    c=C.get(n)
    if not c: print(n,'NON ESISTE'); return
    print('##',n,'<-',c.get('inherits'),'|',(c.get('brief_description') or '').strip()[:220])
    for p in c.get('properties',[]):
        if filt and not re.search(filt,p['name']): continue
        d=(p.get('description') or '').replace('\n',' ')
        print('  P',p['name'],':',p['type'],'|',d[: (900 if full else 170)])
    for m in c.get('methods',[]):
        if filt and not re.search(filt,m['name']): continue
        if m['name'].startswith(('get_','set_','is_')) and not filt: 
            pass
        d=(m.get('description') or '').replace('\n',' ')
        a=','.join(x['name']+':'+x['type'] for x in m.get('arguments',[]))
        if full or filt: print('  M',m['name'],'(',a,') |',d[:(700 if full else 200)])
if __name__=='__main__':
    n=sys.argv[1]; f=sys.argv[2] if len(sys.argv)>2 and sys.argv[2] not in('','-') else None
    if n=='-lista': print('\n'.join(x for x in C if re.search(f or '.',x)))
    else: cls(n,len(sys.argv)>3,f)
