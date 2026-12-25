"""Полная игра на настоящем сервере Roblox: сервер и экран живут в одном мире, игрок поддельный, почта — петля (tools/real/Real.luau).
python3 tools/real.py build            собрать build/real.rbxlx и отправить черновиком
python3 tools/real.py run НОМЕР [файл] прогнать сценарий (tools/real/play.luau)"""
import json,os,re,shutil,subprocess,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R+"/tools"); import cloud,place
FAKE="Players RunService ContextActionService GuiService UserInputService SocialService StarterGui CaptureService DataStoreService MemoryStoreService MarketplaceService PolicyService LocalizationService AnalyticsService TextService".split()
def build():
    O=R+"/build/real"; shutil.rmtree(O,ignore_errors=True); shutil.copytree(R+"/src",O+"/src")
    for d,_,fs in os.walk(O+"/src"):
        for f in fs:
            p=d+"/"+f; s=open(p).read()
            for n in FAKE: s=s.replace(f'game:GetService("{n}")',f'(require(game.ReplicatedStorage.Real) :: any).{n}')
            if f=="Seat.luau": assert "folder.Parent = player" in s; s=s.replace("folder.Parent = player","folder.Parent = (player :: any).PlayerGui")
            if f=="Main.server.luau": assert "not OWN[child.Name]" in s; s=s.replace("local OWN = {","local OWN = { Main = true,")
            if f=="Net.luau": s='local R = require(game.ReplicatedStorage.Real) :: any\nreturn R.Net'
            if f in("Main.server.luau","Main.client.luau"): os.remove(p); p=d+"/Main.luau"; s+="\nreturn nil\n"
            open(p,"w").write(s)
    j=json.load(open(R+"/default.project.json")); t=j["tree"]; t["ReplicatedStorage"]["Shared"]["$path"]="src/shared"; t["ReplicatedStorage"]["Kit"]["$path"]="../../assets/Kit.rbxmx"; t["ReplicatedStorage"]["Real"]={"$path":"../../tools/real/Real.luau"}
    # экран лежит в ReplicatedStorage: на сервере StarterPlayer не нужен
    t["ReplicatedStorage"]["Client"]={"$path":"src/client"}; del t["StarterPlayer"]
    json.dump(j,open(O+"/default.project.json","w")); f=O+"/real.rbxlx"; subprocess.run([os.environ["ROBLOX_TOOLS"]+"/bin/rojo","build",O+"/default.project.json","-o",f],check=True); return f
if __name__=="__main__":
    if sys.argv[1]=="build": place.build=build; print(place.send("Saved"))
    else: place.boot(sys.argv[2],"real/"+(sys.argv[3] if len(sys.argv)>3 else "play.luau"),"290s")
