import numpy as np,random,math,json
from PIL import Image,ImageDraw,ImageFont,ImageFilter
random.seed(12);np.random.seed(5);R=random.uniform;C=random.choice
K='../kit/';hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],float)
def noise(n,b=1.6,s=0,sx=1,sy=1):
    r=np.random.RandomState(s);f=np.fft.fft2(r.randn(n,n));k=np.fft.fftfreq(n)*n;kx,ky=np.meshgrid(k*sx,k*sy);d=np.hypot(kx,ky);d[0,0]=1;o=np.real(np.fft.ifft2(f/d**b*(d<n/2.2)));o-=o.mean();return o/o.std()
def grime(c,n,s,amt=.5,streak=True):
    a=np.clip((noise(n,1.7,s)-.1)*.5,0,1)*amt;o=c*(1-a[...,None]*(1-np.array([.45,.38,.3])))
    if streak:b=np.clip((noise(n,1.4,s+1,1,9)-.4)*.45,0,1)*amt;o=o*(1-b[...,None]*(1-np.array([.42,.36,.3])))
    return o*(1+.045*noise(n,.7,s+2))[...,None]
def sv(n,a):Image.fromarray(np.clip(a,0,255).astype('uint8')).save(f'tex/{n}.png')
N=512;flat=lambda h,n=N:np.ones((n,n,3))*hx(h)
for i,(n,h) in enumerate(dict(cream='CDB890',pink='C08C78',mint='8FA08A',blue='6F8792',ochre='B98B4A',white='CFC8B8',tan='A78E6E').items()):sv(n,grime(flat(h),N,10*i,.6))
def bricks(h,nx,ny,m,mort,s,off=.5,var=.35):
    a=flat(h);r=np.random.RandomState(s);y,x=np.mgrid[0:N,0:N];ry=y*ny//N;xx=(x*nx/N+(ry%2)*off)%nx;cx=xx.astype(int);t=1-r.rand(ny,nx)[ry,cx]*var;a=a*t[...,None];fy=(y*ny/N)%1;fx=xx%1;mk=(fx<m[0])|(fy<m[1]);a[mk]=hx(h)*mort;return a
sv('brick',grime(bricks('8A4A36',8,24,(.045,.13),1.35,1),N,101));sv('brick2',grime(bricks('7A6250',8,24,(.045,.13),1.3,2),N,111));sv('cinder',grime(bricks('9B948A',4,8,(.025,.045),.6,3,.5,.18),N,121))
for n,h,s in(('siding','B9B29C',131),('siding2','7F8F86',141)):
    a=flat(h);y=(np.arange(N)*15/N)%1;a*=(np.where(y>.9,.5,1)*(1.04-.1*y))[:,None,None];sv(n,grime(a,N,s))
sv('shingle',grime(bricks('5B4A40',6,12,(.03,.12),.45,5),N,151,.4,False))
a=flat('8C8F8E');y=(np.arange(N)*10/N)%1;a*=(.72+.4*np.sin(y*math.pi))[:,None,None];sv('shutter',grime(a,N,161,.5))
for n,h,s,am in(('tar','5D5851',171,.7),('conc','A39B8D',181,.6)):sv(n,grime(flat(h),N,s,am,False))
G=1024
def ground(n,h,s,am,sp,pat=0):
    a=grime(flat(h,G),G,s,am,False);a*=(1+sp*noise(G,.1,s+7))[...,None]
    if pat:
        q=np.clip(np.abs(noise(G,1.35,s+9)),0,1);a*=np.where(q<.018,.55,1)[...,None]
    sv(n,a)
ground('asph','55534F',191,.6,.07,1);ground('lot','8F8270',201,.7,.05,1);ground('grass','868548',211,.55,.12)
def bg(n,h,s):
    a=grime(flat(h),N,s);im=Image.fromarray(np.clip(a,0,255).astype('uint8'));d=ImageDraw.Draw(im);r=random.Random(s)
    for i in range(4):
        for j in range(4):
            x,y=i*128,j*128;q=r.choice([(28,30,34),(40,42,46),(24,25,28),(70,62,48)]);d.rectangle((x+30,y+28,x+98,y+88),fill=(205,198,184));d.rectangle((x+35,y+33,x+93,y+83),fill=q);d.rectangle((x+62,y+33,x+65,y+83),fill=(205,198,184));d.rectangle((x+26,y+88,x+102,y+94),fill=(150,143,130))
    im.save(f'tex/bg_{n}.png')
