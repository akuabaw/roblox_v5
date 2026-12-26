import numpy as np,random,math,json
from PIL import Image,ImageDraw,ImageFont,ImageFilter
random.seed(12);np.random.seed(5);R=random.uniform;C=random.choice
K='../kit/';hx=lambda h:np.array([int(h[i:i+2],16) for i in(0,2,4)],float)
def alpha(n,im):
    # warna tepi disebar supaya tidak ada garis putih
    a=np.array(im);m=a[...,3]>8;rgb=Image.fromarray(np.where(m[...,None],a[...,:3],0).astype('uint8'));w_=Image.fromarray((m*255).astype('uint8'));out=a[...,:3].astype(float);fill=~m
    for r in(2,6,18,60):
        b=np.array(rgb.filter(ImageFilter.BoxBlur(r)),float);q=np.array(w_.filter(ImageFilter.BoxBlur(r)),float)/255;g=fill&(q>.02);out[g]=(b/np.maximum(q,.02)[...,None])[g];fill&=~g
    out[fill]=out[m].mean(0) if m.any() else 0;Image.fromarray(np.dstack([np.clip(out,0,255),a[...,3]]).astype('uint8')).save(f'tex/{n}.png')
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
SH=[('LIQUOR & MARKET','gy'),('PAWN - CASH','gr'),('LUCKY LAUNDROMAT','gb'),('EASTSIDE AUTO & TIRE','gk'),("TITO'S TACOS",'gw'),('BARBER SHOP','gw'),('99 CENT STORE','gr'),('SMOKE SHOP','gw'),('NAILS & HAIR','gw'),('GUNS & AMMO','gy'),('CHECK CASHING','gw'),('DONUTS','gw'),('BAIL BONDS','gw'),('BOXING GYM','gw'),('MOTEL 5','gy'),('PHARMACY','gw'),('TATTOO','gr'),('RECORDS & TAPES','gy'),('FURNITURE','gb'),('POOL HALL','gy'),('CARNICERIA','gw'),('HARDWARE','gw'),('OPEN','n'),('ATM','n'),('24 HRS','w'),('CASH ONLY','gw'),('COLD BEER','n'),('SALE','n'),('VERSUS 5','gk'),('LIVE FAST','gk'),('HOP OUT','gk'),('1','gw'),('2','gw'),('3','gw')]
TX={'LIQUOR & MARKET':'CORNER MARKET','SMOKE SHOP':'VINYL SHOP','GUNS & AMMO':'SURPLUS STORE','BAIL BONDS':'TAX SERVICE','PAWN - CASH':'THRIFT SHOP','CHECK CASHING':'PHONE REPAIR','POOL HALL':'ARCADE','COLD BEER':'COLD DRINKS','CASH ONLY':'WELCOME','TATTOO':'BAKERY','LIVE FAST':'EAST RADIO'}
col.update(n='FF6A4A',w='FFC27A');S=Image.new('RGBA',(1024,1024),(0,0,0,0));m={};x=y=6
for t,k in SH:
    f=font('anton',54);b=f.getbbox(t);w,h=b[2]-b[0],b[3]-b[1]
    if x+w>1016:x=6;y+=72
    q=TX.get(t,t);z=54;fz=font('anton',z)
    while fz.getbbox(q)[2]-fz.getbbox(q)[0]>w:z-=1;fz=font('anton',z)
    bb=fz.getbbox(q);ImageDraw.Draw(S).text((x+(w-(bb[2]-bb[0]))/2-bb[0],y+(h-(bb[3]-bb[1]))/2-bb[1]),q,font=fz,fill=co(k));m[t]=[x-2,y-2,x+w+2,y+h+2,w/54,h/54];x+=w+14
print('sign y',y);alpha('sign2',S);
