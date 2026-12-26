# rumah gaya Los Angeles selatan: bungalow, stucco Spanyol, ranch bergarasi, rumah pascaperang
# satuan lokal (dikali BS saat ditempatkan). bingkai: u sepanjang muka, d ke jalan, z ke atas
import copy
from shapely.geometry import Polygon as _HP,Point as _Pt
from shapely.ops import unary_union as _uu
from shapely import constrained_delaunay_triangles as _cdt
_BLK=pickle.load(open('/home/claude/mapgen/rbx/build_v5.pkl','rb')) if MODE!='rekam' else None
HINST=[];HAREA=[];HREP={};_H=random.Random(2024)
def _site():
    # cari tapak tiap rumah: melebar dan mundur selama lorong tetap >= 3 m
    KD=json.load(open('/home/claude/mapgen/rbx/kf.json'));B=D['b'];hs=[n for n in range(len(B)) if KD.get(f'{n}:kind')=='house'];PL={n:_HP(B[n]['p']) for n in range(len(B))}
    jl=_uu([_HP(t).buffer(.01) for t in D['road']+D['swalk']]);pk=_uu([_HP(t).buffer(.01) for T in D['parks'] for t in T]);zn=_uu([_Pt(*z).buffer(11) for z in D['zones']])
    old=_uu([PL[n].buffer(2.6) for n in hs]);st=[]
    for c,s,r,t,k in _BLK['COLL'][:_BLK['NCOL']]:
        if c[2]-s[2]/2>3.2:continue
        cs,sn=math.cos(r),math.sin(r);q=_HP([(c[0]+a*s[0]/2*cs-b_*s[1]/2*sn,c[1]+a*s[0]/2*sn+b_*s[1]/2*cs) for a,b_ in((1,1),(-1,1),(-1,-1),(1,-1))])
        if q.area>0 and not old.contains(q):st.append(q)
    st=_uu(st);big=_uu([_Pt(q[1],q[2]).buffer({'court':14,'skate':12,'picnic':5,'playground':7,'container':3.4}.get(q[0],1.0)) for q in D['props'] if q[0] in('court','skate','picnic','playground','container','billboard','busstop','stall','pole','palm0','palm1','palm2','tree0','tree1','laundry')])
    out={};done={}
    for n in hs:
        b=B[n];p=b['p'];f=b['f'];a,c=p[f],p[(f+1)%4];W=math.dist(a,c);T=math.dist(c,p[(f+2)%4]);x=((c[0]-a[0])/W,(c[1]-a[1])/W);nn=(x[1],-x[0]);l=r=e=0.
        ob=_uu([done.get(m,PL[m]) for m in range(len(B)) if m!=n and PL[m].distance(PL[n])<30])
        rc=lambda l,r,e:_HP([(a[0]+x[0]*u+nn[0]*d,a[1]+x[1]*u+nn[1]*d) for u,d in((-l,0),(W+r,0),(W+r,-T-e),(-l,-T-e))])
        ok=lambda q:q.distance(ob)>=3.0 and q.distance(jl)>=.2 and q.distance(st)>=1.7 and not q.intersects(pk) and not q.intersects(zn) and q.distance(big)>.5
        for it in range(40):
            mv=False
            for ax in range(3):
                if ax<2 and W+l+r>=11.5:continue
                if ax==2 and T+e>=14.5:continue
                t=[l,r,e];t[ax]+=.5;q=rc(*t)
                new=q.difference(rc(l,r,e).buffer(.01))
                if new.is_empty or not(new.distance(ob)>=3.0 and new.distance(jl)>=.2 and new.distance(st)>=1.7 and not new.intersects(pk) and not new.intersects(zn) and new.distance(big)>.5):continue
                l,r,e=t;mv=True
            if not mv:break
        q=rc(l,r,e);done[n]=q;fr=q.distance(jl);P=lambda u,d:(a[0]+x[0]*u+nn[0]*d,a[1]+x[1]*u+nn[1]*d);ss=lambda u:next((d/10 for d in range(0,90) if jl.intersects(_Pt(*P(u,d/10)))),9);sw=min(ss(-l+(W+l+r)*i/10) for i in range(11));out[n]=dict(a=P(-l,0),b=P(W+r,0),W=(W+l+r)/BS,T=(T+e)/BS,sw=sw/BS,poly=q,ss=lambda u,ss=ss,l=l:ss(u*BS-l)/BS)
    for n,q in {14:3,66:1,2:2}.items():
        s=out[n];a,b_=s['a'],s['b'];L=math.dist(a,b_);x=((b_[0]-a[0])/L,(b_[1]-a[1])/L);nn=(x[1],-x[0]);T=s['T']*BS;f=lambda u,d:(a[0]+x[0]*u+nn[0]*d,a[1]+x[1]*u+nn[1]*d);a2,b2=[(f(0,0),f(L,0)),(f(L,0),f(L,-T)),(f(L,-T),f(0,-T)),(f(0,-T),f(0,0))][q];W2=math.dist(a2,b2);x2=((b2[0]-a2[0])/W2,(b2[1]-a2[1])/W2);n2=(x2[1],-x2[0])
        ss=lambda u,a2=a2,x2=x2,n2=n2:next((d/10 for d in range(0,90) if jl.intersects(_Pt(a2[0]+x2[0]*u*BS+n2[0]*d/10,a2[1]+x2[1]*u*BS+n2[1]*d/10))),9)/BS
        s.update(a=a2,b=b2,W=W2/BS,T=(L if q%2 else T)/BS,ss=ss,sw=min(ss(W2/BS*i/10) for i in range(11)))
    return out
