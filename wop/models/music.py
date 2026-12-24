"""Музыка боя: пишем сами, чтобы на ролики игроков никто не предъявлял прав. Нужен только numpy и ffmpeg.
Один файл-атлас: четыре темы по 40 тактов (75 с) в одном темпе и тональности — спокойная, боевая, ночная, финальная, — потом победа, поражение, разгон легендарного.
В теме пять частей по 8 тактов: каждая добавляет голос или меняет гармонию, четвёртая даёт передышку перед последней.
Круги свёрнуты: хвост последней ноты звучит в начале, шва не слышно. Запуск: python3 music.py → sound/music.ogg и список участков."""
import numpy as np, subprocess, os, functools
H=os.path.dirname(os.path.abspath(__file__)); SR=44100; BPM=128; B=60/BPM; BAR=4*B; PART=8*BAR; PARTS=5; N=int(round(PARTS*PART*SR)); R=np.random.default_rng(7)
F=lambda m:440*2**((m-69)/12)                                   # нота → частота
def env(n,a,d,p=1): t=np.arange(n)/SR; return np.minimum(1,t/max(a,1e-4))*np.exp(-np.maximum(0,t-a)/d)**p
def lp(x,fc,q=0.0):                                              # мягкий срез верхов через спектр
    X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X/np.sqrt(1+(f/fc)**4)*(1+q*np.exp(-((f-fc)/(fc*.15))**2)),len(x))
def hp(x,fc): X=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(X*((f/fc)**2/np.sqrt(1+(f/fc)**4)),len(x))
def bp(x,lo,hi): return lp(hp(x,lo),hi)
def saw(f,n,ph=0):
    t=np.arange(n)/SR; o=np.zeros(n)
    for k in range(1,int(min(40,9000/f))+1): o+=np.sin(2*np.pi*f*k*t+ph*k)/k
    return o*.55
def kick(): n=int(.42*SR); t=np.arange(n)/SR; f=46+150*np.exp(-t/.028); return np.tanh(1.9*np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.13))+.25*hp(R.normal(size=n),2500)*np.exp(-t/.004)
def snare(): n=int(.34*SR); t=np.arange(n)/SR; return .8*bp(R.normal(size=n),900,8500)*np.exp(-t/.075)+.55*np.sin(2*np.pi*(185+60*np.exp(-t/.01))*t)*np.exp(-t/.07)
def clap(): n=int(.3*SR); t=np.arange(n)/SR; e=sum(np.where(t>=d,np.exp(-(t-d)/(.008 if d<.03 else .09)),0) for d in(0,.011,.022,.033)); return .7*bp(R.normal(size=n),1100,7000)*e
def hat(d=.03): n=int(max(.06,d*5)*SR); t=np.arange(n)/SR; return .34*hp(R.normal(size=n),7500)*np.exp(-t/d)
def bell(m,d=.22):                                               # коровий колокольчик 808: два прямоугольника
    f=F(m); n=int(d*5*SR); t=np.arange(n)/SR; x=np.sign(np.sin(2*np.pi*f*t))+np.sign(np.sin(2*np.pi*f*1.4826*t)); return .3*bp(x,f*.8,5200)*(.35*np.exp(-t/d)+.65*np.exp(-t/(d*.22)))
