"""Заводит пропуска и товары War of Prompts и картинки к ним; повторный запуск ничего не дублирует.
python3 tools/store.py goods [on]      создать или обновить всё из store/goods.json, записать store/ids.json; без on — снято с продажи; goods off a b — только эти ключи
python3 tools/store.py icon a.png      значок игры
python3 tools/store.py thumbs a.png …  обложки страницы и главной
python3 tools/store.py about           название и описание из store/about.json
python3 tools/store.py badges          значки из store/badges.json с картинками store/img/badge_<ключ>.png (512 × 512, без текста, важное внутри круга);
  платных не создаёт: пять в сутки бесплатно, остальные — тем же запуском на следующий день; номера пишет в store/badges.json и data/Badges.luau
  поля запроса: create.roblox.com/docs/cloud/reference/features/badges"""
import json,os,re,subprocess,sys,time,uuid
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); U,P,O=10794145442,104224348793130,"1407395033"
A="https://apis.roblox.com/"
def call(m,u,*form,data=None):
    a=["curl","-sS","-m","90","-X",m,"-w","\n%{http_code}",u if u.startswith("https:") else A+u]
    for f in form: a+=f
    if data is not None: a+=["-H","content-type: application/json","-d",json.dumps(data)]
    o=subprocess.run(a,capture_output=True,text=True); b,_,c=o.stdout.rpartition("\n")
    try: j=json.loads(b)
    except Exception: j={"raw":b[:300]+o.stderr[:200]}
    if not c.startswith("2"): print("!",m,u,c,json.dumps(j)[:400])
    return c.startswith("2"),j
def listall(kind):
    out,tok={}, ""
    while True:
        u=f"game-passes/v1/universes/{U}/game-passes/creator" if kind=="pass" else f"developer-products/v2/universes/{U}/developer-products/creator"
        ok,j=call("GET",u+"?pageSize=50"+(f"&pageToken={tok}" if tok else ""))
        if not ok: sys.exit("список не прочитан, ничего не создаю")
        for g in j.get("gamePasses") or j.get("developerProducts") or []: out[g["name"]]=g.get("gamePassId") or g.get("productId")
        tok=j.get("nextPageToken")
        if not tok: return out
def goods(sale="off",*only):
    G=[g for g in json.load(open(R+"/store/goods.json")) if not only or g["key"] in only]; f=R+"/store/ids.json"; ids=json.load(open(f)) if os.path.exists(f) else {}
    have={k:listall(k) for k in("pass","product")}
    for g in G:
        base=f"game-passes/v1/universes/{U}/game-passes" if g["kind"]=="pass" else f"developer-products/v2/universes/{U}/developer-products"
        img=f"{R}/store/img/{g['key']}.png"; form=[["--form-string",f"name={g['name']}"],["--form-string",f"description={g['desc']}"],["--form-string",f"isForSale={str(sale=='on').lower()}"],["--form-string",f"price={g['price']}"]]
        if os.path.exists(img): form.append(["-F",f"imageFile=@{img};type=image/png"])
        i=ids.get(g["key"]) or have[g["kind"]].get(g["name"])
        if i: ok,j=call("PATCH",f"{base}/{i}",*form)
        else: ok,j=call("POST",base,*form); i=j.get("gamePassId") or j.get("productId")
        if i: ids[g["key"]]=i; json.dump(ids,open(f,"w"),indent=1)
        print(g["key"],i,"ok" if ok else "ОШИБКА"); time.sleep(.5)
def upload(p,name):
    q={"assetType":"Image","displayName":name,"description":"War of Prompts","creationContext":{"creator":{"userId":O},"assetPrivacy":"OpenUse"}}
    ok,j=call("POST","assets/v1/assets",["--form-string","request="+json.dumps(q)],["-F",f"fileContent=@{p};type=image/png"])
    if not ok: sys.exit("картинка не загружена")
    for _ in range(30):
        time.sleep(2); _,s=call("GET","assets/v1/"+j["path"])
        if s.get("done"): print(p,s["response"]["assetId"],s["response"].get("moderationResult")); return s["response"]["assetId"]
    sys.exit("загрузка не закончилась")
