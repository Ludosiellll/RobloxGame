"""Сетка Roblox 7.00 (Draco внутри COREMESH) + PNG -> GLB."""
import sys,struct,os,numpy as np
def read(f):
    """Только главная сетка: в файле следом лежат упрощённые копии (кусок LODS), их грани отбрасываем."""
    import DracoPy
    from types import SimpleNamespace as N
    b=open(f,'rb').read(); i=13; m=None; cut=None
    while i<len(b):
        n=b[i:i+8].rstrip(b'\0').decode(); v,l=struct.unpack('<II',b[i+8:i+16]); d=b[i+16:i+16+l]; i+=16+l
        if n=='COREMESH':
            if v!=2: raise SystemExit(f'COREMESH {v}')
            sz=struct.unpack('<I',d[:4])[0]; m=DracoPy.decode(d[4:4+sz])
        elif n=='LODS':
            k=struct.unpack('<I',d[3:7])[0]; cut=struct.unpack(f'<{k}I',d[7:7+4*k])
    F=np.array(m.faces)
    if cut and len(cut)>1 and cut[1]>0: F=F[:cut[1]]
    return N(points=m.points,faces=F,attributes=m.attributes,lods=cut)

if __name__=='__main__':
    for f in sys.argv[1:]:
        m=read(f); p=np.array(m.points); print(m.lods,os.path.basename(f),p.shape,np.array(m.faces).shape,p.min(0).round(2),p.max(0).round(2))
        for a in m.attributes: x=np.array(a['data']); print('  ',a['unique_id'],a['attribute_type'],x.shape,x.reshape(-1)[:4])
