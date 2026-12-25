import sys,json,time,re; sys.path.insert(0,'/home/user/robloxgame/wop/tools'); import cloud
D=__import__('os').environ['GEN']+'/'
L=json.loads(sys.argv[2])
t=cloud.call("POST",f"universes/{cloud.U}/places/{cloud.P}/luau-execution-session-tasks",{"script":open(D+'pass.luau').read().replace('__LIST__',json.dumps(L)),"timeout":"60s"})
for _ in range(35):
    s=cloud.call("GET",t["path"])
    if s.get("state") not in("QUEUED","PROCESSING",None): break
    time.sleep(1.5)
if s.get("state")!="COMPLETE": sys.exit(json.dumps(s)[:500])
r=json.loads(s["output"]["results"][0]); json.dump(r,open(D+sys.argv[1]+'.json','w'),indent=1)
for x in r:
    m=re.search(r'\{.*\}',x.get("text") or '',re.S); j=None
    try: j=json.loads(m.group(0))
    except Exception as e: pass
    print(f'{x["t"]:.1f}',x["p"],'|',x.get("err") or (json.dumps(j) if j else 'BAD '+str(x.get("text"))[:300]))
