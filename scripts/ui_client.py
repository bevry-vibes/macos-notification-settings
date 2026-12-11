import json, os, time
CMD='/tmp/nc_helper_cmd.json'; RES='/tmp/nc_helper_result.json'; STATUS='/tmp/nc_helper_status.json'
def send(obj):
    for _ in range(20):
        try: os.remove(RES)
        except FileNotFoundError: pass
        break
    open(CMD,'w').write(json.dumps(obj))
    for _ in range(150):
        time.sleep(0.1)
        if os.path.exists(RES):
            try:
                data=json.load(open(RES))
                if isinstance(data,dict): return data
            except Exception: pass
    return {'error':'timeout','cmd':obj.get('cmd')}
def nodes(max_nodes=20000):
    d=send({'cmd':'dump','max_depth':16,'max_nodes':max_nodes}); out=[]
    def walk(n):
        if not isinstance(n,dict): return
        if 'path' in n: out.append(n)
        for c in n.get('children',[]): walk(c)
    for w in d.get('windows',[]): walk(w)
    return out
def press(n): return send({'cmd':'press','path':n['path']})
def find(text=None, role=None, desc=None, max_nodes=20000):
    for n in nodes(max_nodes):
        if role and n.get('role')!=role: continue
        if desc is not None and n.get('desc')!=desc: continue
        if text is not None:
            vals=[n.get('value'),n.get('desc'),n.get('title')]
            if not any(isinstance(v,str) and text.lower() in v.lower() for v in vals): continue
        return n
    return None