def bass(m,d,drive=1.6): n=int(d*SR); t=np.arange(n)/SR; f=F(m)*(1+.5*np.exp(-t/.018)); x=np.sin(2*np.pi*np.cumsum(f)/SR); x=np.tanh(drive*x)*.7; e=np.minimum(1,(d-t)/.03)*np.exp(-t/(d*1.2)); return x*e
def pluck(m,d=.3): n=int(d*4*SR); return .3*lp(saw(F(m),n)+saw(F(m)*1.004,n,1),2400)*env(n,.002,d)
def pad(ms,d): n=int((d+1.2)*SR); t=np.arange(n)/SR; x=sum(saw(F(m)*k,n,p) for m in ms for k,p in((1,0),(1.006,2),(.994,4))); e=np.minimum(1,t/.5)*np.minimum(1,np.maximum(0,(d+1.2-t)/1.2)); return .085*lp(x,900)*e
class Mix:
    def __init__(s,n=N,ring=True): s.n=n; s.ring=ring; s.dry=np.zeros((2,n)); s.wet=np.zeros((2,n)); s.duck=np.zeros((2,n)); s.k=np.ones(n)
    def add(s,x,t,g=1,pan=0,wet=0,duck=False):
        i=int(round(t*SR)); L=np.array([[np.cos((pan+1)*np.pi/4)],[np.sin((pan+1)*np.pi/4)]])*g*1.2; idx=np.arange(i,i+len(x))
        if s.ring: idx%=s.n
        else: k=idx<s.n; idx=idx[k]; x=x[k]
        b=s.duck if duck else s.dry; np.add.at(b[0],idx,x*L[0]); np.add.at(b[1],idx,x*L[1])
        if wet: np.add.at(s.wet[0],idx,x*L[0]*wet); np.add.at(s.wet[1],idx,x*L[1]*wet)
    def pump(s,t,depth=.75):
        n=int(.28*SR); c=1-depth*np.exp(-np.arange(n)/SR/.09); idx=(np.arange(n)+int(t*SR))%s.n; s.k[idx]=np.minimum(s.k[idx],c)
    def out(s,drive=1.0):
        n=s.n; t=np.arange(int(1.6*SR))/SR; o=s.dry+s.duck*s.k
        for c in(0,1):                                           # зал: шум с затуханием, свёртка по кругу
            ir=np.zeros(n); r=lp(R.normal(size=len(t)),4200)*np.exp(-t/.38)*.03; ir[:min(n,len(r))]=r[:n]; o[c]+=np.fft.irfft(np.fft.rfft(s.wet[c])*np.fft.rfft(ir),n)*s.k**.5
        return np.tanh(o*drive)
pluck=functools.lru_cache(None)(pluck); bell=functools.lru_cache(None)(bell); bass=functools.lru_cache(None)(bass); pad=functools.lru_cache(None)(pad)
def flute(m,d):                                                  # мягкий голос: две гармоники, дрожание, воздух
    n=int((d+.25)*SR); t=np.arange(n)/SR; f=F(m)*(1+.004*np.sin(2*np.pi*5.2*t)*np.minimum(1,t/.35)); p=2*np.pi*np.cumsum(f)/SR
    return .5*(np.sin(p)+.28*np.sin(2*p)+.08*np.sin(3*p)+.05*bp(R.normal(size=n),900,3800))*np.minimum(1,t/.05)*np.minimum(1,np.maximum(0,(d+.25-t)/.25))
def brass(m,d):                                                  # медь для финала: пила с раскрытием
    n=int((d+.2)*SR); t=np.arange(n)/SR; x=saw(F(m),n)+saw(F(m)*1.005,n,2)+saw(F(m)*.995,n,4); w=np.minimum(1,t/.09); return .2*(lp(x,900)*(1-w)+lp(x,2600)*w)*np.minimum(1,t/.02)*np.minimum(1,np.maximum(0,(d+.2-t)/.2))