SITE=_site() if MODE!='rekam' else {}
HC=dict(jen1=(0,0,256,256),jen2=(256,0,512,256),jen3=(512,0,768,256),jen4=(768,0,1024,256),leb1=(0,256,512,512),leb2=(512,256,1024,512),gar1=(0,512,512,768),gar2=(512,512,1024,768),pin1=(0,768,128,1024),pin2=(128,768,256,1024),pin3=(256,768,384,1024),pin4=(384,768,512,1024),vent=(512,768,640,896),ac=(640,768,768,896))
class HB:
    def __init__(s,mb,a,b):s.f=Fr(mb,a,b);s.mb=mb
    def at(s,u,d):
        o=HB.__new__(HB);o.mb=s.mb;p,q=s.f.P(u,d,0)[:2],s.f.P(u+1,d,0)[:2];o.f=Fr(s.mb,p,q);return o
    def side(s,u0,d0,u1,d1):
        o=HB.__new__(HB);o.mb=s.mb;o.f=Fr(s.mb,s.f.P(u0,d0,0)[:2],s.f.P(u1,d1,0)[:2]);return o
    def face(s,k,pts,out,cell_=None):
        # muka datar: arah putar dipaksa keluar, uv dari bidangnya sendiri
        P=[s.f.P(*p) for p in pts];nr=[0,0,0]
        for i in range(len(P)):
            a,b=P[i],P[(i+1)%len(P)];nr[0]+=(a[1]-b[1])*(a[2]+b[2]);nr[1]+=(a[2]-b[2])*(a[0]+b[0]);nr[2]+=(a[0]-b[0])*(a[1]+b[1])
        o0,o1=s.f.P(*out),s.f.P(0,0,0)
        if sum(nr[i]*(o0[i]-o1[i]) for i in range(3))<0:P=P[::-1];pts=pts[::-1];nr=[-v for v in nr]
        l=math.sqrt(sum(v*v for v in nr)) or 1;nr=[v/l for v in nr];h=math.hypot(nr[0],nr[1])
        if h<.05:uv=[(p[0],p[1]) for p in pts]
        else:
            t=(-nr[1]/h,nr[0]/h);w=(-nr[2]*t[1],nr[2]*t[0],nr[0]*t[1]-nr[1]*t[0]);sg=1 if w[2]>=0 else -1;uv=[(p[0]*t[0]+p[1]*t[1],sg*(p[0]*w[0]+p[1]*w[1]+p[2]*w[2])) for p in P]
            if abs(nr[2])>.2:m=(min(q[0] for q in uv),min(q[1] for q in uv));uv=[(q[0]-m[0],q[1]-m[1]) for q in uv]
        s.mb.add(k,P,[tuple(range(len(P)))],[uv])
    def solid(s,k,v,top=None,skip=()):
        # 8 titik: 4 bawah lalu 4 atas
        c=[sum(q[i] for q in v)/8 for i in range(3)]
        for i,fc in enumerate(((0,1,2,3),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7))):
            if i in skip:continue
            q=[v[j] for j in fc];m=[sum(p[j] for p in q)/4 for j in range(3)];s.face(top if (i==1 and top) else k,q,tuple(m[j]-c[j] for j in range(3)))
    def b(s,k,*a,col=False,t='B'):
        s.f.b(k,*a)
        if col:cbox(s.f,*a,t)
    def col(s,*a,t='B'):cbox(s.f,*a,t)
    def cell(s,n,u0,u1,d,z0,z1):x0,y0,x1,y1=HC[n];cell(s.f,'hs',u0,u1,d,z0,z1,x0/1024,y0/1024,x1/1024,y1/1024)
    def slope(s,p0,p1,wd,th=.28):
        # collider miring dari p0 (bawah) ke p1 (atas), di tengah lebar wd
        A,B_=s.f.P(*p0),s.f.P(*p1);h=math.hypot(B_[0]-A[0],B_[1]-A[1]);z=B_[2]-A[2];L=math.hypot(h,z);an=math.atan2(z,h);nx,nz=-math.sin(an),math.cos(an);r=math.atan2(B_[1]-A[1],B_[0]-A[0]);m=[(A[i]+B_[i])/2 for i in range(3)]
        COLL.append(((m[0]-math.cos(r)*nx*th/2,m[1]-math.sin(r)*nx*th/2,m[2]-nz*th/2),(L,wd,th),r,an,'B'))
