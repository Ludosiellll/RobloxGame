"""Загружает запечённые предметы мира (glb из world.py) в Roblox и пишет src/shared/data/Props.luau.
python3 publish_props.py [имя…]  — загрузить новое и изменённое; python3 publish_props.py write — только переписать Props.luau."""
import glob,hashlib,json,os,re,sys
from concurrent.futures import ThreadPoolExecutor,as_completed
H=os.path.dirname(os.path.abspath(__file__))
GLB=re.search(r"^GLB=.*'(/[^']+)'\)",open(H+'/world.py').read(),re.M).group(1)
IDS=H+'/props_ids.json'; OUT=H+'/../src/shared/data/Props.luau'
AS={'box_new':'box'} # как модель зовут в игре
def load(): return json.load(open(IDS)) if os.path.exists(IDS) else {}
def save(ids): json.dump(ids,open(IDS+'.tmp','w'),indent=0,sort_keys=True); os.replace(IDS+'.tmp',IDS)
def num(x):
    s=f'{x:.3f}'.rstrip('0').rstrip('.'); return '0' if s in('-0','') else s
def v(a): return 'v('+', '.join(num(x) for x in a)+')'
def key(k): return k if re.fullmatch(r'[A-Za-z_]\w*',k) else f'["{k}"]'
def write(ids):
    L=['--!strict','-- Файл создаёт models/publish_props.py. Руками не менять.',
       '-- Предметы мира: id — модель в Roblox, size и at — размер и середина от точки опоры (лицо +Z), parts — сустав подвижных частей, screens — плоские экраны, lights — где лампы.',
       'export type Screen = { at: Vector3, look: Vector3, up: Vector3, w: number, h: number }',
       'export type Prop = { id: number, size: Vector3, at: Vector3, tris: number, parts: { [string]: { joint: Vector3? } }, screens: { [string]: Screen }?, lights: { [string]: Vector3 }? }',
       'local v = Vector3.new','local props: { [string]: Prop } = {']; n=0
    for name in sorted(ids):
        p=f'{GLB}/{name}.json'; j=ids[name].get('info') or json.load(open(p))
        parts=', '.join(f'{key(k)} = {{ '+(f'joint = {v(q["joint"])} ' if any(abs(c)>1e-3 for c in q['joint']) else '')+'}' for k,q in sorted(j['parts'].items()))
        t=f'id = {ids[name]["asset"]}, size = {v(j["size"])}, at = {v(j["at"])}, tris = {j["tris"]}, parts = {{ {parts} }}'
        if j.get('screens'): t+=', screens = { '+', '.join(f'{key(k)} = {{ at = {v(s["at"])}, look = {v(s["look"])}, up = {v(s["up"])}, w = {num(s["w"])}, h = {num(s["h"])} }}' for k,s in sorted(j['screens'].items()))+' }'
        if j.get('lights'): t+=', lights = { '+', '.join(f'{key(k)} = {v(a)}' for k,a in sorted(j['lights'].items()))+' }'
        L.append(f'\t{key(AS.get(name,name))} = {{ {t} }},'); n+=1
    open(OUT,'w').write('\n'.join(L+['}','return props','']).replace('{  }','{}')); print('Props.luau: предметов',n)
def main(names):
    from up import upload
    ids=load(); todo=[]
    for p in sorted(glob.glob(GLB+'/*.glb')):
        n=os.path.basename(p)[:-4]
        if names and n not in names or not os.path.exists(p[:-4]+'.json'): continue
        h=hashlib.sha1(open(p,'rb').read()).hexdigest()[:16]
        if (ids.get(n) or {}).get('hash')!=h: todo.append((n,p,h))
    print('грузить',len(todo),flush=True)
    with ThreadPoolExecutor(4) as ex:
        jobs={ex.submit(upload,p,'prompts '+AS.get(n,n)):(n,p,h) for n,p,h in todo}
        for j in as_completed(jobs):
            n,p,h=jobs[j]; a,r=j.result()
            if a: ids[n]=dict(hash=h,asset=str(a),info=json.load(open(p[:-4]+'.json'))); save(ids); print('есть',n,a,flush=True)
            else: print('не загрузилось',n,str(r)[:300],flush=True)
    write(ids)
if __name__=='__main__':
    if sys.argv[1:]==['write']: write(load())
    else: main(sys.argv[1:])
