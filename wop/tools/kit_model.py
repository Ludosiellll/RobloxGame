#!/usr/bin/env python3
"""Kit.luau → assets/Kit.rbxmx: папка Kit с MeshPart'ами, которую rojo кладёт в ReplicatedStorage. Клиент клонирует детали из неё.
Запуск: python3 tools/kit_model.py [--check] — с --check файл прогоняется через rojo и lune (нужна переменная ROBLOX_TOOLS)."""
import os,re,subprocess,sys,json,tempfile
W=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); SRC=W+'/src/shared/data/Kit.luau'; OUT=W+'/assets/Kit.rbxmx'
ROW=re.compile(r'\["(\w+)"\] = \{ id = "([^"]*)", size = v\(([^)]*)\)')
def vec(tag,name,v): return f'<{tag} name="{name}"><X>{v[0]}</X><Y>{v[1]}</Y><Z>{v[2]}</Z></{tag}>'
def main():
    rows=ROW.findall(open(SRC).read()); L=['<roblox version="4">','<Item class="Folder" referent="KIT"><Properties><string name="Name">Kit</string></Properties>']; n=skip=0
    for name,mesh,size in rows:
        if not mesh: skip+=1; continue
        s=[float(x) for x in size.split(',')]; n+=1
        L.append(f'<Item class="MeshPart" referent="K{n}"><Properties><string name="Name">{name}</string><Content name="MeshId"><url>{mesh}</url></Content>'
            +vec('Vector3','InitialSize',s)+vec('Vector3','size',s)
            +'<bool name="Anchored">true</bool><bool name="CanCollide">false</bool><bool name="CanQuery">false</bool><bool name="CanTouch">false</bool><bool name="Massless">true</bool>'
            +'<token name="CollisionFidelity">2</token><token name="RenderFidelity">0</token><token name="Material">272</token><Color3uint8 name="Color3uint8">4294967295</Color3uint8></Properties></Item>')
    L+=['</Item>','</roblox>','']; os.makedirs(os.path.dirname(OUT),exist_ok=True); open(OUT,'w').write('\n'.join(L)); print(f'Kit.rbxmx: деталей {n}, без сетки {skip}')
    return n
def check(n):
    T=os.environ['ROBLOX_TOOLS']+'/bin/'
    with tempfile.TemporaryDirectory() as d:
        json.dump({"name":"Kit","tree":{"$className":"DataModel","ReplicatedStorage":{"$className":"ReplicatedStorage","Kit":{"$path":os.path.abspath(OUT)}}}},open(d+'/default.project.json','w'))
        subprocess.run([T+'rojo','build',d,'-o',d+'/kit.rbxl'],check=True)
        open(d+'/look.luau','w').write('''local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local game = roblox.deserializePlace(fs.readFile("%s/kit.rbxl"))
local kit, n, bad = game:GetService("ReplicatedStorage"):FindFirstChild("Kit"), 0, 0
for _, p in kit:GetChildren() do
	n += 1
	if not p:IsA("MeshPart") or p.Size.X <= 0 or not tostring(p.MeshContent):find("rbxassetid://%%d") then bad += 1 end
end
print(n, bad)'''%d)
        r=subprocess.run([T+'lune','run',d+'/look.luau'],capture_output=True,text=True); print('rojo и lune прочли:',r.stdout.strip() or r.stderr[:600]); assert r.stdout.split()==[str(n),'0'],'файл прочитан не полностью'
if __name__=='__main__':
    n=main()
    if '--check' in sys.argv: check(n)
