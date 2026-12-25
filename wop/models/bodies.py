"""Тела бойцов: каждая деталь слеплена вокруг своего сустава. Вперёд -Y, вверх Z, правая сторона +X (левую зеркалит игра).
Запуск: $P bodies.py [часть имени …] — лепит и пишет kit/. Семейства: faces, people, animals, wings, soft, cars."""
import sys,time,importlib
from clay import *
K={}; MARKS={}
def part(f=None,**marks):
    def w(g): K[g.__name__]=g; MARKS[g.__name__]=marks or None; return g
    return w(f) if f else w
D=.5; DK=(.13,.12,.13); BONE=(.96,.93,.84); INK=(.045,.04,.05); GUM=(.42,.06,.09); TNG=(.86,.3,.36); STEEL=(.42,.44,.47)
def build(n): reset(); r=K[n](); return finish(n,r if isinstance(r,list) else [r])
FILES=('faces','people','heads','animals','wings','soft','cars','second','third')
if __name__=='__main__':
    sys.modules['bodies']=sys.modules['__main__']
    for m in FILES:
        if os.path.exists(f'{HERE}/{m}.py'): importlib.import_module(m)
    t=time.time(); a=sys.argv[1:]
    for n in list(K):
        if not a or any(n==x or (x.endswith('*') and n.startswith(x[:-1])) for x in a): save(build(n),MARKS[n])
    print('готово',round(time.time()-t,1),'с')
