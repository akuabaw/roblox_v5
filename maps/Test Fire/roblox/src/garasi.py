# garasi tim: dibangun di bingkai u (sepanjang tembok) dan d (ke arah jalan), satuan meter
from shapely.geometry import Polygon as _P,LineString as _LS,Point as _Pt
from shapely.ops import unary_union as _uu
from shapely import constrained_delaunay_triangles as _cdt
Fr,Mb,band,off,text,cap=G['Fr'],G['Mb'],G['band'],G['off'],G['text'],G['cap'];GINST=[]
_jalan=_uu([_P(t).buffer(.01) for t in D['road']]+[_P(t).buffer(.01) for t in D['swalk']])
G['FLAG'][0]=None;G['SN'][0]=1.0
def garasi(sp):
    A=sp['t']=='A';tim='t'+sp['t'];x,y,w,h=sp['x'],sp['y'],sp['w'],sp['h'];mb=Mb()
    if A:bx=x-w/2+.3;a,b=(bx,y-h/2),(bx,y+h/2)
    else:bx=x+w/2-.3;a,b=(bx,y+h/2),(bx,y-h/2)
    F=Fr(mb,a,b);L=F.L;c=L/2;b_=F.b
    def col(u0,u1,d0,d1,z0,z1,t='B'):COLL.append((F.P((u0+u1)/2,(d0+d1)/2,(z0+z1)/2),(abs(u1-u0),abs(d1-d0),z1-z0),F.r,0.0,t))
    def bc(k,u0,u1,d0,d1,z0,z1):b_(k,u0,u1,d0,d1,z0,z1);col(u0,u1,d0,d1,z0,z1)
    def pr(t,u,d,rot=0,s=1,z=.1):p=F.P(u,d,z);GINST.append((t,p,F.r+rot,s))
    def poly(k,pts,z):
        q=[F.P(u,d,z) for u,d in pts];ar=sum(q[i-1][0]*q[i][1]-q[i][0]*q[i-1][1] for i in range(len(q)));q=q if ar>0 else q[::-1];mb.add(k,q,[tuple(range(len(q)))])
    # halaman: dipotong persis di tepi trotoar
    P0=_P([F.P(u,d,0)[:2] for u,d in((0,-.3),(L,-.3),(L,24),(0,24))]).difference(_jalan);P0=max(getattr(P0,'geoms',[P0]),key=lambda g:g.area if g.distance(_Pt(F.P(c,3,0)[:2]))<4 else 0)
    print('halaman',sp['t'],round(P0.area),'m2, tumpang tindih jalan/trotoar',round(P0.intersection(_jalan).area,3))
    for t in _cdt(P0).geoms:
        q=list(t.exterior.coords)[:3]
        if not t.exterior.is_ccw:q=q[::-1]
        mb.add('asph',[(*p,.085) for p in q],[(0,1,2)])
    dmax=lambda u:next((q/10 for q in range(60,240) if not P0.contains(_Pt(F.P(u,q/10,0)[:2]))),20)
    # tembok keliling + pilar
    H0=4.6;bc('brick',0,L,-.35,0,0,H0);b_('conc',-.05,L+.05,-.42,.08,H0,H0+.16);b_('conc',0,L,0,.06,.085,.5)
    u=.0
    while u<=L-.5:
        if not c-19.5<u<c+30:b_('brick',u,u+.6,0,.16,.085,H0+.3);b_('conc',u-.06,u+.66,-.42,.24,H0+.3,H0+.46)
        u+=6.1
    for u in(.0,L-.35):
        e=min(dmax(u+.17),12)-.6;bc('cinder',u,u+.35,0,e,0,2.6);b_('conc',u-.05,u+.4,0,e+.05,2.6,2.72)
    # bangunan garasi 3 petak (pusat petak = titik mobil)
    U0,U1=c-18.5,c+18.5;DP=8.4;HB=4.5;HT=6.1
    poly('conc',[(U0,.0),(U1,.0),(U1,DP+.5),(U0,DP+.5)],.115)
    for u in(U0,U1-.45):bc('brick',u,u+.45,0,DP,0,HB)
    b_('cream',U0+.45,U1-.45,0,.05,1.5,HB);b_(tim,U0+.45,U1-.45,0,.12,1.32,1.5);b_('cinder',U0+.45,U1-.45,0,.095,.1,1.32)
    for u in(c-6,c+6):bc('brick',u-.35,u+.35,DP-.75,DP,0,HB);bc('cinder',u-.12,u+.12,.05,2.6,0,2.4);b_(tim,u-.37,u+.37,DP-.77,DP+.02,1.32,1.5)
    bc('brick',U0,U1,DP-.45,DP,HB,HT);b_('brick',U0,U1,-.35,0,H0,HT)
    for u in(U0,U1-.45):b_('brick',u,u+.45,0,DP-.45,HB,HT)
    bc('tar',U0+.45,U1-.45,0,DP-.45,HB+.35,HB+.6);col(U0,U1,-.35,.1,H0,HT);col(U0,U0+.45,0,DP,HB,HT);col(U1-.45,U1,0,DP,HB,HT)
    for q in((U0-.08,U1+.08,DP-.5,DP+.08),(U0-.08,U1+.08,-.42,.05),(U0-.08,U0+.5,.05,DP-.5),(U1-.5,U1+.08,.05,DP-.5)):b_('frame',*q,HT,HT+.14)
    b_(tim,U0+.0,U1-.0,DP,DP+.06,HB,HB+.35);b_('gw',c-9.5,c+9.5,DP,DP+.16,HB+.5,HT-.2)
    text(F,'EASTSIDE AUTO & TIRE' if A else 'HOP OUT',c,(HB+.5+HT-.2)/2,.95,'gk',DP+.16,maxw=17)
    for i in(-1,0,1):
        m=c+i*12;l,q=m-5.6,m+5.6
        b_('shutter',l,q,DP-.62,DP-.5,HB-.75,HB);b_('iron',l,q,DP-.64,DP-.48,HB-.83,HB-.75)
        for g in(l-.02,q-.1):b_('iron',g,g+.12,DP-.62,DP-.46,.1,HB-.7)
        b_(tim,m-.75+(8.05*0),m+.75,DP+.06,DP+.13,HB-.02,HB+1.0) if i else None
        text(F,str(i+2),m if i else m,HB+.17,.42 if not i else .85,'gw',DP+.13 if i else DP+.06)
        # garis petak, panah keluar, noda oli
        for g in(m-3.1,m+3.0):poly('yel',[(g,.9),(g+.12,.9),(g+.12,DP+.3),(g,DP+.3)],.145)
        for g in(1.4,3.4,5.4):poly('wht',[(m-.9,g+DP+.2),(m,g+DP+1.1),(m+.9,g+DP+.2),(m+.9,g+DP+.5),(m,g+DP+1.4),(m-.9,g+DP+.5)][::1],.115) if g+DP+1.6<dmax(m) else None
        for ou,od,rr in((m-.6,3.2,.55),(m+.5,5.6,.38)):poly('tire',[(ou+rr*(1+.2*math.sin(3*t_))*math.cos(t_),od+rr*(1+.15*math.cos(2*t_))*math.sin(t_)) for t_ in[k_*math.tau/12 for k_ in range(12)]],.14)
        # rak alat, meja kerja, lampu
        bc('wood',m-4.9,m-2.3,.08,.85,.95,1.05);b_('iron',m-4.85,m-4.75,.1,.8,.1,.95);b_('iron',m-2.45,m-2.35,.1,.8,.1,.95);b_('red' if i else 'navy',m-4.1,m-3.3,.2,.7,1.05,1.45);b_('iron',m-3.05,m-2.65,.3,.6,1.05,1.3)
        b_('plank',m-4.9,m-2.3,.05,.12,1.65,2.75)
        for t_ in range(6):b_(('chrome','iron','red','chrome','gy','iron')[t_],m-4.7+t_*.4,m-4.58+t_*.4,.12,.17,1.85+(t_%2)*.12,2.5)
        for z in(.55,1.25,1.95):b_('iron',m+2.3,m+4.9,.08,.7,z,z+.06);[b_(('tire','plank','gb','rust')[(t_+i)%4],m+2.45+t_*.62,m+2.9+t_*.62,.18,.6,z+.06,z+.42) for t_ in range(4)]
        for g in(m+2.3,m+4.84):b_('iron',g,g+.06,.08,.7,.1,2.6)
        col(m+2.3,m+4.9,.05,.75,0,2.5)
        for g in(2.4,5.6):b_('iron',m-1.7,m+1.7,g-.16,g+.16,HB+.12,HB+.35);b_('warm',m-1.6,m+1.6,g-.1,g+.1,HB+.06,HB+.12)
    for u in(U0-.1,c-6,c+6,U1+.1):
        for g in(-.75,.75) if u in(c-6,c+6) else (0,):b_('yel',u+g-.11,u+g+.11,DP+.55,DP+.77,.085,1.15);b_('tire',u+g-.13,u+g+.13,DP+.53,DP+.79,.55,.75);col(u+g-.11,u+g+.11,DP+.55,DP+.77,0,1.15)
    for u in(c-14,c+3.5):b_('shutter',u,u+1.7,2.2,3.5,HB+.6,HB+1.7);b_('iron',u+.3,u+1.4,2.4,3.3,HB+1.7,HB+1.76)
    # kantor
    K0,K1=U1+.0,U1+9.2;KD=6.2;KH=4.0
    bc('white',K0,K1,0,KD,0,KH);b_('conc',K0,K1+.05,KD,KD+.06,.085,.5);b_('conc',K1,K1+.05,0,KD,.085,.5);b_(tim,K0,K1+.03,KD,KD+.04,KH-.75,KH-.35);b_(tim,K1,K1+.04,0,KD+.04,KH-.75,KH-.35);b_('frame',K0,K1+.12,-.1,KD+.12,KH,KH+.16);b_('tar',K0+.2,K1-.2,.1,KD-.2,KH+.16,KH+.2)
    Fk=Fr(mb,F.P(0,KD,0)[:2],F.P(1,KD,0)[:2]);Fk.L=L;Fk.door(K0+1,'navy' if A else 'red',1.25);Fk.win(K0+3.2,1.1,4.6,1.7,False,'iron');b_(tim,K0+.6,K1-.4,KD,KD+1.3,3.05,3.17);col(K0+.6,K1-.4,KD,KD+1.3,3.05,3.17)
    text(F,'OPEN',K0+5.5,2.45,.4,'neon',KD+.09)
    Fs=Fr(mb,F.P(K1,KD,0)[:2],F.P(K1,0,0)[:2]);Fs.win(2.2,1.2,1.5,1.5,True)
    b_('shutter',K0+5.6,K0+7.2,1.2,2.4,KH+.2,KH+1.2);b_('iron',K0+5.9,K0+6.9,1.4,2.2,KH+1.2,KH+1.26)
    # pengisian bahan bakar
    M=c-26.5;ZC=5.0
    bc('conc',M-3.6,M+3.6,6.1,7.5,0,.32);[b_('yel',M+g,M+g+.14,6.05,7.55,.28,.345) for g in(-3.62,3.48)]
    for u in(M-2.9,M+2.6):bc('gw',u,u+.32,6.64,6.96,.3,ZC)
    b_('gw',M-5,M+5,3.6,10,ZC,ZC+.75);col(M-5,M+5,3.6,10,ZC,ZC+.75)
    for q in((M-5.05,M+5.05,10,10.06),(M-5.05,M+5.05,3.54,3.6),(M-5.06,M-5,3.54,10.06),(M+5,M+5.06,3.54,10.06)):b_(tim,*q,ZC+.18,ZC+.57)
    for u in(M-3,M,M+3):
        for d in(5,8.6):b_('warm',u-.35,u+.35,d-.35,d+.35,ZC-.05,ZC)
    for u in(M-1.4,M+.7):
        bc('red' if not A else 'navy',u,u+.8,6.5,7.1,.32,1.95);b_('gw',u-.03,u+.83,6.47,7.13,1.95,2.25)
        for s_ in(6.44,7.12):b_('iron',u+.12,u+.68,s_,s_+.04,1.35,1.8);b_('gw',u+.2,u+.6,s_-.02,s_+.06,1.45,1.7)
        b_('iron',u+.82,u+.94,6.7,6.9,1.0,1.5);b_('tire',u+.86,u+.92,6.78,6.84,.6,1.0)
    # lampu sorot, properti, pengaman
    for u in(1.6,L-1.6):
        d=2.2;b_('iron',u-.09,u+.09,d-.09,d+.09,0,8.6);b_('iron',u-1,u+1,d-.06,d+.06,8.5,8.62);[b_('iron',u+g-.3,u+g+.3,d,d+.35,8.15,8.55) or b_('warm',u+g-.25,u+g+.25,d+.35,d+.38,8.2,8.5) for g in(-.65,.65)];col(u-.12,u+.12,d-.12,d+.12,0,8.6)
    for t,u,d,rt in(('tires',U0-1.4,1.2,0),('barrel',U0-1.3,3.0,0),('dumpster',4.6,1.3,0),('pallets',2.4,5.2,.3),('crates',7.8,1.2,.2),('container',L-3.6,4.4,math.pi/2),('tires',K1+1.4,1.2,.5),('crates',K1+1.6,3.6,1.1),('bins',K1+.95,6.0,math.pi/2),('bench',K0+5.6,KD+.75,0),('hydrant',c-20.4,DP+2.2,0),('barrel',L-6.9,1.0,0)):pr(t,u,d,rt,1.2 if t in KECIL else 1)
    for u in(c-21.5,c+22.5):
        if dmax(u)>13.2:pr('barrier',u,12.2,.0,1.2)
    for f0,u0,u1,dd in((F,.8,c-20.4,0),(F,K1+.5,L-.8,0)):
        G['graffiti'](f0,3.6,.95,u0,u1)
    REC.append(('SPN'+sp['t'],mb,'01',(0,0,0),0,1))
KECIL='bench bins dumpster crates pallets tires boxes sofa barrel cart trash news planter busstop hydrant table barrier stall laundry logs'.split()
for sp in D['spawn']:garasi(sp)
