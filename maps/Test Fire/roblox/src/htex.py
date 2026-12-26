# tekstur rumah: atlas jendela/pintu/garasi, genteng tanah liat, sirap abu, papan berwarna
import io
s=open('tex.py').read();i=s.index("sv('brick',");exec(s[:i].replace("for i,(n,h) in enumerate(dict(cream","for i,(n,h) in enumerate(dict() or dict(cream"))
for n,h,q in(('sdb','6E8C9C',631),('sdy','CDAE68',641),('sdw','DAD5C8',651)):
    a=flat(h);y=(np.arange(N)*15/N)%1;a*=(np.where(y>.9,.5,1)*(1.04-.1*y))[:,None,None];sv(n,grime(a,N,q,.42))
sv('shg',grime(bricks('6B6660',9,14,(.03,.1),.5,15,.5,.42),N,661,.35,False))
y,x=np.mgrid[0:N,0:N]/N;cx=(x*10)%1;ry=(y*8)%1;rr=np.random.RandomState(4).rand(8,10)[(y*8).astype(int),(x*10).astype(int)]
hump=np.sqrt(np.clip(1-((cx-.35)/.35)**2,0,1))*(cx<.7)+np.where(cx>=.7,-.45*np.sin((cx-.7)/.3*math.pi),0)
a=flat('B2623F')*(.72+.42*rr)[...,None]*(.55+.5*np.clip(hump,-.3,1))[...,None];a*=np.where(ry>.9,.55,1.04-.12*ry)[...,None];sv('tile',grime(a,N,671,.35,False))
G=1024;W=Image.new('RGB',(G,G),(120,110,95));d=ImageDraw.Draw(W);CR=(221,214,198);SH=(120,112,98);DK=(29,31,34)
def pane(x0,y0,x1,y1,s,cur=0):
    h,w=y1-y0,x1-x0;yy,xx=np.mgrid[0:h,0:w];g=np.zeros((h,w,3))+np.array([30,36,42]);g+=(np.clip(1-yy/h,0,1)*30)[...,None]*np.array([1.05,.95,.85]);g+=(((xx+yy*.6+s*41)%(w*1.1))<w*.18)[...,None]*12
    if cur==1:g=np.where((yy<h*.62)[...,None],np.array([196,186,164])*(np.where((yy%11)<2,.68,1))[...,None],g)       # tirai bilah
    if cur==2:m=(np.abs(xx/w-.5)>.22+.06*(yy/h));g=np.where(m[...,None],np.array([150,118,92])*(.8+.2*np.sin(xx*.7))[...,None],g) # gorden
    if cur==3:g=np.zeros((h,w,3))+np.array([150,152,150])*(.85+.2*np.random.RandomState(s).rand(h//12+1,w//12+1)[yy//12,xx//12])[...,None] # aluminium foil
    W.paste(Image.fromarray(np.clip(g,0,255).astype('uint8')),(x0,y0))
def fr(x0,y0,x1,y1,c=CR):d.rectangle((x0,y0,x1,y1),fill=c);d.rectangle((x0,y0,x1,y1),outline=tuple(int(v*.7) for v in c),width=3)
def bars(x0,y0,x1,y1,st=17,c=(26,24,23)):
    for x in range(x0+6,x1-4,st):d.rectangle((x,y0,x+4,y1),fill=c);d.line((x+4,y0,x+4,y1),fill=(70,66,60))
    for y in(y0+4,(y0+y1)//2,y1-10):d.rectangle((x0,y,x1,y+6),fill=c)
# baris 0: jendela geser atas-bawah 4x 256x256 (tinggi)
for i in range(4):
    x=i*256;fr(x,0,x+255,255);pane(x+22,20,x+233,122,i,[1,2,0,3][i]);pane(x+22,134,x+233,236,i+3,[0,2,0,0][i]);d.rectangle((x+18,121,x+237,134),fill=(196,188,170));d.line((x+18,135,x+237,135),fill=SH,width=2)
    if i==0:
        for q in(92,162):d.rectangle((x+q,20,x+q+6,122),fill=CR)
    if i>=2:bars(x+10,8,x+245,247)
# baris 1: jendela lebar 2x 512x256
for i in range(2):
    x=i*512;fr(x,256,x+511,511)
    for j,(a,b) in enumerate(((20,122),(136,375),(389,491))):pane(x+a,276,x+b,490,i*3+j,[2,0,2][j] if i==0 else [0,1,0][j])
    for a in(20,389):d.rectangle((x+a,378,x+a+102,388),fill=CR)
    if i:bars(x+8,264,x+503,503,21)
# baris 2: pintu garasi 2x 512x256
for i,c in enumerate(((214,209,197),(150,126,98))):
    x=i*512;d.rectangle((x,512,x+511,767),fill=c)
    for r_ in range(4):
        y=512+r_*64;d.rectangle((x,y,x+511,y+3),fill=tuple(int(v*.5) for v in c));d.line((x,y+4,x+511,y+4),fill=tuple(min(255,int(v*1.12)) for v in c),width=2)
        for q in range(4):
            a=x+14+q*125
            if r_==0 and i==0:d.rectangle((a,y+14,a+108,y+52),fill=(38,42,46));d.rectangle((a+52,y+14,a+56,y+52),fill=c);d.rectangle((a,y+14,a+108,y+52),outline=tuple(int(v*.6) for v in c),width=3)
            else:d.rectangle((a,y+13,a+108,y+53),outline=tuple(int(v*.72) for v in c),width=3);d.line((a+3,y+51,a+106,y+51),fill=tuple(min(255,int(v*1.15)) for v in c),width=2)
# baris 3: 4 pintu 128x256, ventilasi, kotak AC
def door(i,c,t):
    x=i*128;fr(x,768,x+127,1023);q=tuple(int(v) for v in c);k=lambda f:tuple(int(min(255,v*f)) for v in q);d.rectangle((x+10,780,x+117,1023),fill=q)
    if t=='kaca':
        for a in range(3):pane(x+22+a*30,794,x+46+a*30,850,a,0)
        d.rectangle((x+16,858,x+111,866),fill=k(.6));[d.rectangle((x+22+a*46,876,x+60+a*46,1008),fill=k(.82),outline=k(.5),width=3) for a in range(2)]
    if t=='papan':
        for a in range(6):d.rectangle((x+10+a*18,780,x+12+a*18,1023),fill=k(.55))
        for y in(820,960):d.rectangle((x+10,y,x+82,y+8),fill=(30,28,26))
        d.rectangle((x+48,806,x+80,846),fill=(34,36,38),outline=(30,28,26),width=4)
    if t=='teralis':
        d.rectangle((x+14,784,x+113,1020),fill=(34,34,34));d.rectangle((x+24,794,x+103,1010),fill=(52,50,48))
        for a in range(x+26,x+103,11):d.rectangle((a,794,a+3,1010),fill=c)
        for y in(794,870,900,1006):d.rectangle((x+20,y,x+107,y+5),fill=c)
        d.ellipse((x+48,868,x+80,904),outline=c,width=4)
    d.ellipse((x+102,898,x+112,908),fill=(205,190,140))
door(0,(98,62,40),'kaca');door(1,(52,92,84),'kaca');door(2,(92,60,38),'papan');door(3,(214,208,196),'teralis')
fr(512,768,639,895);[d.rectangle((526,y,625,y+5),fill=(70,64,56)) for y in range(784,884,13)]
d.rectangle((640,768,767,895),fill=(196,192,180));[d.rectangle((652,y,755,y+4),fill=(92,90,84)) for y in range(784,850,9)];d.rectangle((652,858,755,884),fill=(168,164,152))
d.rectangle((512,896,767,1023),fill=(196,188,170));d.rectangle((768,768,1023,1023),fill=(120,110,95))
w=np.array(W,float)*(1+.03*noise(G,.8,77))[...,None]*(1-.16*np.clip(noise(G,1.6,79)*.6,0,1))[...,None];sv('hs',w)
# normal + kekasaran
S3=open('nrm3.py').read();exec(S3[S3.index("N=512;Y,X"):S3.index("H={}")])
f=(Y*15)%1;sd=(blur(np.where(f>.9,0,.35+.5*f),.8),.16,.85);f=(Y*14)%1;ll=np.array(Image.open('tex/hs.png').convert('L').resize((N,N)),float)/255
H=dict(sdb=sd,sdy=sd,sdw=sd,shg=(blur(brick(9,14,(.03,.1),.5,15)*.4+f*.5,.8),.17,.96),tile=(blur(np.clip(hump*.5+.35,0,1)*.8+.2*((Y*8)%1),1),.24,.88),hs=(blur(ll,1.2),.13,None))
for i,(n,(h,t,r)) in enumerate(H.items()):
    g=np.hypot(np.roll(h,-1,1)-np.roll(h,1,1),np.roll(h,-1,0)-np.roll(h,1,0));nmap(h,t/np.sqrt((g**2).mean())).save(f'nr/{n}_n.png');ro=np.where(ll<.24,.5,.88) if r is None else np.full((N,N),r);ro=np.clip(ro+noise(N,1.2,700+i)*.03,.3,1);Image.fromarray(np.dstack([np.full((N,N),255),ro*255,np.zeros((N,N))]).astype('uint8')).resize((256,256)).save(f'nr/{n}_r.png')
o=Image.new('RGB',(1536,1024));o.paste(Image.open('tex/hs.png'),(0,0));o.paste(Image.open('tex/tile.png'),(1024,0));o.paste(Image.open('tex/shg.png').resize((256,256)),(1024,512));o.paste(Image.open('nr/tile_n.png').resize((256,256)),(1280,512));o.paste(Image.open('tex/sdy.png').resize((256,256)),(1024,768));o.paste(Image.open('tex/sdb.png').resize((256,256)),(1280,768));o.save('ht.jpg')
