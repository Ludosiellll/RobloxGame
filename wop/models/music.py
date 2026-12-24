"""Музыка боя: пишем сами, чтобы на ролики игроков никто не предъявлял прав. Нужен только numpy и ffmpeg.
Один файл-атлас: три круга по 8 тактов в одном темпе и тональности (спокойно, бой, жарко), потом победа, поражение, разгон легендарного.
Круги свёрнуты: хвост последней ноты звучит в начале, шва не слышно. Запуск: python3 music.py → sound/music.ogg и список участков."""
import numpy as np, subprocess, os
H=os.path.dirname(os.path.abspath(__file__)); SR=44100; BPM=128; B=60/BPM; BAR=4*B; N=int(round(8*BAR*SR)); R=np.random.default_rng(7)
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
# фа минор: F  F  Db  Eb | F  F  Bbm  C
ROOT=[29,29,25,27,29,29,34,24]; CH=[(53,56,60),(53,56,60),(49,53,56),(51,55,58),(53,56,60),(53,56,60),(46,53,58),(48,52,55)]
LEAD=[(0,72),(1.5,72),(2.5,75),(3,72),(4,68),(5.5,68),(6.5,70),(7,67),(8,65),(9.5,65),(10.5,68),(11,72),(12,70),(13,68),(14,67),(15,63)]
def calm():
    m=Mix()
    for b in range(8):
        t=b*BAR; m.add(pad(CH[b],BAR),t,1,0,.5); m.add(bass(ROOT[b]+12,BAR*.9,1.05),t,.32)
        for i,k in enumerate((0,1,2,1,0,2,1,2)): m.add(pluck(CH[b][k]+12,.16),t+i*B/2,.34 if i%4 else .46,(-.5,.5)[i%2],.7)
        for i in(2,6): m.add(hat(.02),t+i*B/2,.35,.3)
    return m.out(.95)
def fight(hot):
    m=Mix(); K,S,C=kick(),snare(),clap()
    for b in range(8):
        t=b*BAR; ks=(0,1.75,2.5) if not hot else ((0,.75,1.5,2.5,3.25) if b%2 else (0,.75,1.5,2.5))
        for k in ks: m.add(K,t+k*B,.95); m.pump(t+k*B)
        for k in(1,3): m.add(S,t+k*B,.62,0,.25); m.add(C,t+k*B,.4,.1,.4)
        if b in(3,7):
            for i in range(4): m.add(S,t+(3+i/4)*B,.2+.1*i,(i-1.5)*.2,.2)
        for i in range(16 if hot else 8):
            s=i/4 if hot else i/2; m.add(hat(.09 if i%4==2 and hot else .025),t+s*B,.5 if i%2==0 else .3,.35 if i%2 else -.2)
        if hot and b%2: [m.add(hat(.015),t+(3.5+i/12)*B,.22+.04*i,.4) for i in range(6)]
        for k,d in((0,1.4),(1.5,.9),(2.5,1.4)) if not hot else((0,.7),(.75,.7),(1.5,.9),(2.5,.7),(3.25,.7)): m.add(bass(ROOT[b]+(12 if ROOT[b]<27 else 0)+(12 if hot and k==3.25 else 0),d*B,2.6 if hot else 1.7),t+k*B,.62 if hot else .55,duck=True)
        m.add(pad(CH[b],BAR),t,.75 if hot else .6,0,.4,duck=True)
        if not hot:
            for i,k in enumerate((0,2,1,2,0,1,2,1)): m.add(pluck(CH[b][k]+12,.1),t+i*B/2,.3,(-.6,.6)[i%2],.5,duck=True)
    for half in(0,1):
        for k,n in LEAD:
            if hot or k%4<1: m.add(bell(n,.2 if hot else .12),half*4*BAR+k*B,(.62 if hot else .28),.15 if k%2 else -.15,.45)
            if hot and half: m.add(bell(n+12,.1),4*BAR+(k+.5)*B if k+.5<16 else 4*BAR,.2,.6,.6)
    return m.out(1.15 if hot else 1.0)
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
    os.makedirs(H+'/sound',exist_ok=True); parts=[('calm',calm()),('fight',fight(False)),('hot',fight(True)),('win',sting('win')),('lose',sting('lose')),('rise',sting('rise'))]; out=[]; at=0
    lead=int(.05*SR); gap=int(.25*SR)
    for name,x in parts:
        rms=np.sqrt((x**2).mean()); goal={'calm':.10,'fight':.17,'hot':.21}.get(name,.16); x=x*goal/rms; x=np.tanh(x*1.05)/1.05
        if len(x[0])==N: y=np.concatenate([x,x[:,:gap]],1)      # продолжение за швом: проигрыватель берёт запас
        else: y=np.concatenate([x,np.zeros((2,gap))],1)
        print(name,'{%.4f, %.4f}'%(at/SR,(at+len(x[0]))/SR),'rms %.3f max %.2f'%(np.sqrt((x**2).mean()),abs(x).max())); out.append(y); at+=y.shape[1]
    y=np.concatenate(out,1).T.astype(np.float32); p=H+'/sound/music.ogg'
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',p],input=y.tobytes(),check=True); print(p,os.path.getsize(p)//1024,'КБ',at/SR,'с')
