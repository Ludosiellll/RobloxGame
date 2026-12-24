"""Набор деталей в игру: kit/*.glb (+ kit/*.json с пометками) → Roblox → ../src/shared/data/Kit.luau.
Грузит только новое и изменённое (по хэшу файла), номера помнит в ids.json. Запуск: python3 publish_kit.py [часть имени | тела]; «тела» — всё, кроме снаряжения и предметов
Место и размер детали берутся из самого glb, поэтому json нужен только для пометок (on, face, facew, arm, leg и любых других)."""
import sys,os,json,glob,struct,hashlib,re,time
from concurrent.futures import ThreadPoolExecutor,as_completed
H=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[H,H+'/../tools']
IDS,OUT=H+'/ids.json',H+'/../src/shared/data/Kit.luau'
def bounds(p):
    """Границы сетки в осях игры (glTF и Roblox: вверх Y, вперёд Z) и число треугольников."""
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=json.loads(b[20:20+n]); lo=[9e9]*3; hi=[-9e9]*3; tris=0
    for node in g['nodes']:
        if 'mesh' not in node: continue
        t=node.get('translation',[0,0,0])
        for q in g['meshes'][node['mesh']]['primitives']:
            a=g['accessors'][q['attributes']['POSITION']]; tris+=g['accessors'][q['indices']]['count']//3
            lo=[min(lo[i],a['min'][i]+t[i]) for i in range(3)]; hi=[max(hi[i],a['max'][i]+t[i]) for i in range(3)]
    return lo,hi,tris
def meshes(assets,each=lambda r:None):
    """asset модели → id сетки: спрашиваем настоящий сервер пачками."""
    import cloud,io,contextlib
    out={}
    for i in range(0,len(assets),30):
        s='local I=game:GetService("InsertService") for _,id in {'+','.join(map(str,assets[i:i+30]))+'} do local ok,m=pcall(I.LoadAsset,I,id) if ok then local p=m:FindFirstChildWhichIsA("MeshPart",true) print("KIT",id,p and p.MeshId or "нет",p and tostring(p.MeshSize)) m:Destroy() else print("KIT",id,"ошибка",m) end end'
        for wait in(0,20,40,60): # сервер один на всех: занят — ждём и повторяем
            time.sleep(wait); f=io.StringIO()
            with contextlib.redirect_stdout(f): cloud.run(s,'120s',150)
            r=dict(re.findall(r'KIT (\d+) \D*?(\d{6,})',f.getvalue()))
            if r: break
        else: print('сервер не ответил:',f.getvalue().strip()[:200])
        out.update(r); each(r); time.sleep(3)
    return out
def lua(v):
    if isinstance(v,bool): return str(v).lower()
    if isinstance(v,(int,float)): return ('%.4f'%v).rstrip('0').rstrip('.') if v else '0'
    if isinstance(v,str): return json.dumps(v,ensure_ascii=False)
    if isinstance(v,(list,tuple)): return '{ '+', '.join(map(lua,v))+' }'
    return '{ '+', '.join(f'{k} = {lua(x)}' for k,x in v.items())+' }'
def marks(n,p):
    """Пометки детали: свой json (и его meta) плюс точка крепления и краски из @k(…) в gear.py и things.py."""
    j=json.load(open(p)) if os.path.exists(p) else {}; e={**{k:x for k,x in j.items() if k!='meta'},**j.get('meta',{})}
    if n in DECL and 'on' not in e: e.update(DECL[n])
    own=re.sub(r'_(2|3|own|metal|glow|glass)$','',n)
    if own in NOUN and e.get('face'): e.update(noun=NOUN[own],body=own)
    e.pop('want',None)
    return {k:x for k,x in e.items() if x is not None and k not in('name','tris','lo','hi','id','size','at','hash')}