T_H=.13
def _ax(ax):return (lambda a,b,z:(a,b,z)) if ax=='d' else (lambda a,b,z:(b,a,z))
def gable(o,rf,u0,u1,d0,d1,z,rise,ax='d',ov=.55,oe=.45,k=None,trim='frame',ends=(1,1),tails=False,coll=True):
    # bubungan sejajar ax. lo..hi = arah lereng, e0..e1 = arah bubungan
    lo,hi,e0,e1=(u0,u1,d0,d1) if ax=='d' else (d0,d1,u0,u1);X=_ax(ax);m=(lo+hi)/2;hf=(hi-lo)/2;sl=rise/hf;ze=z-sl*ov;zr=z+rise;a0=e0-(oe if ends[0] else 0);a1=e1+(oe if ends[1] else 0)
    for sg in(-1,1):
        w=m+sg*(hf+ov);v=[X(w,a0,ze),X(w,a1,ze),X(m,a1,zr),X(m,a0,zr)];v+=[(p[0],p[1],p[2]+T_H) for p in v];o.solid('wood',v,rf)
        q0,q1=sorted((w,w+sg*.05));o.b(trim,*((q0,q1,a0,a1) if ax=='d' else (a0,a1,q0,q1)),ze-.06,ze+T_H+.01)
        if coll:o.slope(X(w,(a0+a1)/2,ze+T_H),X(m,(a0+a1)/2,zr+T_H),a1-a0)
        for en,a,s2 in((ends[0],a0,-1),(ends[1],a1,1)):
            if en:
                q=[];dz=.2
                for aa in(a,a+s2*.06):q.append([X(w,aa,ze-dz+T_H),X(m,aa,zr-dz+T_H),X(m,aa,zr+T_H+.04),X(w,aa,ze+T_H+.04)])
                o.solid(trim,q[0]+q[1])
        if tails:
            t=a0+.35
            while t<a1-.2:
                g=[(hf-.05,0),(hf+ov-.02,0)];v=[]
                for dz in(-.17,-.03):v+=[X(m+sg*g[0][0],t,z+sl*.05+dz),X(m+sg*g[1][0],t,ze+dz),X(m+sg*g[1][0],t+.09,ze+dz),X(m+sg*g[0][0],t+.09,z+sl*.05+dz)]
                o.solid(trim,v,skip=(1,));t+=.95
    if k:
        for en,e,s2 in((ends[0],e0,-1),(ends[1],e1,1)):
            if en:o.face(k,[X(lo,e,z),X(hi,e,z),X(m,e,zr)],X(0,s2,0) if ax=='d' else (s2,0,0))
    if coll:o.col(*((lo+hf*.5,hi-hf*.5,e0,e1) if ax=='d' else (e0,e1,lo+hf*.5,hi-hf*.5)),z-.1,z+rise*.5)
    return zr
def hip(o,rf,u0,u1,d0,d1,z,sl,ov=.6,trim='frame'):
    u0-=ov;u1+=ov;d0-=ov;d1+=ov;ze=z-sl*0;W,Dp=u1-u0,d1-d0;h=min(W,Dp)/2;zr=ze+sl*h;t=T_H
    A,B_,C_,E_=(u0,d1,ze+t),(u1,d1,ze+t),(u1,d0,ze+t),(u0,d0,ze+t)
    if W>=Dp:R0,R1=(u0+h,(d0+d1)/2,zr+t),(u1-h,(d0+d1)/2,zr+t);fs=[([A,B_,R1,R0],(0,1,.5)),([C_,E_,R0,R1],(0,-1,.5)),([B_,C_,R1],(1,0,.5)),([E_,A,R0],(-1,0,.5))]
    else:R0,R1=((u0+u1)/2,d1-h,zr+t),((u0+u1)/2,d0+h,zr+t);fs=[([A,B_,R0],(0,1,.5)),([C_,E_,R1],(0,-1,.5)),([B_,C_,R1,R0],(1,0,.5)),([E_,A,R0,R1],(-1,0,.5))]
    for p,ou in fs:
        if len(p)==4 and math.dist(p[2],p[3])<.02:p=p[:3]
        o.face(rf,p,ou)
    o.face('wood',[(p[0],p[1],ze-.05) for p in(A,B_,C_,E_)],(0,0,-1))
    for q in((u0,u1,d1-.06,d1),(u0,u1,d0,d0+.06),(u0,u0+.06,d0,d1),(u1-.06,u1,d0,d1)):o.b(trim,*q,ze-.05,ze+t-.005)
    # collider: tiap lereng jadi beberapa jalur, isi datar di bawahnya
    N_=4;cu,cd=(u0+u1)/2,(d0+d1)/2
    for i in range(N_):
        a,b_=h*i/N_,h*(i+1)/N_;za,zb=ze+t+sl*a,ze+t+sl*b_
        for sg in(1,-1):
            e=d1 if sg>0 else d0;o.slope((cu,e-sg*a,za),(cu,e-sg*b_,zb),max(.3,W-2*(a+b_)/2));e=u1 if sg>0 else u0;o.slope((e-sg*a,cd,za),(e-sg*b_,cd,zb),max(.3,Dp-2*(a+b_)/2))
        if i:o.col(u0+a,u1-a,d0+a,d1-a,ze-.05,ze+t+sl*a-.02)
    return zr
def shed(o,rf,u0,u1,d0,z0,d1,z1,trim='wood',coll=True,t=.12):
    # atap satu lereng: d0 (dekat tembok, tinggi z0) ke d1 (luar, rendah z1)
    v=[(u0,d0,z0),(u1,d0,z0),(u1,d1,z1),(u0,d1,z1)];v+=[(p[0],p[1],p[2]+t) for p in v];o.solid(trim,v,rf)
    if coll:o.slope(((u0+u1)/2,d1,z1+t),((u0+u1)/2,d0,z0+t),abs(u1-u0),.2)
def body(o,k,u0,u1,d0,d1,h,kaki='cinder',main=True):
    p=[o.f.P(u,d,0)[:2] for u,d in((u0,d1),(u1,d1),(u1,d0),(u0,d0))]
    for e in edges(o.mb,p):e.quad(k,0,e.L,0,0,h)
    band(o.mb,kaki,p,0,.05,0,.4)
    if main:SHELL.append((p,h))
    else:o.col(u0,u1,d0,d1,0,h)
    return p
def win(o,u,z,w,h,c,trim='frame',d=.03,sill=True):
    o.cell(c,u,u+w,d,z,z+h);o.b(trim,u-.1,u+w+.1,0,d+.05,z+h,z+h+.14)
    if sill:o.b(trim,u-.08,u+w+.08,0,d+.09,z-.09,z)
def pintu(o,u,c,z=.0,w=1.12,h=2.35,trim='frame'):
    o.cell(c,u,u+w,.05,z+.02,z+h);o.b(trim,u-.12,u+w+.12,0,.1,z+h,z+h+.16);o.b('warm',u+w+.22,u+w+.34,.02,.16,z+1.75,z+2)