def sweep(d): n=int(d*SR); t=np.arange(n)/SR; x=R.normal(size=n); return (bp(x,300,1200)*(1-t/d)+bp(x,1500,7000)*(t/d))*(t/d)**2*.5
def crash(): n=int(2.2*SR); t=np.arange(n)/SR; return .3*hp(R.normal(size=n),4200)*np.exp(-t/.55)
def tom(m): n=int(.4*SR); t=np.arange(n)/SR; return np.sin(2*np.pi*np.cumsum(F(m)*(1+.8*np.exp(-t/.03)))/SR)*np.exp(-t/.14)
# фа минор. Гармонии по 8 тактов: (бас, аккорд)
Q={'f':(29,(53,56,60)),'db':(25,(49,53,56)),'eb':(27,(51,55,58)),'bb':(34,(46,53,58)),'c':(24,(48,52,55)),'ab':(32,(51,56,60)),'cm':(24,(48,51,55)),'gb':(30,(49,54,58))}
HOME='f f db eb f f bb c'.split(); LIFT='db eb f ab db eb c c'.split(); ROAD='f cm db ab bb f c c'.split(); DARK='f gb f gb bb gb c f'.split(); WALK='bb eb ab db bb gb c c'.split()
# мелодии: (доля от начала четырёх тактов, нота, длина в долях)
HOOK=[(0,72,1),(1.5,72,.8),(2.5,75,.4),(3,72,.8),(4,68,1.2),(5.5,68,.8),(6.5,70,.4),(7,67,.8),(8,65,1.2),(9.5,65,.8),(10.5,68,.4),(11,72,.8),(12,70,.9),(13,68,.9),(14,67,.9),(15,63,.9)]
SONG=[(0,65,2.5),(3,68,1),(4,67,2),(6,63,1.8),(8,68,2.5),(11,70,1),(12,72,3.5)]
REPLY=[(0,73,2),(2,72,1),(3,70,1),(4,70,2.5),(7,67,1),(8,68,2),(10,65,2),(12,64,1.5),(14,67,1.8)]
HIGH=[(0,77,1.5),(2,75,1),(3,73,1),(4,75,2.5),(7,72,1),(8,73,1.5),(10,72,1),(11,70,1),(12,72,3.5)]
OWL=[(1,72,1.5),(3,73,.6),(4,72,2.5),(9,70,1.2),(11,66,.8),(12,65,3)]
def tune(m,notes,voice,part,half,g,pan=0,wet=.6,up=0,**k):
    for t,n,d in notes: m.add(voice(n+up,d*B),part*PART+half*4*BAR+t*B,g,pan,wet,**k)
def start(prog,part,b): r,c=Q[prog[b]]; return part*PART+b*BAR,r,c
def pluck2(m,d): return pluck(m+12,.14)
def ding(m,d): return bell(m,.13)
def calm():
    m=Mix(); K=kick(); T=[tom(k) for k in(45,50,53)]
    for p,prog in enumerate((HOME,HOME,LIFT,WALK,HOME)):
        for b in range(8):
            t,r,c=start(prog,p,b); m.add(pad(c,BAR),t,1.1 if p==3 else .9,0,.5); m.add(bass(r+12,BAR*.9,1.05),t,.32 if p else .24)
            if p!=3:
                for i,k in enumerate((0,1,2,1,0,2,1,2)): m.add(pluck(c[k]+12,.16),t+i*B/2,.34 if i%4 else .46,(-.5,.5)[i%2],.7)
            else:
                for i,k in enumerate((0,2,1)): m.add(pluck(c[k]+24,.3),t+i*1.5*B,.22,(-.4,.4,0)[i],.9)
            if p in(1,2,4):
                for i in(2,6): m.add(hat(.02),t+i*B/2,.35,.3)
                m.add(K,t,.3); m.add(T[b%3],t+2.5*B,.22,.3,.4)
            if p==2:
                for i in range(8): m.add(hat(.012),t+(i+.5)*B/2,.18,-.4)
    for h in(0,1):
        tune(m,SONG,flute,1,h,.26); tune(m,REPLY,flute,2,h,.28); tune(m,SONG,flute,4,h,.2,-.2); tune(m,HOOK,pluck2,4,h,.26,.35)
    m.add(sweep(BAR),3*PART+7*BAR,.25,0,.4)
    return m.out(.95)
def drums(m,p,b,K,S,C,hard):
    t=p*PART+b*BAR; ks=((0,.75,1.5,2.5,3.25) if b%2 else (0,.75,1.5,2.5)) if hard else ((0,1.75,2.5) if b%2==0 else (0,1.75,2.5,3.5))
    for k in ks: m.add(K,t+k*B,.95); m.pump(t+k*B)
    for k in(1,3): m.add(S,t+k*B,.62,0,.25); m.add(C,t+k*B,.4,.1,.4)
    if b in(3,7):
        for i in range(4): m.add(S,t+(3+i/4)*B,.2+.1*i,(i-1.5)*.2,.2)
    for i in range(16 if hard else 8):
        s=i/4 if hard else i/2; m.add(hat(.09 if i%4==2 and hard else .025),t+s*B,.5 if i%2==0 else .3,.35 if i%2 else -.2)
