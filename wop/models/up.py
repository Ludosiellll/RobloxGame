import sys,json,subprocess,time,os
def curl(*a): return subprocess.run(['curl','-s','-m','60',*a],capture_output=True,text=True).stdout
def upload(path,name,kind='Model',ct='model/gltf-binary',desc='War of Prompts'):
    req=json.dumps({"assetType":kind,"displayName":name,"description":desc,"creationContext":{"creator":{"userId":"1407395033"}}})
    r=curl('-X','POST','https://apis.roblox.com/assets/v1/assets','--form-string','request='+req,'-F',f'fileContent=@{path};type={ct}')
    try: op=json.loads(r)['path']
    except Exception: return None,r[:400]
    for i in range(20):
        time.sleep(1.5+i*.4); r=json.loads(curl('https://apis.roblox.com/assets/v1/'+op) or '{}')
        if r.get('done'): return (r.get('response') or {}).get('assetId'),r
    return None,r
if __name__=='__main__': print(upload(*sys.argv[1:]))
