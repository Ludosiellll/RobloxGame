"""Собрать место и отправить в Roblox. python3 tools/place.py saved — черновик, игроки его не видят; published — выпустить игру.
python3 tools/place.py boot НОМЕР — поднять сервер этой версии на настоящем Roblox (tools/boot.luau)."""
import json,os,subprocess,sys,time
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,R+"/tools"); import cloud
def build():
    f=R+"/build/place.rbxlx"; os.makedirs(R+"/build",exist_ok=True); subprocess.run([os.environ["ROBLOX_TOOLS"]+"/bin/rojo","build",R+"/default.project.json","-o",f],check=True); return f
def send(kind):
    f=build(); u=f"https://apis.roblox.com/universes/v1/{cloud.U}/places/{cloud.P}/versions?versionType={kind}"
    r=subprocess.run(["curl","-sS","-m","110","-X","POST",u,"-H","content-type: application/xml","--data-binary","@"+f],capture_output=True,text=True); print(kind,os.path.getsize(f)//1024,"КБ",r.stdout[:300],r.stderr[:200]); return json.loads(r.stdout).get("versionNumber")
def boot(v,script="boot.luau",timeout="120s"):
    t=cloud.call("POST",f"universes/{cloud.U}/places/{cloud.P}/versions/{v}/luau-execution-session-tasks",{"script":open(R+"/tools/"+script).read(),"timeout":timeout})
    if "path" not in t: return print(t)
    print("задача",t["path"],flush=True)
    for _ in range(300):
        s=cloud.call("GET",t["path"])
        if s.get("state") not in ("QUEUED","PROCESSING",None): break
        time.sleep(2)
    print(s.get("state"),json.dumps(s.get("error") or s.get("output"),ensure_ascii=False)[:3000])
    l=cloud.call("GET",t["path"]+"/logs?view=STRUCTURED&maxPageSize=100")
    for g in l.get("luauExecutionSessionTaskLogs",[]):
        for m in g.get("structuredMessages",[]): print(m.get("messageType",""),m.get("message","")[:500])
if __name__=="__main__":
    a=sys.argv[1]
    if a=="boot": boot(*sys.argv[2:])
    else: send({"saved":"Saved","published":"Published"}[a])