def arch(o,k,u0,u1,d0,d1,z1,uc,w,zs,rise,n=8,sisi=True):
    # panel tembok tebal dengan bukaan lengkung
    a,b=uc-w/2,uc+w/2;q=[(uc-w/2*math.cos(math.pi*i/n),zs+rise*math.sin(math.pi*i/n)) for i in range(n+1)]
    for d,s2 in((d1,1),(d0,-1)):
        o.face(k,[(u0,d,0),(a,d,0),(a,d,z1),(u0,d,z1)],(0,s2,0));o.face(k,[(b,d,0),(u1,d,0),(u1,d,z1),(b,d,z1)],(0,s2,0))
        for i in range(n):o.face(k,[(q[i][0],d,q[i][1]),(q[i+1][0],d,q[i+1][1]),(q[i+1][0],d,z1),(q[i][0],d,z1)],(0,s2,0))
    for i in range(n):o.face(k,[(q[i][0],d0,q[i][1]),(q[i+1][0],d0,q[i+1][1]),(q[i+1][0],d1,q[i+1][1]),(q[i][0],d1,q[i][1])],(uc-(q[i][0]+q[i+1][0])/2,0,zs-(q[i][1]+q[i+1][1])/2-.01))
    o.face(k,[(a,d0,0),(a,d1,0),(a,d1,zs),(a,d0,zs)],(1,0,0));o.face(k,[(b,d0,0),(b,d1,0),(b,d1,zs),(b,d0,zs)],(-1,0,0))
    if sisi:o.face(k,[(u0,d0,0),(u0,d1,0),(u0,d1,z1),(u0,d0,z1)],(-1,0,0));o.face(k,[(u1,d0,0),(u1,d1,0),(u1,d1,z1),(u1,d0,z1)],(1,0,0))
    o.col(u0,a,d0,d1,0,z1);o.col(b,u1,d0,d1,0,z1);o.col(a,b,d0,d1,zs+rise*.8,z1)
def tiang(o,u,d,h,kaki,z0=0):
    # tiang bungalow: kaki bata, batang mengecil ke atas
    o.b(kaki,u-.3,u+.3,d-.3,d+.3,0,1.15);o.b('conc',u-.36,u+.36,d-.36,d+.36,1.15,1.25);v=[(u+a*.23,d+b*.23,1.25) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]+[(u+a*.15,d+b*.15,h) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))];o.solid('frame',v,skip=(0,1));o.col(u-.3,u+.3,d-.3,d+.3,0,h)
def undak(o,u0,u1,d,fl):
    o.b('conc',u0,u1,d,d+.42,0,fl/2,col=True)
def sisi(o,W,d0,d1,h,r,jl=('jen1','jen2','jen3','jen4')):
    # jendela samping dan belakang, AC jendela, meteran
    L=d1-d0;S=[o.side(W,d1,W,d0),o.side(0,d0,0,d1),o.side(W,d0,0,d0)]
    for i,s in enumerate(S):
        l=s.f.L;n=max(1,int(l/3.1));g=l/n;ac=r.randrange(n)
        for q in range(n):
            if l<2:break
            u=g*(q+.5)-.55;c=r.choice(jl)
            if i==2 and q==n//2 and n>1:pintu(s,u,'pin4',0);continue
            win(s,u,1.0,1.1,1.3,c)
            if q==ac and r.random()<.7:s.b('gw',u+.15,u+.95,.0,.42,.98,1.46);s.cell('ac',u+.17,u+.93,.425,1.0,1.44)
        if i<2 and l>4:s.b('shutter',l-.75,l-.4,0,.2,.8,1.5);s.b('iron',l-.6,l-.55,0,.06,1.5,h);
        if i<2 and l>3.4 and r.random()<.4:g_hand(s.f,l*.5,1.6,2.4)
def atapan(o,u,d,z,r):
    # cerobong pipa dan parabola
    o.b('chrome',u-.07,u+.07,d-.07,d+.07,z-.5,z+.45)
    if r.random()<.6:o.b('iron',u+.8,u+.86,d,d+.06,z-.5,z+.5);cyl(o.mb,'gw',*o.f.P(u+.83,d+.12,0)[:2],z+.35,z+.42,.32,.3,8)
TIPE=json.load(open('/home/claude/mapgen/rbx/tipe.json'));WARNA={}
def pilih(l,r):
    me=SITE[n]['poly'];dk=[WARNA[m] for m in WARNA if SITE[m]['poly'].distance(me)<26];c=r.choice(l);l2=[k for k in l if k not in dk]
    if c in dk and l2:c=random.Random(n).choice(l2)
    WARNA[n]=c;return c