def low(m,t,r,hard,g=1):
    up=12 if r<27 else 0
    for k,d in((0,1.4),(1.5,.9),(2.5,1.4)) if not hard else((0,.7),(.75,.7),(1.5,.9),(2.5,.7),(3.25,.7)): m.add(bass(r+up+(12 if hard and k==3.25 else 0),d*B,2.6 if hard else 1.7),t+k*B,(.62 if hard else .55)*g,duck=True)
def climb(m,p,S):                                                # вторая половина передышки — разгон
    for b,k in enumerate((4,4,8,16)):
        for i in range(k): m.add(S,p*PART+(4+b)*BAR+i*BAR/k,.12+.1*b,0,.3)
    m.add(sweep(4*BAR),p*PART+4*BAR,.55,0,.4)
def fight(hot):
    m=Mix(); K,S,C,X=kick(),snare(),clap(),crash()
    for p,prog in enumerate((HOME,ROAD,LIFT,WALK,LIFT) if hot else (HOME,HOME,ROAD,WALK,LIFT)):
        for b in range(8):
            t,r,c=start(prog,p,b); rest=p==3; hard=hot or p==4; m.add(pad(c,BAR),t,.95 if rest else .7,0,.4,duck=not rest)
            if rest:
                if b<4: m.add(K,t,.6); m.add(bass(r+12,BAR*.9,1.2),t,.4)
                else: low(m,t,r,hard,.35+.12*(b-4))
                for i,k in enumerate((0,2,1,2,0,1,2,1)): m.add(pluck(c[k]+12,.12),t+i*B/2,.2+.03*b,(-.6,.6)[i%2],.6)
                continue
            drums(m,p,b,K,S,C,hard); low(m,t,r,hard)
            for i,k in enumerate((0,2,1,2,0,1,2,1)): m.add(pluck(c[k]+12,.1),t+i*B/2,.24 if hot else .3,(-.6,.6)[i%2],.5,duck=True)
            if hot:                                              # медь держит аккорд короткими ударами
                for k in(0,1.5): [m.add(brass(n,.35*B),t+k*B,.34,(-.35,0,.35)[j],.4) for j,n in enumerate(c)]
        if p!=3: m.add(X,p*PART,.6 if p else .4,.2,.4)
    climb(m,3,S)
    for h in(0,1):
        if hot:
            tune(m,HOOK,ding,0,h,.5); tune(m,SONG,brass,1,h,.75,0,.5,12); tune(m,REPLY,brass,2,h,.75,0,.5); tune(m,HOOK,ding,2,h,.3,.4)
            tune(m,HIGH,brass,4,h,.8,0,.5); tune(m,REPLY,flute,4,h,.3,-.3); tune(m,SONG,flute,3,h,.3)
        else:
            tune(m,[x for x in HOOK if x[0]%4<1],ding,0,h,.3); tune(m,HOOK,ding,1,h,.42); tune(m,SONG,brass,2,h,.62,0,.5); tune(m,HOOK,pluck2,2,h,.3,.4)
            tune(m,REPLY,flute,3,h,.3); tune(m,HIGH,ding,4,h,.5); tune(m,REPLY,brass,4,h,.5,-.2,.5)
    return m.out(1.15 if hot else 1.0)
