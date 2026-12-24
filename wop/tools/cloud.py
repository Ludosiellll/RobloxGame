import json,subprocess,sys,time
U,P=10794145442,104224348793130
B="https://apis.roblox.com/cloud/v2/"
def call(m,u,d=None):
    a=["curl","-sS","-m","40","-X",m,B+u if not u.startswith("http") else u]
    if d is not None: a+=["-H","content-type: application/json","--data-binary","@-"]
    r=subprocess.run(a,input=json.dumps(d) if d is not None else None,capture_output=True,text=True)
    try: return json.loads(r.stdout)
    except Exception: return {"raw":r.stdout[:500],"err":r.stderr[:300]}
def run(script,timeout="60s",wait=100):
    t=call("POST",f"universes/{U}/places/{P}/luau-execution-session-tasks",{"script":script,"timeout":timeout})
    if "path" not in t: print(t); return t
    end=time.time()+wait
    while time.time()<end:
        s=call("GET",t["path"])
        if s.get("state") not in ("QUEUED","PROCESSING",None): break
        time.sleep(2)
    print("state",s.get("state"),json.dumps(s.get("error") or s.get("output"),ensure_ascii=False)[:6000])
    l=call("GET",t["path"]+"/logs?view=STRUCTURED&maxPageSize=100")
    for g in l.get("luauExecutionSessionTaskLogs",[]):
        for m in g.get("structuredMessages",[]) or [{"message":x} for x in g.get("messages",[])]: print(m.get("messageType",""),m.get("message","")[:700])
    if "luauExecutionSessionTaskLogs" not in l: print(l)
if __name__=="__main__": run(open(sys.argv[1]).read(),*sys.argv[2:3])