def bungalow(o,W,T,pd,Y,r):
    B_=T-Y-pd;k=pilih(['sdb','sdy','sdw','siding','siding2'],r);kk=r.choice(['brick','brick','cinder','brick2']);rf=r.choice(['shingle','shg']);tr='wood' if k in('sdw','sdy') and r.random()<.6 else 'frame';fl=.34;h=2.95;f0=-Y;f1=f0-pd;bk=-T;fg=W<=B_*1.5 and W<8.6
    body(o,k,0,W,bk,f1,h,kk);pw=W if W<5.6 else max(3.8,W*r.uniform(.5,.62));mir=r.random()<.5;p0=0 if mir else W-pw;p1=p0+pw
    if fg:zr=gable(o,rf,0,W,bk,f1,h,min(2.3,.44*W/2),'d',.6,.5,k,tr,tails=True)
    else:zr=gable(o,rf,0,W,bk,f1,h,min(2.0,.42*B_/2),'u',.6,.45,k,tr,tails=True)
    # teras
    o.b('conc',p0,p1,f1,f0,0,fl,col=True);sl=.4;zp=2.62;rp=sl*pw/2;bk2=f1
    if not fg:q=min(2.0,.42*B_/2)/(B_/2);bk2=f1-max(.0,min(B_/2-.1,(zp+rp-h)/q))
    o_=o.at(0,0);gable(o_,rf,p0+.12,p1-.12,bk2,f0-.1,zp,rp*(pw-.24)/pw,'d',.42,.42,k,tr,ends=(0,1))
    o.b(tr,p0+.02,p1-.02,f0-.42,f0-.08,zp-.3,zp+.02);[o.b(tr,x,x+.2,f1,f0-.1,zp-.3,zp) for x in(p0+.12,p1-.32)]
    X=[p0+.36,p1-.36]+([(p0+p1)/2] if pw>6.4 else [])
    for x in X:tiang(o,x,f0-.34,zp-.3,kk)
    dw=1.15;du=r.choice([p0+.75,p1-.75-dw]) if pw>3.6 else (p0+p1-dw)/2;sc=du+dw/2;g0,g1=sc-.75,sc+.75
    for a,b in((p0+.64,g0),(g1,p1-.64)):
        if b-a>.35:o.b(k,a,b,f0-.42,f0-.26,fl,1.02,col=True);o.b(tr,a,b,f0-.48,f0-.2,1.02,1.12)
    undak(o,g0,g1,f0,fl);F=o.at(0,f1);pintu(F,du,r.choice(['pin1','pin2']),fl)
    fr=[(p0+.3,du-.35),(du+dw+.5,p1-.3)]+([(.4,p0-.3)] if p0>1.8 else [])+([(p1+.3,W-.4)] if W-p1>1.8 else [])
    for a,b in fr:
        w=b-a
        if w>=2.2:g=min(2.7,w);win(F,(a+b-g)/2,1.0,g,1.45,r.choice(['leb1','leb2']),tr)
        elif w>=1.1:g=min(1.2,w);win(F,(a+b-g)/2,1.0,g,1.35,r.choice(['jen1','jen2','jen3']),tr)
    G_=o.at(0,f0-.1);m=(p0+p1)/2;G_.cell('vent',m-.38,m+.38,.03,zp+rp*.28,zp+rp*.28+min(.76,rp*.5))
    if fg:F.cell('vent',W/2-.35,W/2+.35,.03,zr-1.0,zr-.4) if zr-.9>zp+rp*.9 else None
    sisi(o,W,bk,f1,h,r)
    if r.random()<.6:
        c=W+.0 if mir else -.0;s2=1 if mir else -1;dd=(bk+f1)/2;a,b=sorted((c,c+s2*.5));o.b(kk,a,b,dd-.6,dd+.6,0,zr+.35,col=True);o.b('conc',a-.06,b+.06,dd-.66,dd+.66,zr+.35,zr+.47)
    atapan(o,W*.3,(bk+f1)/2,h+.7,r)
    if pw>4.2:
        x=(p0+.64+g0)/2 if g0-p0>p1-g1 else (g1+p1-.64)/2
        if pd>1.5:HINST.append((r.choice(['sofa','bench','sofa']),o,x,f1+.55,fl,pi))
    return dict(jalan=(g0,g1),mobil=None,k=k,undak=True)
def spanyol(o,W,T,pd,Y,r):
    B_=T-Y-pd;k=pilih(['cream','pink','ochre','white','tan'],r);h=2.95;pr=.55;f0=-Y;f1=f0-pd;bk=-T;tr='wood';mir=r.random()<.5
    p=body(o,k,0,W,bk,f1,h,k);pw=min(3.1,W*.45);p0=.0 if mir else W-pw;p1=p0+pw
    band(o.mb,k,p,-.22,0,h,h+pr);band(o.mb,'tile',p,-.27,.07,h+pr,h+pr+.13,{},True);cap(o.mb,'tar',p,h+.02)
    for e in edges(o.mb,p):cbox(e,0,e.L,-.22,.05,h,h+pr+.1)
    # muka depan naik bertingkat
    m=(p1+W)/2 if mir else p0/2;w=min(3.4,(W-pw)*.6);F=o.at(0,f1);
    for a,z in((w/2,.42),(w/2-.45,.8)):F.b(k,m-a,m+a,-.23,.012,h+pr+.1,h+pr+z);F.b('tile',m-a-.05,m+a+.05,-.28,.07,h+pr+z,h+pr+z+.12)
    # serambi lengkung dengan atap genteng
    ph=2.95;arch(o,k,p0,p1,f0-.28,f0,ph,(p0+p1)/2,min(1.7,pw-.9),1.55,.85)
    s=o.side(p1,f0,p1,f1) if mir else o.side(p0,f1,p0,f0)
    if pd>1.35:arch(s,k,.02,pd-.0,-.26,0,ph-.0,(pd)/2-.1,pd-.75,1.5,.6,6,False)
    x0,x1=(p0,p0+.26) if mir else (p1-.26,p1);o.b(k,x0,x1,f1,f0-.02,0,ph,col=True)
    shed(o,'tile',p0-.25,p1+.25,f1,ph+.62,f0+.35,ph,'wood')
    for x,sg in((p0,-1),(p1,1)):o.face(k,[(x,f1,ph),(x,f0,ph),(x,f0,ph+.17),(x,f1,ph+.62)],(sg,0,0))
    o.face(k,[(p0,f0,ph),(p1,f0,ph),(p1,f0,ph+.17),(p0,f0,ph+.17)],(0,1,0));o.b('conc',p0+.02,p1-.02,f1,f0-.03,0,.1,col=True)
    pintu(F,(p0+p1)/2-.56,'pin3',.08,trim='wood')
    # kamar depan maju sedikit + jendela besar bertajuk genteng
    a,b=(p1+.35,W) if mir else (0,p0-.35);bd=min(.7,pd*.45)
    if b-a>2.4:
        w=min(3.0,b-a-.7);u=(a+b-w)/2;c=r.choice(['leb1','leb2']);G_=F;ck=(u-.35,u+w+.35)
        o.b(k,*ck,f1,f1+bd,0,2.62,col=True);G_=o.at(0,f1+bd);win(G_,u,.95,w,1.5,c,'wood');shed(o,'tile',ck[0]-.18,ck[1]+.18,f1,3.02,f1+bd+.42,2.62,'wood')
    elif b-a>1.4:win(F,(a+b)/2-.6,1.0,1.2,1.4,r.choice(['jen2','jen3']),'wood')
    if pw<W*.44 and b-a>5.2:pass
    for i in range(3):F.b('rust',m-.42+i*.36,m-.3+i*.36,0,.22,h-.02+.06,h+.18)
    sisi(o,W,bk,f1,h,r)
    q=min(1.2,W*.2);o.b('shutter',W/2-.6,W/2+.6,(bk+f1)/2-.45,(bk+f1)/2+.45,h+.12,h+.95,col=True);o.b('iron',W/2-.4,W/2+.4,(bk+f1)/2-.3,(bk+f1)/2+.3,h+.95,h+1.0);atapan(o,W*.25,bk+B_*.3,h+.5,r)
    c=(p0+p1)/2;return dict(jalan=(c-.65,c+.65),mobil=None,k=k,undak=False)