def decl():
    out={}
    for f in('gear','things'):
        if not os.path.exists(f'{H}/{f}.py'): continue
        for on,a,n in re.findall(r"@k\('(\w+)'([^\n]*)\)\s*\n(?:@[^\n]*\n)*def (\w+)",open(f'{H}/{f}.py').read()):
            d=dict(on=on); d.update({q.lower():v for q,v in re.findall(r"\b([ABC])='([^']*)'",a)}); out[n.rstrip('_')]=d
    return out
def nouns():
    """th_имя → id из словаря (@t('id') в things.py)."""
    p=f'{H}/things.py'; return {'th_'+n.rstrip('_'):i for i,n in re.findall(r"@t\('([^']+)'[^\n]*\)\s*\n(?:@[^\n]*\n)*def (\w+)",open(p).read())} if os.path.exists(p) else {}
DECL=decl(); NOUN=nouns()
def write(ids):
    L=['--!strict','-- Файл создаёт models/publish_kit.py. Руками не менять.','-- id — сетка, size — размер, at — середина сетки от сустава или точки крепления; остальное — пометки детали.',
       'export type Part = { id: string, size: Vector3, at: Vector3, tris: number, [string]: any }','local v = Vector3.new','local kit: { [string]: any } = {']; total=0
    for p in sorted(glob.glob(H+'/kit/*.glb')):
        n=os.path.basename(p)[:-4]; lo,hi,tris=bounds(p); total+=1; e=ids.get(n) or {}
        if n.startswith('t_'): continue
        q=lambda a:'v('+', '.join(lua(round(x,4)) for x in a)+')'; extra=marks(n,p[:-4]+'.json')
        t=''.join(f', {k} = {lua(x)}' for k,x in extra.items())
        L.append(f'\t["{n}"] = {{ id = "{"rbxassetid://"+e["mesh"] if e.get("mesh") else ""}", size = {q([hi[i]-lo[i] for i in range(3)])}, at = {q([(hi[i]+lo[i])/2 for i in range(3)])}, tris = {tris}{t} }},')
    L+=['}','return kit','']; open(OUT,'w').write('\n'.join(L)); print('Kit.luau: деталей',total)
def load(): return json.load(open(IDS)) if os.path.exists(IDS) else {}
def save(ids): json.dump(ids,open(IDS+'.tmp','w'),indent=0,sort_keys=True,ensure_ascii=False); os.replace(IDS+'.tmp',IDS)
def mine(n,part):
    if part!='тела': return part in n
    own=re.sub(r'(_(2|3|l|x|own|metal|glow|glass))+$','',n); return n not in DECL and own not in DECL and not n.startswith('th_')
def main(part=''):
    from up import upload
    todo=[]; ids=load()
    for p in sorted(glob.glob(H+'/kit/*.glb')):
        n=os.path.basename(p)[:-4]; h=hashlib.sha1(open(p,'rb').read()).hexdigest()[:16]
        if mine(n,part) and not n.startswith('t_') and (ids.get(n) or {}).get('hash')!=h: todo.append((n,p,h))
    print('грузить',len(todo))
    with ThreadPoolExecutor(5) as ex:
        jobs={ex.submit(upload,p,'prompts '+n):(n,h) for n,p,h in todo}
        for j in as_completed(jobs):
            n,h=jobs[j]; a,r=j.result()
            if a: ids=load(); ids[n]=dict(hash=h,asset=str(a)); save(ids)
            else: print('не загрузилось',n,str(r)[:300])
    ids=load(); need=[n for n,e in ids.items() if e.get('asset') and not e.get('mesh')]
    if need:
        def keep(r): # номера пишем сразу: оборвалось — продолжим отсюда
            ids=load()
            for n,e in ids.items():
                if e.get('asset') in r: e['mesh']=r[e['asset']]
            save(ids)
        meshes([ids[n]['asset'] for n in need],keep); ids=load(); left=[n for n in need if not ids[n].get('mesh')]
        if left: print('без сетки осталось',len(left),*left[:20])
    write(ids)
if __name__=='__main__':
    if sys.argv[1:]==['write']: write(load()) # только пересобрать Kit.luau, без сети
    else: main(*sys.argv[1:])