def icon(p):
    i=upload(p,"Icon"); print(call("PATCH",f"assets/v1/assets/{P}?updateMask=icon",["--form-string","request="+json.dumps({"assetId":str(P),"icon":f"assets/{i}"})]))
def thumbs(*ps):
    ids=[upload(p,"Thumbnail") for p in ps]
    print(call("PATCH",f"assets/v1/assets/{P}?updateMask=previews",["--form-string","request="+json.dumps({"assetId":str(P),"previews":[{"asset":f"assets/{i}"} for i in ids]})]))
    T=f"thumbnail-personalization-api/v1/universes/{U}/"; home=[]
    for p in ps:
        ok,j=call("POST",T+"thumbnails/uploads",["-F",f"files=@{p};type=image/png"])
        for op in (j.get("fileToOperationIdDict") or {}).values():
            for _ in range(30):
                time.sleep(3); _,s=call("GET",T+f"thumbnails/uploads/status?operationIds={op}"); d=(s.get("uploadThumbnailStatusDict") or {}).get(op)
                if d and d.get("homepageThumbnailId"): home.append(d["homepageThumbnailId"]); break
    print(home); 
    if home: print(call("POST",T+"personalization/create",data={"homepageThumbnailIds":home[:5]}))
def about():
    print(call("PATCH",f"cloud/v2/universes/{U}/places/{P}?updateMask=displayName,description,serverSize",data=json.load(open(R+"/store/about.json"))))
def badges():
    f,lua=R+"/store/badges.json",R+"/src/shared/data/Badges.luau"; B=json.load(open(f)); have,cur={}, ""
    while True:
        ok,j=call("GET",f"https://badges.roblox.com/v1/universes/{U}/badges?limit=100"+(f"&cursor={cur}" if cur else ""))
        if not ok or "data" not in j: sys.exit("список не прочитан, ничего не создаю")
        for b in j["data"]: have[b["name"]]=b["id"]
        cur=j.get("nextPageCursor")
        if not cur: break
    for b in B:
        img=f"{R}/store/img/badge_{b['key']}.png"; i=b["id"] or have.get(b["name"])
        if not i and not os.path.exists(img): print(b["key"],"нет картинки:",b["picture"]); continue
        if not i: # expectedCost=0: платный значок Roblox не создаст; ключ повтора не даст завести второй, если ответ потерялся
            once=uuid.uuid5(uuid.NAMESPACE_URL,f"{U}/{b['key']}/{b['name']}/{b['desc']}")
            ok,j=call("POST",f"legacy-badges/v1/universes/{U}/badges",["--form-string",f"name={b['name']}"],["--form-string",f"description={b['desc']}"],["--form-string","paymentSourceType=1"],["--form-string","expectedCost=0"],["--form-string","isActive=true"],["--form-string",f"idempotencyKey={once}"],["-F",f"files=@{img};type=image/png"])
            i=ok and j.get("id")
            if not i: sys.exit(f"{b['key']} не создан; код 18 — бесплатные на сегодня кончились, повтори завтра")
        b["id"]=i; open(f,"w").write("[\n"+",\n".join(" "+json.dumps(x,ensure_ascii=False,separators=(",",":")) for x in B)+"\n]\n")
        s=open(lua).read(); open(lua,"w").write(re.sub(rf'(key = "{b["key"]}", id = )\d+',rf"\g<1>{i}",s))
        ok,_=call("PATCH",f"legacy-game-internationalization/v1/badges/{i}/name-description/language-codes/ru",data={"name":b["ru"],"description":b["ruDesc"]})
        print(b["key"],i,"ok" if ok else "создан, но без русского текста"); time.sleep(.5)
if __name__=="__main__": globals()[sys.argv[1]](*sys.argv[2:])