def ranch(o,W,T,pd,Y,r):
    B_=T-Y-pd;k=pilih(['tan','white','mint','blue','siding','sdy','cream'],r);k2=r.choice(['brick','brick2','cinder','brick']);rf=r.choice(['shg','shingle','shg']);h=2.75;f0=-Y;f1=f0-pd;bk=-T;gw=min(4.2,max(3.5,W*.36));mir=r.random()<.5;g0=0 if mir else W-gw;g1=g0+gw;a,b=(g1,W) if mir else (0,g0)
    body(o,k,0,W,bk,f1,h,k2);sl=.34;zr=hip(o,rf,0,W,bk,f0-.35,h,sl,.5)
    # sayap garasi
    p=[o.f.P(u,d,0)[:2] for u,d in((g0,f0),(g1,f0),(g1,f1-.2),(g0,f1-.2))]
    for i,e in enumerate(edges(o.mb,p)):
        if i!=2:e.quad(k,0,e.L,0,0,h)
    band(o.mb,k2,p,0,.05,0,.4);o.col(g0,g1,f1,f0,0,h)
    zg=h+.22;ris=sl*gw/2;gable(o.at(0,0),rf,g0,g1,max(bk+gw/2+.7,bk+B_*.3),f0,zg,ris,'d',.56,.5,k,'frame',ends=(0,1));FG=o.at(0,f0)
    FG.face(k,[(g0,0,h),(g1,0,h),(g1,0,zg),(g0,0,zg)],(0,1,0));w=gw-.9;c=(g0+g1)/2;FG.cell(r.choice(['gar1','gar1','gar2']),c-w/2,c+w/2,.06,.02,2.3)
    for q in((c-w/2-.14,c-w/2,.0,2.44),(c+w/2,c+w/2+.14,0,2.44),(c-w/2,c+w/2,2.3,2.44)):FG.b('frame',q[0],q[1],0,.09,q[2],q[3])
    FG.cell('vent',c-.3,c+.3,.03,zg+.08,zg+.46);FG.b('warm',c+w/2+.2,c+w/2+.32,.02,.18,1.9,2.15)
    # teras rendah di bawah atap, tiang besi/kayu, pinggang bata
    o.b('conc',a,b,f1,f0-.1,0,.16,col=True);n=max(1,round((b-a)/2.8));F=o.at(0,f1)
    for i in range(n+1):
        x=(b-.25-(b-a-.4)*i/n) if mir else (a+.25+(b-a-.4)*i/n)
        if i<n or n==1 and i==0:o.b('frame',x-.09,x+.09,f0-.42,f0-.24,.16,h-.03,col=True)
    F.b(k2,a+.02,b-.02,0,.07,.16,.92);F.b('conc',a+.02,b-.02,0,.12,.92,1.0)
    du=(a+.5) if mir else (b-1.62);F.b(k,du-.14,du+1.26,.0,.13,.16,1.02);D_=o.at(0,f1+.1);pintu(D_,du,r.choice(['pin1','pin2','pin4']),.16,h=2.3);e0,e1=(du+1.7,b-.35) if mir else (a+.35,du-.4)
    if e1-e0>=2:
        w=min(3.2,e1-e0);win(F,(e0+e1-w)/2,1.04,w,1.35,r.choice(['leb1','leb2']),d=.08)
        for x in((e0+e1-w)/2-.48,(e0+e1+w)/2+.14):
            if e0-.2<x and x+.34<e1+.3:F.b(r.choice(['navy','green']) if 0 else 'green' if k in('white','cream','sdy') else 'wood',x,x+.34,.02,.09,1.04,2.39)
    elif e1-e0>=1.1:win(F,(e0+e1)/2-.55,1.04,1.1,1.3,'jen3',d=.08)
    sisi(o,W,bk,f1,h,r);atapan(o,W*.5,(bk+f1)/2-.5,zr-.3,r)
    return dict(jalan=(du-.1,du+1.2),mobil=(c-w/2 if 0 else g0+.35,g1-.35),k=k,undak=False)