def night():
    m=Mix(); K=kick(); H=hat(.012); n=int(.12*SR); tick=bp(R.normal(size=n),1500,5000)*np.exp(-np.arange(n)/SR/.03)
    for p,prog in enumerate((DARK,DARK,WALK,DARK,ROAD)):
        for b in range(8):
            t,r,c=start(prog,p,b); m.add(pad(tuple(k-12 for k in c),BAR),t,1.0,0,.7); m.add(bass(r+12,BAR*.95,1.0),t,.42)
            if p in(1,2,4): m.add(K,t,.4); m.add(tick,t+2*B,.35,.1,.8)
            for i in range(6): m.add(H,t+(3+i/12)*B,.10+.02*(i%3),(-.7,.7)[b%2],.5)            # сверчок
            if p in(0,2,3):
                for i,k in enumerate((2,1,0)): m.add(pluck(c[k]+24,.35),t+(i*.75+(b%2)*1.5)*B,.2,(.5,-.5,0)[i],1.0)
            if p in(2,4):
                for i in range(4): m.add(bass(r+24,.4*B,1.3),t+i*B+B/2,.16)
    for h in(0,1):
        tune(m,OWL,flute,1,h,.26,-.2,.9); tune(m,REPLY,flute,2,h,.22,.2,.9,-12); tune(m,OWL,ding,3,h,.26,.3,1.0); tune(m,SONG,flute,4,h,.26,0,.9); tune(m,OWL,ding,4,h,.16,.4,1.0,12)
    return m.out(.95)
def sting(kind):
    n=int({'win':3.2,'lose':3.0,'rise':2.5}[kind]*SR); m=Mix(n,False)
    if kind=='win':
        for i,(t,k) in enumerate(((0,65),(.16,68),(.32,72),(.48,77),(.72,80),(.96,84))): m.add(bell(k,.35),t,.6,(i%3-1)*.4,.7)
        m.add(kick(),0,.9); m.add(kick(),.96,1); m.add(pad((53,57,60,65),1.6),.9,1.3,0,.6); m.add(bass(29,1.4,1.8),.96,.6); m.add(clap(),.96,.6,0,.6)
    if kind=='lose':
        for t,k in((0,65),(.34,64),(.68,63),(1.02,61)): m.add(pluck(k,.35),t,1.3,0,.6); m.add(bass(k-36,.32,1.5),t,.5)
        m.add(bass(25,1.5,2),1.36,.7); m.add(pad((49,53,56),1),1.36,1.1,0,.5)
    if kind=='rise':
        t=np.arange(n)/SR; f=110*2**(t/2.5*3); s=np.sin(2*np.pi*np.cumsum(f)/SR)+.5*np.sin(2*np.pi*np.cumsum(f*1.5)/SR); no=R.normal(size=n); no=np.sum([bp(no,200*2**i,400*2**i)*np.exp(-((t/2.5*5-i)/.9)**2) for i in range(6)],0); m.add((s*.22+no*.6)*(t/2.5)**1.6,0,1,0,.4)
        x=.0
        while x<2.4: m.add(snare(),x,.15+.4*(x/2.5)**2,0,.1); x+=B/2 if x<1.2 else B/4 if x<1.9 else B/8
    return m.out(1.0)
if __name__=='__main__':
    os.makedirs(H+'/sound',exist_ok=True); parts=[('calm',calm()),('fight',fight(False)),('night',night()),('final',fight(True)),('win',sting('win')),('lose',sting('lose')),('rise',sting('rise'))]; out=[]; at=0
    lead=int(.05*SR); gap=int(.25*SR)
    for name,x in parts:
        rms=np.sqrt((x**2).mean()); goal={'calm':.10,'fight':.17,'night':.095,'final':.21}.get(name,.16); x=x*goal/rms; x=np.tanh(x*1.05)/1.05
        if len(x[0])==N: y=np.concatenate([x,x[:,:gap]],1)      # продолжение за швом: проигрыватель берёт запас
        else: y=np.concatenate([x,np.zeros((2,gap))],1)
        print(name,'{%.4f, %.4f}'%(at/SR,(at+len(x[0]))/SR),'rms %.3f max %.2f'%(np.sqrt((x**2).mean()),abs(x).max())); out.append(y); at+=y.shape[1]
    y=np.concatenate(out,1).T.astype(np.float32); p=H+'/sound/music.ogg'
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','3',p],input=y.tobytes(),check=True); print(p,os.path.getsize(p)//1024,'КБ',at/SR,'с')
