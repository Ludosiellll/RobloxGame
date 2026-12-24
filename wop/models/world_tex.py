"""Рисунки для предметов мира (Pillow): решётки, лица серверов, наклейки. Запуск: python3 world_tex.py"""
from PIL import Image,ImageDraw,ImageFont,ImageFilter
import random,math,os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
F=lambda n,s:ImageFont.truetype(f'fonts/{n}.ttf',s)
def new(w,h,c): im=Image.new('RGB',(w*2,h*2),c); return im,ImageDraw.Draw(im)
def save(im,n): im.resize((im.width//2,im.height//2),Image.LANCZOS).save(f'tex/w_{n}.png')
def rr(d,b,r,f,o=None,w=1): d.rounded_rectangle([x*2 for x in b],r*2,f,o,w*2)
def fan(n='fan',bg='#1a1c20',bl='#33373e',hub='#24272c'):
    im,d=new(256,256,bg); d.ellipse((12,12,500,500),fill='#0a0b0d')
    for i in range(9):
        a=i*2*math.pi/9; p=[(256+80*math.cos(a),256+80*math.sin(a))]
        for t in range(9): k=t/8; r=80+155*k; p.append((256+r*math.cos(a+k*.55),256+r*math.sin(a+k*.55)))
        for t in range(9): k=1-t/8; r=80+155*k; p.append((256+r*math.cos(a+.42+k*.42),256+r*math.sin(a+.42+k*.42)))
        d.polygon(p,fill=bl)
    d.ellipse((176,176,336,336),fill=hub); d.ellipse((200,200,312,312),fill='#4a4f57')
    for x in(30,482):
        for y in(30,482): d.ellipse((x-12,y-12,x+12,y+12),fill='#6a6e74')
    save(im,n)
fan(); fan('fanw','#d9d6cc','#9aa0a4','#c2bfb5')
def u1():
    im,d=new(900,90,'#2a2d32'); d.rectangle((0,0,1800,8),fill='#454a51')
    for i in range(70):
        for j in range(5): d.rounded_rectangle((250+i*17,30+j*26,250+i*17+10,30+j*26+16),3,'#0a0b0d')
    rr(d,(8,14,40,76),6,'#8f9499'); rr(d,(860,14,892,76),6,'#8f9499'); rr(d,(52,20,110,70),4,'#15171a','#4d525a'); 
    for i in range(3): d.ellipse((1500+i*50,70,1524+i*50,94),fill='#0c0d0f')
    d.text((1470,110),'LLM-1U',font=F('monob',36),fill='#8b9299'); save(im,'u1')
def u2():
    im,d=new(900,180,'#23262a')
    for i in range(8):
        x=60+i*98
        for j in range(2):
            y=12+j*82; rr(d,(x,y,x+92,y+76),4,'#34383e','#0d0e10',2)
            for k in range(9): d.rectangle((x*2+14,y*2+16+k*13,x*2+110,y*2+22+k*13),fill='#121417')
            rr(d,(x+62,y+8,x+84,y+60),3,'#6d737a'); 
    rr(d,(8,10,48,170),6,'#8f9499'); rr(d,(852,10,892,170),6,'#8f9499'); save(im,'u2')
def u3():
    im,d=new(900,260,'#1d2024')
    rr(d,(56,14,844,246),6,'#2b2f34')
    for i in range(26):
        for j in range(10):
            x=130+i*62+(j%2)*31; y=60+j*42; d.regular_polygon((x,y,18),6,rotation=30,fill='#0a0b0c')
    rr(d,(8,10,48,250),6,'#8f9499'); rr(d,(852,10,892,250),6,'#8f9499'); save(im,'u3')
def blade():
    im,d=new(100,560,'#33373d'); d.rectangle((0,0,10,1120),fill='#565c64'); rr(d,(18,20,82,150),6,'#14161a','#777d85',2); rr(d,(30,60,70,110),4,'#8f959b')
    for i in range(16): rr(d,(20,190+i*18,80,200+i*18),3,'#0b0c0e')
    rr(d,(18,500,82,545),6,'#b0532c'); save(im,'blade')
def grille(n,c,h,w=256,step=26,r=8):
    im,d=new(w,w,c)
    for j in range(-1,w*2//step+2):
        for i in range(-1,w*2//step+2): x=i*step+(j%2)*step/2; y=j*step*.87; d.ellipse((x-r,y-r,x+r,y+r),fill=h)
    save(im,n)
grille('mesh','#2c3036','#0b0c0e'); grille('meshw','#cfccc1','#3a3b3a')
def louver(n,c,h):
    im,d=new(256,256,c)
    for i in range(13): y=20+i*37; d.rounded_rectangle((26,y,486,y+18),8,h); d.rectangle((30,y+18,482,y+22),fill='#ffffff')
    save(im,n)
louver('louver','#b9bdbd','#2a2d2e')
def gpu(n,c,a):
    im,d=new(600,220,c); rr(d,(6,6,594,214),14,c,'#101113',4)
    for i in range(3):
        x=20+i*192; cx,cy=(x+88)*2,220; d.ellipse((cx-180,cy-180,cx+180,cy+180),fill='#0b0c0e')
        for k in range(11):
            t=k*2*math.pi/11; d.polygon([(cx+50*math.cos(t),cy+50*math.sin(t)),(cx+168*math.cos(t+.35),cy+168*math.sin(t+.35)),(cx+168*math.cos(t+.72),cy+168*math.sin(t+.72)),(cx+50*math.cos(t+.5),cy+50*math.sin(t+.5))],fill='#3a3e45')
        d.ellipse((cx-56,cy-56,cx+56,cy+56),fill='#22252a'); d.ellipse((cx-22,cy-22,cx+22,cy+22),fill=a)
    for x in(388,772): d.polygon([(x,20),(x+44,20),(x+4,220),(x+44,420),(x,420),(x-36,220)],fill=a)
    save(im,n)
gpu('gpu','#2b2e33','#d9622b'); gpu('gpuw','#cfd2d4','#3a6fd0')
def haz():
    im,d=new(512,64,'#e0a51c')
    for i in range(-2,22): d.polygon([(i*56,128),(i*56+28,128),(i*56+92,0),(i*56+64,0)],fill='#1a1a1a')
    save(im,'haz')
def kb(n,c,k):
    im,d=new(420,150,c); r=random.Random(2)
    for j in range(5):
        x=10
        while x<405: w=min(r.choice([24,24,24,24,38]) if j<4 else r.choice([30,30,150]),410-x); rr(d,(x,8+j*28,x+w-4,8+j*28+23),4,k if r.random()>.08 else '#d9622b'); x+=w
    save(im,n)
kb('kb','#1b1d20','#3a3e44'); kb('kbw','#b9b19b','#e4dcc4')
def snacks():
    im,d=new(420,640,'#141619'); r=random.Random(5); col=['#d8432f','#e0a51c','#2f8f6a','#3a6fd0','#c94f8f','#e9e4d8','#7a4ab0','#e06a2a']
    for j in range(5):
        y=12+j*124; d.rectangle((0,(y+104)*2,840,(y+116)*2),fill='#9aa0a4')
        for i in range(6):
            c=r.choice(col); x=14+i*66; 
            if j in(1,3): rr(d,(x+8,y+14,x+46,y+104),8,c); rr(d,(x+14,y+40,x+40,y+76),4,'#f4efe2'); d.ellipse(((x+18)*2,(y+48)*2,(x+36)*2,(y+66)*2),fill=c)
            else: d.polygon([((x+2)*2,(y+20)*2),((x+54)*2,(y+20)*2),((x+50)*2,(y+104)*2),((x+6)*2,(y+104)*2)],fill=c); rr(d,(x+10,y+44,x+46,y+68),4,'#fff'); d.rectangle(((x+16)*2,(y+76)*2,(x+40)*2,(y+82)*2),fill='#222')
    save(im,'snacks')
def paper(n,w,h,bg,lines,fg='#2b2a28',f='mont7',s=40,x=26,y=26,gap=1.25):
    im,d=new(w,h,bg)
    for t in lines:
        k=s; c=fg
        if isinstance(t,tuple): t,k,c=t
        d.text((x*2,y*2),t,font=F(f,k*2),fill=c); y+=k*gap
    save(im,n)
paper('warn',300,300,'#f0ede2',[('404',96,'#c5301f'),('cause',30,'#222'),('not found',30,'#222')])
paper('volt',200,200,'#e8b51e',[]); im=Image.open('tex/w_volt.png').resize((400,400)); d=ImageDraw.Draw(im); d.polygon([(200,40),(370,350),(30,350)],fill='#1a1a1a'); d.polygon([(200,84),(332,328),(68,328)],fill='#e8b51e'); d.polygon([(214,130),(160,236),(198,236),(180,312),(246,204),(206,204)],fill='#1a1a1a'); save(im,'volt')
def poster(n,bg,fg,big,small,fn):
    im,d=new(360,500,bg); fn(d); 
    for i,t in enumerate(big): d.text((36,640+i*110-(len(big)-1)*60),t,font=F('mont',104),fill=fg)
    d.text((40,920),small,font=F('mont7',36),fill=fg); save(im,n)
def star(d):
    for i in range(9): a=i*.698; d.polygon([(360,300),(360+760*math.cos(a),300+760*math.sin(a)),(360+760*math.cos(a+.35),300+760*math.sin(a+.35))],fill='#c23b22')
    d.ellipse((190,110,530,470),fill='#f3e3c0'); d.rectangle((250,200,330,290),fill='#23202a'); d.rectangle((390,200,470,290),fill='#23202a'); d.rectangle((270,350,450,380),fill='#23202a'); d.rectangle((0,560,720,1000),fill='#7d2015')
poster('fight','#d8432f','#fff2d8',['WORDS','HIT HARD'],'SAT 20:00  ROOFTOP',star)
def eye(d):
    d.ellipse((120,140,600,460),fill='#f0ece0'); d.ellipse((250,190,470,410),fill='#c5301f'); d.ellipse((315,255,405,345),fill='#120a0a')
    d.rectangle((0,560,720,1000),fill='#17191f')
poster('one','#22262f','#f0ece0',['ONE','IS ENOUGH'],'YOUR ONLY AI',eye)
def board():
    im,d=new(620,420,'#b98a55'); r=random.Random(3)
    for i in range(5000): x,y=r.randrange(1240),r.randrange(840); d.point((x,y),fill=r.choice(['#a67845','#caa06c','#8d6438']))
    its=[(30,26,150,130,'#f6d95b',['less','dragons','MORE DUCK']),(200,40,170,200,'#eef0ee',['WIN: 3','LOSE: 41','(so far)']),(400,24,180,150,'#f3a6b2',['light bill','3 400 !!!']),(40,190,140,150,'#a9dcc0',['ask her','about toast']),(220,262,150,130,'#f6d95b',['fire > ice','ice > ???']),(410,200,170,190,'#e9e4d8',['WANTED:','the one','big eye'])]
    for x,y,w,h,c,t in its:
        d.rectangle((x*2+8,y*2+10,(x+w)*2+8,(y+h)*2+10),fill='#7d5a34'); d.rectangle((x*2,y*2,(x+w)*2,(y+h)*2),fill=c)
        for i,q in enumerate(t): d.text((x*2+18,y*2+40+i*52),q,font=F('mont7',40),fill='#2b2a28')
        d.ellipse((x*2+w-12,y*2+4,x*2+w+12,y*2+28),fill='#c5301f')
    for a,b in(((180,90),(230,60)),((360,110),(420,80)),((130,250),(280,290))): d.line([(q[0]*2,q[1]*2) for q in(a,b)],fill='#c5301f',width=6)
    save(im,'board')
u1();u2();u3();blade();haz();snacks();board()
im=Image.open('tex/w_fight.png'); print(im.size)
def rug():
    n=48; m=32; c={'.':'#7d2a25','a':'#d9b36a','b':'#1f3d55','c':'#e9dcc0','d':'#b5472f'}; im=Image.new('RGB',(n,m),c['.']); p=im.load(); r=random.Random(1)
    H=lambda k:tuple(int(c[k][i:i+2],16) for i in(1,3,5))
    for y in range(m):
        for x in range(n):
            e=min(x,y,n-1-x,m-1-y); k='.'
            if e==0: k='b'
            elif e==1: k='a'
            elif e in(2,3,4): k='b' if (x+y)%4 else 'c'
            elif e==5: k='a'
            else:
                q=abs(x-n/2+.5)*.75+abs(y-m/2+.5); k='d' if q<14 else '.'; k='a' if 13<q<14.6 else k; k='b' if q<9 else k; k='c' if 7.6<q<9 else k
                if e==7 and (x*3+y)%5==0: k='a'
            p[x,y]=H(k)
    for (x,y) in [(21,14),(22,14),(25,14),(26,14),(21,15),(22,15),(25,15),(26,15),(21,18),(22,18),(23,18),(24,18),(25,18),(26,18)]: p[x,y]=H('c')
    im=im.resize((960,640),Image.NEAREST); d=ImageDraw.Draw(im)
    for y in range(0,640,5): d.line((0,y,960,y),fill=None); 
    q=im.load()
    for y in range(640):
        for x in range(960):
            k=.86+.14*((x//5+y//5)%2)+r.uniform(-.05,.05); q[x,y]=tuple(max(0,min(255,int(v*k))) for v in q[x,y])
    im.save('tex/w_rug.png')
rug()