def pondok(o,W,T,pd,Y,r):
    B_=T-Y-pd;k=pilih(['mint','pink','blue','white','cream','ochre'],r);rf=r.choice(['shingle','shg']);h=2.85;f0=-Y;f1=f0-pd;bk=-T;st=r.choice(['green','navy','red','green']);mir=r.random()<.5;F=o.at(0,f1)
    body(o,k,0,W,bk,f1,h,'cinder');zr=hip(o,rf,0,W,bk,f1,h,.42,.5);pw=2.5;p0=.35 if mir else W-pw-.35;p1=p0+pw
    if W<5.2:p0=(W-pw)*(.12 if mir else .88);p1=p0+pw
    # teras kecil beratap pelana, tiang besi tempa
    zp=2.55;fl=.3;o.b('conc',p0,p1,f1,f0,0,fl,col=True);gable(o.at(0,0),rf,p0+.05,p1-.05,f1-.9,f0-.1,zp,.52*pw/2,'d',.3,.3,k,'frame',ends=(0,1));o.b('frame',p0+.05,p1-.05,f0-.3,f0-.11,zp-.2,zp+.01)
    for x in(p0+.18,p1-.18):
        o.col(x-.12,x+.12,f0-.33,f0-.09,0,zp)
        for q in(-.11,.08):o.b('gw',x+q,x+q+.035,f0-.23,f0-.195,fl,zp-.2)
        for i in range(5):z=fl+.25+i*.4;o.b('gw',x-.1,x+.1,f0-.225,f0-.2,z,z+.03)
    c=(p0+p1)/2;undak(o,c-.7,c+.7,f0,fl);pintu(F,c-.56,'pin4',fl)
    for x in(p0+.1,p1-.1):
        e=o.side(x,f1,x,f0-.3);e.f.quad('bars',0,pd-.3,0,fl,fl+.85);e=o.side(x,f0-.3,x,f1);e.f.quad('bars',0,pd-.3,0,fl,fl+.85);o.col(x-.03,x+.03,f1,f0-.3,fl,fl+.85,t='N');o.b('iron',x-.03,x+.03,f1,f0-.3,fl+.82,fl+.88)
    a,b=(p1+.3,W-.4) if mir else (.4,p0-.3);L=b-a;S_=[]
    if L>5:S_=[(a+.2,2.6),(b-1.6,1.3)] if mir else [(a+.3,1.3),(b-2.8,2.6)]
    elif L>=2.2:S_=[((a+b)/2-min(2.6,L)/2,min(2.6,L))]
    elif L>=1.1:S_=[((a+b)/2-.55,1.1)]
    for u,w in S_:
        win(F,u,1.0,w,1.35,r.choice(['leb1','leb2']) if w>2 else r.choice(['jen1','jen3','jen4']))
        # tenda logam garis-garis
        u0,u1=u-.15,u+w+.15;n=max(4,int((u1-u0)/.3));shed(F,'gw',u0,u1,.02,2.62,.85,2.18,'gw',False,.05);sl=(2.18-2.62)/.83
        for i in range(0,n,2):x0=u0+(u1-u0)*i/n;x1=u0+(u1-u0)*(i+1)/n;F.face(st,[(x0,.02,2.69),(x1,.02,2.69),(x1,.86,2.245),(x0,.86,2.245)],(0,.5,1));F.b(st,x0,x1,.85,.88,2.0,2.24)
    sisi(o,W,bk,f1,h,r);atapan(o,W*.4,(bk+f1)/2+.3,zr-.35,r)
    return dict(jalan=(c-.6,c+.6),mobil=None,k=k,undak=True)
