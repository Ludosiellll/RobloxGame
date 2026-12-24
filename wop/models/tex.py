from PIL import Image,ImageDraw,ImageFont,ImageFilter
import random
F=lambda n,s:ImageFont.truetype(f'fonts/{n}.ttf',s)
def term(name,w,h,col,title,seed,face=None):
    im=Image.new('RGB',(w,h),'#06090b'); d=ImageDraw.Draw(im); r=random.Random(seed); s=w/1280
    d.rectangle((0,0,w,int(54*s)),fill='#10161a'); d.text((22*s,10*s),title,font=F('monob',int(27*s)),fill=col)
    y=80*s
    L=['> поколение 3: обучение','эпоха 41 / 64','ошибка 0.382  было 0.417','галлюцинации 23 %','> проба: "рыцарь из лавы"','тело: есть. меч: есть.','голова: тостер. повторить','> эпоха 42','видеокарта 1: 71 градус']
    for i,t in enumerate(L):
        d.text((26*s,y),t,font=F('mono',int(29*s)),fill=col if t[0]=='>' else '#9fb0b8'); y+=46*s
    x0,y0,x1,y1=760*s,110*s,1240*s,430*s; d.rectangle((x0,y0,x1,y1),outline='#2a363c',width=int(3*s)); p=[]
    for i in range(60): t=i/59; p.append((x0+12+(x1-x0-24)*t,y0+20+(y1-y0-50)*(1-2.7**(-3*t))+r.uniform(-9,9)*s*(1-t*.6)))
    d.line(p,fill=col,width=int(5*s)); d.text((x0,y1+12*s),'ошибка по эпохам',font=F('mono',int(22*s)),fill='#6b7b83')
    d.rectangle((26*s,h-92*s,w-26*s,h-52*s),outline='#2a363c',width=int(3*s)); d.rectangle((30*s,h-88*s,30*s+(w-60*s)*.64,h-56*s),fill=col); im.save(f'tex/{name}')
term('scr_g.png',1280,760,'#3fe0a0','chatGPD 3.0',1); term('scr_o.png',1280,760,'#ff9a4a','Clawde 3.0',2); term('scr_b.png',1280,760,'#59a6ff','DeepSik 3.0',3)
def note(name,col,lines,f=46):
    im=Image.new('RGB',(400,400),col); d=ImageDraw.Draw(im)
    for i,t in enumerate(lines): d.text((30,40+i*(f+18)),t,font=F('mont7',f),fill='#2b2a28')
    im.save(f'tex/{name}')
note('n1.png','#f6d95b',['не писать','«дракон»!','будет утка']); note('n2.png','#f3a6b2',['счёт за','свет: 3 400']); note('n3.png','#a9dcc0',['бой в 21:00','x_vika_x'])
im=Image.new('RGB',(1100,740),'#eef0ee'); d=ImageDraw.Draw(im); 
def bx(x,y,w,h,t,c='#1d3f8f'): d.rectangle((x,y,x+w,y+h),outline=c,width=6); d.text((x+16,y+h/2-20),t,font=F('mont7',32),fill=c)
bx(60,70,230,90,'ПРОМПТ'); bx(420,70,260,90,'ТОКЕНЫ'); bx(800,70,230,90,'БОЕЦ','#b3261e'); d.line((290,115,420,115),fill='#1d3f8f',width=6); d.line((680,115,800,115),fill='#1d3f8f',width=6)
for i in range(4):
    for j in range(3):
        for k in range(4):
            if i<3: d.line((120+i*150,270+j*95,120+(i+1)*150,270+k*70+20),fill='#7a8bb8',width=2)
        d.ellipse((100+i*150,250+j*95,140+i*150,290+j*95),outline='#1d3f8f',width=5,fill='#eef0ee')
d.text((700,250),'глюки: 23 %',font=F('mont7',42),fill='#b3261e'); d.text((700,320),'надо: 5 %',font=F('mont7',42),fill='#1d3f8f'); d.text((700,430),'2 карты = +1 слово',font=F('mont7',34),fill='#333'); d.text((60,620),'ДО ДАТАЦЕНТРА: 41 ВИДЕОКАРТА',font=F('mont',42),fill='#b3261e'); im.save('tex/board.png')
im=Image.new('RGB',(700,980),'#181b22'); d=ImageDraw.Draw(im); d.rectangle((0,620,700,980),fill='#d8432f'); d.text((40,650),'ТУРНИР',font=F('mont',120),fill='#fff'); d.text((40,790),'СУББОТА, 20:00',font=F('mont7',50),fill='#fff'); d.text((40,860),'пиши или проиграешь',font=F('mont7',40),fill='#ffd9d0')
for i in range(9): d.polygon([(350,310),(350+600*__import__('math').cos(i*.698),310+600*__import__('math').sin(i*.698)),(350+600*__import__('math').cos(i*.698+.35),310+600*__import__('math').sin(i*.698+.35))],fill='#222733')
d.rectangle((0,620,700,980),fill='#d8432f'); d.text((40,650),'ТУРНИР',font=F('mont',120),fill='#fff'); d.text((40,790),'СУББОТА, 20:00',font=F('mont7',50),fill='#fff'); d.text((40,860),'пиши или проиграешь',font=F('mont7',36),fill='#ffd9d0'); d.polygon([(330,60),(370,60),(385,440),(350,500),(315,440)],fill='#f2f2ee'); d.rectangle((240,430,460,460),fill='#d8432f'); d.rectangle((335,460,365,560),fill='#8a6a42'); im.save('tex/poster.png')
# наклейка на коробку, шкала, клавиши
im=Image.new('RGB',(500,300),'#e9e4d8'); d=ImageDraw.Draw(im); d.text((24,20),'ВИДЕОКАРТА',font=F('mont',46),fill='#222'); d.text((24,80),'не кантовать, нагреется сама',font=F('mont7',24),fill='#444'); r=random.Random(3); x=24
while x<470: w=r.choice([3,5,9]); d.rectangle((x,140,x+w,250),fill='#222'); x+=w+r.choice([4,7])
im.save('tex/label.png')
