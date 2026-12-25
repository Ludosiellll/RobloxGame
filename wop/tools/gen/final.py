"""Сводит тело из частей в одну сетку с общим рисунком и достаёт пять цветов с самого тела."""
import sys,json,os,zlib,colorsys,numpy as np
D=__import__('os').environ['GEN']+'/'; sys.path.insert(0,D)
from types import SimpleNamespace as N
from dec import read as rd
from PIL import Image
def read(path):
    z=np.load(path+'.npz'); return N(core=z['c'] if 'c' in z else None,part=z['k'] if 'k' in z else None,head=z['h'] if 'h' in z and z['h'].any() else None,points=z['p'],faces=z['f'],attributes=[dict(attribute_type=3,data=z['u'])])
def merge(src,i,rec,out):
    parts=rec['parts']; many=len(parts)>1; P=[];F=[];U=[];T=[];HD=[];CO=[];KK=[];G=['head','body','left arm','right arm','left leg','right leg'];o=0
    fs=[f'{src}/{i}_{k}' for k in range(len(parts))] if many else [f'{src}/{i}']
    for k,(f,p) in enumerate(zip(fs,parts)):
        m=rd(f+'.mesh'); v=np.array(m.points,float); uv=np.array([a for a in m.attributes if a['attribute_type']==3][0]['data'],float)
        if many: c=p['cf']; v=v@np.array(c[3:]).reshape(3,3).T+np.array(c[:3])
        KK.append(np.full(len(v),G.index(p['up']) if many and p['up'] in G else 1)); CO.append(np.full(len(v),not(many and p['up'] in('wings','tail')))); HD.append(np.full(len(v),many and p['up']=='head')); P.append(v);F.append(np.array(m.faces)+o);o+=len(v);T.append(Image.open(f+'.png').convert('RGB').resize((512,512),0)); w=uv.copy(); w[:,0]=(k+np.clip(uv[:,0],0.001,.999))/len(fs); U.append(w)
    im=Image.new('RGB',(512*len(fs),512)); [im.paste(t,(512*k,0)) for k,t in enumerate(T)]; im.save(f'{out}/{i}.png')
    p=np.concatenate(P);f=np.concatenate(F);u=np.concatenate(U); np.savez(f'{out}/{i}.mesh.npz',p=p,f=f,u=u,h=np.concatenate(HD),c=np.concatenate(CO),k=np.concatenate(KK)); return p,f,u,np.array(im)/255
def colors(p,f,u,im):
    a=np.linalg.norm(np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]),axis=1); t=u[f].mean(1); h,w,_=im.shape
    c=im[(np.clip(t[:,1],0,.999)*h).astype(int),(np.clip(t[:,0],0,.999)*w).astype(int)]
    L=[]; left=a.copy()
    for _ in range(5):
        if left.sum()<a.sum()*.02: break
        q=(c*8).astype(int); key=q[:,0]*81+q[:,1]*9+q[:,2]; b=np.bincount(key,left); m=np.average(c[key==b.argmax()],axis=0,weights=left[key==b.argmax()]+1e-9)
        n=np.linalg.norm(c-m,axis=1)<.22; L.append((left[n].sum()/a.sum(),m)); left[n]=0
        if left.sum()==0: break
    main=L[0][1]; hx=lambda x:'#%02x%02x%02x'%tuple(int(max(0,min(1,v))*255) for v in x); H=colorsys.rgb_to_hsv(*main); sat=lambda x:colorsys.rgb_to_hsv(*x)[1]*colorsys.rgb_to_hsv(*x)[2]
    rest=[m for s,m in L[1:] if s>.06]; second=max(rest,key=lambda m:sat(m)+np.linalg.norm(m-main)*.5) if rest else np.array(colorsys.hsv_to_rgb((H[0]+.06)%1,min(1,H[1]+.15),H[2]*.62))
    light=np.array(colorsys.hsv_to_rgb(H[0],.1,1)); dark=np.array(colorsys.hsv_to_rgb(H[0] if H[1]>.12 else .62,.6,.27)); sh=colorsys.rgb_to_hsv(*second)
    other=[m for m in rest if np.linalg.norm(m-second)>.3 and sat(m)>.45]; accent=other[0] if other else np.array(colorsys.hsv_to_rgb((sh[0]+.45)%1 if sh[1]>.2 else .12,.72,1))
    return [hx(x) for x in(main,second,light,dark,accent)]
if __name__=='__main__':
    out=sys.argv[1]; R={}
    for s in sys.argv[3:]:
        for r in json.load(open(f'{s}/r.json')): R[r['id']]=(s,r)
    A=[]
    for p in json.load(open(sys.argv[2])):
        s,r=R[p['id']]; g=merge(s,p['id'],r,out); k=zlib.crc32(p['name'].encode()); cr=p.get('creature')
        A.append(dict(p,kind='creature' if cr else 'thing',colors=colors(*g),face='coward' if p['mood'] in('scared','shy','sleepy','sad','silly') else 'sly',arms=['brawler','claws'][k%2],legs=['boots','paws'][k//2%2],size='normal',own_eyes=bool(cr),tris=len(g[1]))); A[-1].update(p.get('set',{}))
        print(p['id'],A[-1]['mood'],A[-1]['face'],A[-1]['arms'],A[-1]['legs'],A[-1]['colors'],A[-1]['tris'])
    json.dump(A,open(out+'/passports.json','w'),indent=1)