def _lot(o,W,T,Y,sw,info,r,n,ss):
    # halaman: rumput kering, jalan setapak, jalur mobil, pagar depan
    q=min(sw,1.25);j0,j1=info['jalan'];mo=info['mobil'];oj=min(min(ss(j0),ss(j1)),1.6)-.03;om=min(min(ss(mo[0]),ss(mo[1])),1.6)-.03 if mo else 0;ml=.4 if info['undak'] else -.02
    if Y<1.0:
        if mo:o.b('conc',mo[0],mo[1],-Y+.02,om,0,.12/BS)
        o.b('conc',j0,j1,-Y+ml,oj,0,.12/BS);return
    fr=min(q-.2,.3);cut=sorted([(j0,j1)]+([mo] if mo else []));u=0;G_=[]
    for a,b in cut+[(W,W)]:
        if a-u>.15:G_.append((u,a))
        u=max(u,b)
    for a,b in G_:o.b('grass',a,b,-Y+.0,fr,0,.13/BS) if 0 else o.face('grass',[(a,-Y,.14/BS),(b,-Y,.14/BS),(b,fr,.14/BS),(a,fr,.14/BS)],(0,0,1))
    o.b('conc',j0,j1,-Y+ml,oj,0,.16/BS)
    if mo:o.b('conc',mo[0],mo[1],-Y+.02,om,0,.16/BS)
    if Y<1.0:return
    jn=r.choice(['besi','besi','stuko','kayu','hijau']);k=info['k'] if info['k'] in('cream','pink','ochre','white','tan','mint','blue') else 'cinder';H_=1.05
    def pagar(s,L):
        if L<.5:return
        if jn=='besi':
            s.f.quad('bars',0,L,.012,.05,H_);s.b('iron',0,L,-.035,.035,H_-.02,H_+.03);t=o_back(s,L);n_=max(1,round(L/2.4));[s.b('iron',L*i/n_-.04,L*i/n_+.04,-.05,.05,0,H_+.12) for i in range(n_+1)];s.col(0,L,-.04,.04,0,H_)
        elif jn=='stuko':
            s.b(k,0,L,-.1,.1,0,.6);s.f.quad('bars',0,L,.012,.6,H_+.1);o_back(s,L,.6,H_+.1);s.b('iron',0,L,-.035,.035,H_+.08,H_+.13);s.col(0,L,-.1,.1,0,H_+.1);n_=max(1,round(L/3));[s.b(k,max(0,min(L-.3,L*i/n_-.15)),max(.3,min(L,L*i/n_+.15)),-.15,.15,0,H_+.22) for i in range(n_+1)]
        elif jn=='kayu':
            x=0
            while x<L-.12:s.b('gw',x,x+.13,-.02,.02,.06,.92);x+=.24
            for zz in(.25,.7):s.b('gw',0,L,-.06,-.02,zz,zz+.09)
            s.col(0,L,-.06,.04,0,.92)
        else:
            s.b('leaf',0,L,-.28,.28,.0,.85);x=.4
            while x<L-.2:leafball(s.mb,*s.f.P(x,0,0)[:2],.75,.38,1);x+=.75
            s.col(0,L,-.28,.28,0,.95)
    def o_back(s,L,z0=.05,z1=None):
        z1=z1 or H_;a,b=s.f.P(L,0,0)[:2],s.f.P(0,0,0)[:2];Fr(s.mb,a,b).quad('bars',0,L,.012,z0,z1)
    for a,b in G_:
        s=o.side(a,fr-.3,b,fr-.3);pagar(s,s.f.L)
    e=.32 if jn=='hijau' else .12
    for x,(a,b) in((0,(-Y+.1,fr-.42)),(W,(fr-.42,-Y+.1))):s=o.side(x+(e if x==0 else -e),a,x+(e if x==0 else -e),b);pagar(s,s.f.L)
    # isi halaman
    G_.sort(key=lambda g:g[0]-g[1]);a,b=G_[0]
    if b-a>1.6 and Y>1.6:
        t=r.choice(['palm0','palm2','tree0','tree1','','']);u=a+(b-a)*r.uniform(.35,.65)
        if t:HINST.append((t,o,u,-Y/2+.1,.1,r.uniform(0,6)))
        for _ in range(2):HINST.append((r.choice(['planter','bins','tires','boxes','barrel','bench']),o,r.uniform(a+.8,b-.8),-Y+.7 if _==0 else fr-1.15,.12,0)) if b-a>2.6 and _==0 else None
    x=j1+.35 if j1+.5<W else j0-.35;o.b('wood',x-.05,x+.05,fr-.02,fr+.08,0,.95);o.b('gw',x-.16,x+.16,fr-.22,fr+.24,.95,1.22);o.b('red',x+.16,x+.19,fr+.0,fr+.05,1.1,1.36)
def cyl(mb,k,x,y,z0,z1,r0,r1=None,n=10,cap_=True):
    r1=r0 if r1 is None else r1;v=[(x+r*math.cos(math.tau*i/n),y+r*math.sin(math.tau*i/n),z) for r,z in((r0,z0),(r1,z1)) for i in range(n)]
    mb.add(k,v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+([tuple(range(n,2*n)),tuple(range(n-1,-1,-1))] if cap_ else []))
def leafball(mb,x,y,z,r,n,k='leaf',s=.3):
    for a in(.2,1.25,2.3):c,s_=r*1.25*math.cos(a),r*1.25*math.sin(a);fcell(mb,[(x-c,y-s_,z-r*.8),(x+c,y+s_,z-r*.8),(x+c,y+s_,z+r),(x-c,y-s_,z+r)],.5,0,1,.5)
def fcell(mb,pts,x0,y0,x1,y1):
    uv=[(x0,1-y1),(x1,1-y1),(x1,1-y0),(x0,1-y0)];mb.add('fol',pts,[(0,1,2,3)],[uv]);mb.add('fol',pts,[(3,2,1,0)],[uv[::-1]])
_house_lama=house
def house(mb,p,fi,k,clr):
    # versi lama tetap dijalankan ke wadah kosong supaya urutan acak bangunan lain tidak berubah
    a,b=len(COLL),len(SHELL);_house_lama(Mb(),p,fi,k,clr)
    if MODE=='rekam':return
    del COLL[a:];del SHELL[b:];sv=(random.getstate(),Q.getstate(),copy.deepcopy(HN),LAST[:]);s=SITE[n];r=random.Random(9000+n);random.seed(n)
    W,T=s['W'],s['T'];o=HB(mb,(s['a'][0]/BS,s['a'][1]/BS),(s['b'][0]/BS,s['b'][1]/BS))
    if W>=8.2:C_=['ranch','ranch','bungalow','spanyol','pondok']
    elif W>=5.4:C_=['bungalow','spanyol','pondok','bungalow']
    else:C_=['bungalow','pondok']
    m=min(HREP.get(c,0) for c in C_);t=r.choice([c for c in C_ if HREP.get(c,0)<=m+1]);t=TIPE[str(n)];HREP[t]=HREP.get(t,0)+1
    pd=1.65 if T>5.6 else 1.3
    if t=='ranch':pd=1.5 if T>5.6 else 1.2
    if t=='pondok':pd=1.25
    Y=max(0,min(3.0,T-pd-5.4)) if T-pd>5.4 else 0
    if T-pd-Y>8:Y=min(3.4,Y+.4)
    info=globals()[t](o,W,T,pd,Y,r);_lot(o,W,T,Y,s['sw'],info,r,n,s['ss']);s['t']=t;s['Y']=Y;s['j']=info['jalan'];s['pd']=pd
    HAREA.append((n,t,W,T,Y,s));random.setstate(sv[0]);Q.setstate(sv[1]);HN.clear();HN.update(sv[2]);LAST[:]=sv[3]
