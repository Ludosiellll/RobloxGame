import sys,json,time,subprocess,os; sys.path.insert(0,'/home/user/robloxgame/wop/tools'); import cloud
D=__import__('os').environ['GEN']+'/'
def run(name,L,path=None):
    src=open(D+'gen.luau').read().replace('__LIST__',json.dumps(L))
    t={"path":path} if path else cloud.call("POST",f"universes/{cloud.U}/places/{cloud.P}/luau-execution-session-tasks",{"script":src,"timeout":"110s"})
    if "path" not in t: sys.exit(t)
    print(t["path"],flush=True)
    for _ in range(48):
        s=cloud.call("GET",t["path"])
        if s.get("state") not in("QUEUED","PROCESSING",None): break
        time.sleep(2)
    if s.get("state")!="COMPLETE": sys.exit(json.dumps(s)[:600])
    r=json.loads(s["output"]["results"][0]); o=D+name; os.makedirs(o,exist_ok=True); json.dump(r,open(o+'/r.json','w'),indent=1)
    def get(i,f):
        u=cloud.call("GET",f"https://apis.roblox.com/asset-delivery-api/v1/assetId/{i}")
        if "location" not in u: return print("no",i,u)
        subprocess.run(["curl","-sS","--compressed","-m","40","-o",f,u["location"]])
    for x in r:
        print(f'{x["t"]:.1f}',x["id"],x.get("err") or 'ok',x.get('up') or '',x.get('why') or '',[round(v,2) for v in x.get("size",[])])
        if len(x.get("parts") or [])>1:
            print('   ',[(p["up"],p["n"],[round(v,2) for v in p["s"]],bool(p.get("mesh"))) for p in x["parts"]])
            for k,p in enumerate(x["parts"]):
                if p.get("mesh"): get(p["mesh"],f'{o}/{x["id"]}_{k}.mesh'); get(p["tex"],f'{o}/{x["id"]}_{k}.png')
        elif x.get("mesh"): get(x["mesh"],f'{o}/{x["id"]}.mesh'); get(x["tex"],f'{o}/{x["id"]}.png')
if __name__=="__main__": run(sys.argv[1],json.load(open(sys.argv[2])),*sys.argv[3:4])