for i,(n,h) in enumerate(dict(cream='CDB890',pink='C08C78',mint='8FA08A',blue='6F8792',ochre='B98B4A',white='CFC8B8',tan='A78E6E',brick='8A4A36').items()):bg(n,h,300+i*5)
# jendela dan pintu
W=Image.new('RGB',(1024,1024),(60,60,60));d=ImageDraw.Draw(W)
def glass(x,y,w,h,s):
    g=np.zeros((h,w,3));yy,xx=np.mgrid[0:h,0:w];g+=np.array([26,31,36]);g+=(np.clip(1-yy/h,0,1)*26)[...,None]*np.array([1,.95,.9]);g+=(((xx+yy*.7+s*37)%(w*.9))<w*.16)[...,None]*10;W.paste(Image.fromarray(np.clip(g,0,255).astype('uint8')),(x,y))
for i in range(4):
    x=i*256;d.rectangle((x,0,x+255,255),fill=(206,198,182));glass(x+16,16,224,212,i)
    if i%2:
        for q in range(16,240,9):
            if q<92 or q>166:d.rectangle((x+q,16,x+q+5,227),fill=(172,150,120) if (q//9)%2 else (150,128,100))
    d.rectangle((x+124,16,x+131,228),fill=(206,198,182));d.rectangle((x,232,x+255,255),fill=(170,162,146));d.line((x,231,x+255,231),fill=(90,84,74),width=2)
    if i>=2:
        for q in range(12,250,19):d.rectangle((x+q,8,x+q+4,240),fill=(30,28,26))
        for q in(12,120,226):d.rectangle((x+4,q,x+251,q+5),fill=(30,28,26))
for i in range(4):
    x,y=(i%2)*512,256+(i//2)*256;d.rectangle((x,y,x+511,y+255),fill=(38,35,32));glass(x+10,y+10,492,236,i)
    if i>=2:d.rectangle((x+14,y+150,x+498,y+244),fill=(74,60,42));[d.rectangle((x+20+q*30,y+160+C([0,14]),x+42+q*30,y+196),fill=C([(150,50,40),(190,150,60),(60,90,120),(180,170,150)])) for q in range(16)];d.rectangle((x+30,y+18,x+480,y+24),fill=(255,214,150))
    for q in(170,340):d.rectangle((x+q,y,x+q+7,y+255),fill=(38,35,32))
    if i%2:
        for q in range(8,506,17):d.rectangle((x+q,y+4,x+q+4,y+250),fill=(26,24,22))
        for q in(8,122,240):d.rectangle((x+3,y+q,x+508,y+q+5),fill=(26,24,22))
for i,c in enumerate(('2F5A44','5E4630','24507E','A6281E','3A3734','8C8F8E','B98B4A','6F8792')):
    x=i*128;q=tuple(int(v) for v in hx(c));k=lambda f:tuple(int(min(255,v*f)) for v in q);d.rectangle((x,768,x+127,1023),fill=(206,198,182));d.rectangle((x+9,778,x+118,1023),fill=q)
    for a in((20,792,60,868),(68,792,108,868),(20,886,60,1000),(68,886,108,1000)):d.rectangle((x+a[0],a[1],x+a[2],a[3]),fill=k(.78),outline=k(.55),width=3)
    d.ellipse((x+104,894,x+114,904),fill=(200,190,150))
w=np.array(W,float);w*=(1+.03*noise(G,.8,77))[...,None];sv('win',w)
# palet warna polos: 8x8 petak
flatc=json.load(open('flat.json'));names=list(flatc);P=np.zeros((512,512,3))
for i,n in enumerate(names):y,x=divmod(i,8);P[y*64:y*64+64,x*64:x*64+64]=np.array(flatc[n])
P*=(1-np.clip(noise(512,1.2,88)*.09,-.05,.25))[...,None];sv('pal',P)
def alpha(n,im):
    # warna tepi disebar supaya tidak ada garis putih
    a=np.array(im);m=a[...,3]>8;rgb=Image.fromarray(np.where(m[...,None],a[...,:3],0).astype('uint8'));w_=Image.fromarray((m*255).astype('uint8'));out=a[...,:3].astype(float);fill=~m
    for r in(2,6,18,60):
        b=np.array(rgb.filter(ImageFilter.BoxBlur(r)),float);q=np.array(w_.filter(ImageFilter.BoxBlur(r)),float)/255;g=fill&(q>.02);out[g]=(b/np.maximum(q,.02)[...,None])[g];fill&=~g
    out[fill]=out[m].mean(0) if m.any() else 0;Image.fromarray(np.dstack([np.clip(out,0,255),a[...,3]]).astype('uint8')).save(f'tex/{n}.png')
im=Image.new('RGBA',(256,256),(0,0,0,0));d=ImageDraw.Draw(im)
for x in range(0,256,32):d.rectangle((x+13,0,x+18,255),fill=(38,35,32,255))
alpha('bars',im)
im=Image.new('RGBA',(1024,1024),(0,0,0,0));d=ImageDraw.Draw(im)
for q in range(-1024,2048,64):d.line((q,0,q+1024,1024),fill=(170,172,168,255),width=6);d.line((q,1024,q+1024,0),fill=(150,152,148,255),width=6)
alpha('fence',im.resize((512,512),Image.LANCZOS))
# daun: 0,0 pelepah palem 512x1024 ; dst
im=Image.new('RGBA',(1024,1024),(0,0,0,0));d=ImageDraw.Draw(im)
def frond(x0,c1,c2):
    for i in range(70):
        y=1000-i*13.5;L=(math.sin(min(1,i/62+.12)*math.pi)**.6)*115+8
        for s in(-1,1):
            col=tuple(int(c1[k]+(c2[k]-c1[k])*random.random()) for k in range(3));x1=x0+s*L;y1=y-L*.62-R(0,14);d.polygon([(x0,y+7),(x0,y-7),(x1,y1)],fill=col+(255,))
    d.line((x0,1015,x0,60),fill=(118,112,62,255),width=9)
frond(128,(78,98,40),(126,142,66));frond(384,(118,88,50),(168,132,80))
for _ in range(620):
    a=R(0,6.28);r=235*math.sqrt(random.random());x=768+r*math.cos(a);y=256+r*math.sin(a)*.95;t=R(0,6.28);l=R(20,36);w_=l*.42;f=.62+.5*(1-(y/512));c=tuple(int(v*f*R(.8,1.15)) for v in(98,122,56));dx,dy=math.cos(t),math.sin(t);d.polygon([(x-dx*l,y-dy*l),(x-dy*w_,y+dx*w_),(x+dx*l,y+dy*l),(x+dy*w_,y-dx*w_)],fill=c+(255,))
for _ in range(210):x=R(540,1000);y0=1023;h=R(120,440)*(1-abs(x-768)/330);dx=R(-60,60);c=C([(134,133,72),(160,140,88),(120,126,62),(170,150,100)]);d.polygon([(x-5,y0),(x+5,y0),(x+dx,y0-h)],fill=c+(255,))
alpha('fol',im)
# grafiti
col=dict(gb='2456A8',gy='E3B324',gw='EDE8DC',gk='16130F',gr='B3202A',gt='2BA39B',gp='7A3C96',go='D9702A');co=lambda k,a=255:tuple(int(v) for v in hx(col[k]))+(a,)
src=open('../kit/city.py').read();ns={};i=src.index('TAGS=[');exec(src[i:src.index('HAND=')],ns);TAGS,PHR,PAL=ns['TAGS'],ns['PHR'],ns['PAL']
_f={}
def font(n,s):return _f.setdefault((n,int(s)),ImageFont.truetype(K+n+'.ttf',int(s)))
def fit(t,n,w,h,st=0):
    s=400
    while s>12:
        b=font(n,s).getbbox(t,stroke_width=int(s*st))
        if b[2]-b[0]<=w and b[3]-b[1]<=h:return s
        s*=.94
    return 12
def put(im,t,n,s,cx,cy,c,st=0,rot=0):
    f=font(n,s);sw=int(s*st);b=f.getbbox(t,stroke_width=sw);w,h=b[2]-b[0],b[3]-b[1];l=Image.new('RGBA',(int(w+20),int(h+20)),co(c,0));ImageDraw.Draw(l).text((10-b[0],10-b[1]),t,font=f,fill=co(c),stroke_width=sw,stroke_fill=co(c));l=l.rotate(rot,expand=True,resample=Image.BICUBIC);im.alpha_composite(l,(max(0,int(cx-l.width/2)),max(0,int(cy-l.height/2))))
def drip(d,x0,x1,y,c,n,H):
    for _ in range(n):x=R(x0,x1);l=R(.06,.26)*H;w=R(1.5,4);d.rounded_rectangle((x-w,y-6,x+w,min(H-4,y+l)),w,fill=co(c))
def sym(d,x,y,s,c):
    t=C('mbpzxe')
    if t=='m':d.polygon([(x-s*.55,y-s*.35),(x-s*.27,y),(x,y-s*.45),(x+s*.27,y),(x+s*.55,y-s*.35),(x+s*.48,y+s*.32),(x-s*.48,y+s*.32)],fill=co(c))
    elif t=='b':d.polygon([(x+(s*.5 if q%2==0 else s*.2)*math.sin(q*math.pi/5),y-(s*.5 if q%2==0 else s*.2)*math.cos(q*math.pi/5)) for q in range(10)],fill=co(c))
    elif t=='p':d.line((x-s*.6,y,x+s*.4,y),fill=co(c),width=max(3,int(s*.13)));d.polygon([(x+s*.3,y-s*.28),(x+s*.75,y),(x+s*.3,y+s*.28)],fill=co(c))
    elif t=='z':d.polygon([(x+s*.12,y-s*.55),(x-s*.3,y+s*.08),(x-s*.02,y+s*.05),(x-s*.14,y+s*.58),(x+s*.32,y-s*.12),(x+s*.05,y-s*.08)],fill=co(c))
    elif t=='x':[d.line((x-s*.4,y-q*s*.4,x+s*.4,y+q*s*.4),fill=co(c),width=max(3,int(s*.13))) for q in(1,-1)]
    else:d.ellipse((x-s*.5,y-s*.3,x+s*.5,y+s*.3),fill=co(c));d.ellipse((x-s*.4,y-s*.22,x+s*.4,y+s*.22),fill=co('gw'));d.ellipse((x-s*.17,y-s*.17,x+s*.17,y+s*.17),fill=co('gk' if c!='gk' else 'gr'))
bag=[]
def word(mx=99):
    global bag
    for _ in range(80):
        if not bag:bag=TAGS[:];random.shuffle(bag)
        w=bag.pop()
        if len(w)<=mx:return w
def piece(W,H):
    im=Image.new('RGBA',(W,H),(0,0,0,0));a,b,c=C(PAL);bg=C([k for k in('gt','gp','go','gb','gy') if k not in(a,b)]);g=Image.new('L',(W,H));gd=ImageDraw.Draw(g)
    for i in range(15):x=W*(.1+.8*i/14);r=H*R(.2,.33);y=H*.46+R(-.09,.09)*H;gd.ellipse((x-r,y-r,x+r,y+r),fill=255)
    g=g.filter(ImageFilter.GaussianBlur(5));l=Image.new('RGBA',(W,H),co(bg));l.putalpha(g);im.alpha_composite(l);d=ImageDraw.Draw(im)
    for _ in range(9):r=H*R(.04,.12);x,y=R(.1,.9)*W,R(.25,.65)*H;d.ellipse((x-r,y-r,x+r,y+r),fill=co(C([a,'gw',bg,b]),200))
    drip(d,W*.1,W*.9,H*.7,bg,9,H);t=word(8);n=C(['bangers','bubble','knewave','wet']);s=fit(t,n,W*.8,H*.46,.09);q=R(0,5)
    put(im,t,n,s,W/2+W*.014,H*.47+H*.035,c,.09,q);put(im,t,n,s,W/2,H*.46,b,.08,q);put(im,t,n,s,W/2,H*.46,a,.005,q)
    l=Image.new('RGBA',(W,H),(0,0,0,0));put(l,t,n,s,W/2,H*.46,a,0,q);k=np.array(l);yy=np.linspace(1.18,.78,H)[:,None,None];k[...,:3]=np.clip(k[...,:3]*yy,0,255);im.alpha_composite(Image.fromarray(k));d=ImageDraw.Draw(im)
    for _ in range(3):sym(d,R(.08,.92)*W,C([.13,.8])*H,H*R(.1,.17),C(['gw','gk','gy']))
    put(im,word(),'marker',H*.085,W*.86,H*.86,'gk');return im
def throw(W,H):
    im=Image.new('RGBA',(W,H),(0,0,0,0));a,b,_=C(PAL);t=word(6);n=C(['bubble','bangers','knewave','bubble']);s=fit(t,n,W*.82,H*.62,.1);q=R(-4,7);put(im,t,n,s,W/2,H*.45,b,.1,q);put(im,t,n,s,W/2,H*.45,a,.01,q)
    if random.random()<.6:drip(ImageDraw.Draw(im),W*.22,W*.78,H*.66,b,6,H)
    return im
def tag(W,H,i):
    im=Image.new('RGBA',(W,H),(0,0,0,0));d=ImageDraw.Draw(im);k=C(['gk','gk','gr','gb','gw','gt','gp']);m=i%8
    if m<4:n=C(['sedgwick','marker','knewave']);t=word();put(im,t,n,fit(t,n,W*.8,H*.5),W/2,H*.38,k,.005,R(-6,10));random.random()<.55 and (lambda t2:put(im,t2,'marker',fit(t2,'marker',W*.7,H*.2),W/2,H*.8,C(['gk','gr','gw','gb']),0,R(-4,5)))(C(TAGS+PHR))
    elif m<6:
        n=C(['spray','wet']);t=word();l=Image.new('RGBA',(W,H),co(k,0));put(l,t,n,fit(t,n,W*.88,H*.7),W/2,H/2,k,0,R(-4,6));im.alpha_composite(l.filter(ImageFilter.GaussianBlur(4)));im.alpha_composite(l)
    elif m==6:[sym(d,W*x,H*.5,H*R(.6,.85),k) for x in(.27,.73)]
    else:
        for _ in range(3):x,y=R(.05,.45)*W,R(.05,.4)*H;v=C([(206,198,182),(155,148,138),(167,142,110),(143,160,138)]);d.rectangle((x,y,x+W*R(.3,.5),y+H*R(.3,.5)),fill=v+(255,))
        t=word();put(im,t,'marker',fit(t,'marker',W*.6,H*.4),W/2,H*.5,k,0,R(-5,8))
    return im
def sheet(n,W,H,fn,cnt):
    S=Image.new('RGBA',(1024,1024),(0,0,0,0));nx=1024//W
    for i in range(cnt):S.paste(fn(W*2,H*2,i).resize((W,H),Image.LANCZOS),((i%nx)*W,(i//nx)*H))
    alpha(n,S);Image.alpha_composite(Image.new('RGBA',S.size,(150,130,110,255)),S).convert('RGB').resize((512,512)).save(f'pv_{n}.jpg')
for i in range(3):sheet(f'gfP{i}',512,256,lambda w,h,_:piece(w,h),8);sheet(f'gfT{i}',512,256,lambda w,h,_:throw(w,h),8)
for i in range(2):sheet(f'gfH{i}',256,128,tag,32)
def rol(W,H,i):
    im=Image.new('RGBA',(W,H),(0,0,0,0));d=ImageDraw.Draw(im)
    if i<4:t=word();put(im,t,'anton',fit(t,'anton',W*.94,H*.9),W/2,H/2,['gw','gk','gr','gb'][i],.01);return im
    k=['gw','gy','go','gw'][i-4];t=['VERSUS','FIGHT','WANTED','5 VS 5'][i-4]
    for q in range(5):
        x=W*(.02+q*.196);y=H*(.06+R(0,.05));w=W*.175;h=H*.84;d.rectangle((x,y,x+w,y+h),fill=co(k if q!=2 else 'gt'));d.rectangle((x+w*.12,y+h*.34,x+w*.88,y+h*.92),fill=co('gk'));put(im,t,'anton',fit(t,'anton',w*.86,h*.24),x+w/2,y+h*.17,'gr');d.ellipse((x+w*.27,y+h*.42,x+w*.73,y+h*.7),fill=co('gr'));d.rectangle((x+w*.24,y+h*.72,x+w*.76,y+h*.88),fill=co('gr'))
    return im
sheet('gfX',512,256,rol,8)
def mural(W,H,i):
    im=Image.new('RGBA',(W,H),co('gy'));d=ImageDraw.Draw(im)
    for j,k in enumerate(('gp','gr','go','gy') if i==0 else ('gb','gt','gy','go')):d.rectangle((0,H*(3-j)/4 if 0 else H*j/4,W,H*(j+1)/4),fill=co(k))
    d.ellipse((W/2-H*.33,H*.12,W/2+H*.33,H*.78),fill=co('gw'));d.rectangle((0,H*.84,W,H),fill=co('gk'))
    for x in range(14):a=W*(x/14);b=H*R(.1,.3);d.rectangle((a,H*.84-b,a+W*.055,H),fill=co('gk'))
    for x in(.12,.86):
        x*=W;d.line((x,H,x+W*.012,H*.28),fill=co('gk'),width=16)
        for q in range(9):a=q*.698;pts=[(x+W*.012,H*.28),(x+W*.012+90*math.cos(a),H*.28+70*math.sin(a)-30),(x+W*.012+165*math.cos(a),H*.28+100*math.sin(a)+30)];d.line(pts,fill=co('gk'),width=15,joint='curve')
    t=['EASTSIDE','VERSUS'][i];s=fit(t,'bangers',W*.66,H*.36,.05);put(im,t,'bangers',s,W/2+8,H*.62+8,'gk',.05);put(im,t,'bangers',s,W/2,H*.62,'gw',.0);return im
sheet('gfM',1024,512,mural,2)
SH=[('LIQUOR & MARKET','gy'),('PAWN - CASH','gr'),('LUCKY LAUNDROMAT','gb'),('EASTSIDE AUTO & TIRE','gk'),("TITO'S TACOS",'gw'),('BARBER SHOP','gw'),('99 CENT STORE','gr'),('SMOKE SHOP','gw'),('NAILS & HAIR','gw'),('GUNS & AMMO','gy'),('CHECK CASHING','gw'),('DONUTS','gw'),('BAIL BONDS','gw'),('BOXING GYM','gw'),('MOTEL 5','gy'),('PHARMACY','gw'),('TATTOO','gr'),('RECORDS & TAPES','gy'),('FURNITURE','gb'),('POOL HALL','gy'),('CARNICERIA','gw'),('HARDWARE','gw'),('OPEN','n'),('ATM','n'),('24 HRS','w'),('CASH ONLY','gw'),('COLD BEER','n'),('SALE','n'),('VERSUS 5','gk'),('LIVE FAST','gk'),('HOP OUT','gk'),('1','gw'),('2','gw'),('3','gw')]
col.update(n='FF6A4A',w='FFC27A');S=Image.new('RGBA',(1024,1024),(0,0,0,0));m={};x=y=6
for t,k in SH:
    f=font('anton',54);b=f.getbbox(t);w,h=b[2]-b[0],b[3]-b[1]
    if x+w>1016:x=6;y+=72
    ImageDraw.Draw(S).text((x-b[0],y-b[1]),t,font=f,fill=co(k));m[t]=[x-2,y-2,x+w+2,y+h+2,w/54,h/54];x+=w+14
print('sign y',y);alpha('sign',S);json.dump(m,open('sign.json','w'));json.dump({n:i for i,n in enumerate(names)},open('pal.json','w'))
