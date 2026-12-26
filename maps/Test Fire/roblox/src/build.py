import json,math,random,struct,sys,os
import numpy as np
SRC=open('../kit/city.py').read();SRC=SRC[:SRC.index('# cahaya\n')].replace("bpy.data.scenes.remove(TS)",'')
SGN=json.load(open('sign.json'));PID=json.load(open('pal.json'));Q=random.Random(77)
OVR='''
REC=[];COLL=[];FLAG=[None]
_b=Fr.b
def _nb(s,k,u0,u1,d0,d1,z0,z1):
    _b(s,k,u0,u1,d0,d1,z0,z1)
    if FLAG[0] and FLAG[0](k,abs(u1-u0),abs(d1-d0),z1-z0):COLL.append((s.P((u0+u1)/2,(d0+d1)/2,(z0+z1)/2),(abs(u1-u0),abs(d1-d0),z1-z0),s.r,0.0,'B'))
Fr.b=_nb
def cbox(f,u0,u1,d0,d1,z0,z1,t='B',tilt=0.0):COLL.append((f.P((u0+u1)/2,(d0+d1)/2,(z0+z1)/2),(abs(u1-u0),abs(d1-d0),z1-z0),f.r,tilt,t))
def cell(f,k,u0,u1,d,z0,z1,x0,y0,x1,y1):
    e=.0015;f.mb.add(k,[f.P(u0,d,z0),f.P(u1,d,z0),f.P(u1,d,z1),f.P(u0,d,z1)],[(0,1,2,3)],[[(x0+e,1-y1+e),(x1-e,1-y1+e),(x1-e,1-y0-e),(x0+e,1-y0-e)]])
def _win(s,u,z,w=1.2,h=1.2,bars=False,fr='frame'):
    if fr=='iron' and w>1.9:i=(2 if Q.random()<.5 else 0)+(1 if bars else 0);x,y=(i%2)*.5,.25+(i//2)*.25;cell(s,'win',u-.05,u+w+.05,.05,z-.05,z+h+.05,x,y,x+.5,y+.25)
    else:i=(2 if bars else 0)+(1 if Q.random()<.4 else 0);cell(s,'win',u-.1,u+w+.1,.05,z-.14,z+h+.1,i*.25,0,i*.25+.25,.25)
Fr.win=_win
DK={'green':0,'wood':1,'navy':2,'red':3,'iron':4}
def _door(s,u,k='green',w=1):i=DK.get(k,5);cell(s,'win',u-.1,u+w+.1,.11,.05,2.4,i*.125,.75,i*.125+.125,1)
Fr.door=_door
def text(f,t,u,z,size,k,d=.06,font='anton',off=0,ext=.02,shear=0,maxw=None,tilt=0):
    m=SGN.get(t)
    if not m or font!='anton':return size
    w=m[4]*size
    if maxw and w>maxw:size*=maxw/w;w=maxw
    h=m[5]*size;cell(f,'sign',u-w/2,u+w/2,d+.03,z-h/2,z+h/2,m[0]/1024,m[1]/1024,m[2]/1024,m[3]/1024);return size
class Dummy:
    def add(s,*a,**k):pass
def _art(kind,o):
    def g(f,u,w,h):
        dm=Fr(Dummy(),f.a,(f.a[0]+f.x[0],f.a[1]+f.x[1]),f.off);dm.L=f.L;fl=FLAG[0];FLAG[0]=None;tx=globals()['text'];globals()['text']=lambda *a,**k:1;o(dm,u,w,h);globals()['text']=tx;FLAG[0]=fl
        c=CH(f.a);n,asp,cnt,nx,cw,ch=kind(c);i=cnt[Q.randrange(len(cnt))];H_=min(h-.35,w/asp,3.3);W_=min(w,H_*asp)
        z0=max(.4,min(1.7-H_/2 if H_<2.4 else .42,h-H_-.1))+(Q.uniform(0,.35) if H_<1.3 else 0);x,y=(i%nx)*cw,(i//nx)*ch;cell(f,n,u-W_/2,u+W_/2,.09,z0,z0+H_,x,y,x+cw,y+ch)
    return g
def CH(a):return (min(3,max(0,int((a[0]+204)/102))),min(3,max(0,int((a[1]+204)/102))))
_h=lambda c,n:(c[0]*2+c[1]*3)%n
T_=lambda i:[q for q in range(32) if q%8 in i]
g_piece=_art(lambda c:('gfP%d'%_h(c,3),2,range(8),2,.5,.25),g_piece);g_throw=_art(lambda c:('gfT%d'%_h(c,3),2,range(8),2,.5,.25),g_throw)
g_hand=_art(lambda c:('gfH%d'%_h(c,2),2,T_((0,1,2,3)),4,.25,.125),g_hand);g_spray=_art(lambda c:('gfH%d'%_h(c,2),2,T_((4,5)),4,.25,.125),g_spray)
g_sym=_art(lambda c:('gfH%d'%_h(c,2),2,T_((6,)),4,.25,.125),g_sym);g_buff=_art(lambda c:('gfH%d'%_h(c,2),2,T_((7,)),4,.25,.125),g_buff)
g_roller=_art(lambda c:('gfX',2,range(4),2,.5,.25),g_roller);g_poster=_art(lambda c:('gfX',2,range(4,8),2,.5,.25),g_poster);g_mural=_art(lambda c:('gfM',2,range(2),1,1,.5),g_mural)
'''
S=SRC
def r(a,b,n=1):
    global S;assert a in S,a[:60];S=S.replace(a,b,n)
r("SHOP=[",OVR+"\nSHOP=[")
r("    def mesh(s,name):","    def mesh(s,name):return s\n    def _old(s,name):")
r("def obj(name,mesh,col,loc=(0,0,0),rot=0,s=1):","def obj(name,mesh,col,loc=(0,0,0),rot=0,s=1):\n    REC.append((name,mesh,col,loc,rot,s));return None\ndef _oldobj(name,mesh,col,loc=(0,0,0),rot=0,s=1):")
# tinggi trotoar diturunkan supaya collider lantai bisa datar
r("D['swalk'],.2)","D['swalk'],.1)");r("(*b_,.2),(*a,.2)]","(*b_,.1),(*a,.1)]")
r("mb.add('dirt',[(-700,-700,-.1),(700,-700,-.1),(700,900,-.1),(-700,900,-.1)],[(0,1,2,3)]);","")
r("text(Fr(Mb(),(x,y)","text(Fr(BBM,(x,y)");r("obj('PLZ_Bundaran'","obj('GRF_Properti',BBM.mesh('b'),'03');obj('PLZ_Bundaran'");r("cnt={}\n","cnt={}\nBBM=Mb()\n")
r("z=.2 if t in('pole'","z=.1 if t in('pole'")
r("for t_ in range(9)],t,3)","for t_ in range(0,9,2)],t,3)")
# collider bangunan
r('y+math.cos(r)*o,.065)','y+math.cos(r)*o,.085)');r('y+a*s+b_*c,.066)','y+a*s+b_*c,.085)');r("1,9.5,.1,.115)","1,9.5,.1,.14)");r("cap(mb,'conc',p,h+.03)","cap(mb,'conc',p,h+.08)")
S=S.replace("    cap(mb,roof,p,h+.02)","    cap(mb,roof,p,h+.02);SHELL.append((p,h));[cbox(f,a,b,-.24,.05,h,h+par) for i,f in enumerate(E) for a,b in ([(0,f.L)] if i not in gaps else [(0,gaps[i][0]),(gaps[i][1],f.L)]) if b-a>.05]",1).replace("def shell(","SHELL=[]\ndef shell(",1)
r("    E=edges(mb,p)\n    for e in E:e.quad(k,0,e.L,0,0,h)","    E=edges(mb,p);SHELL.append((p,h))\n    for e in E:e.quad(k,0,e.L,0,0,h)")
r("cap(mb,'tar',p,h+.1);obj(","cap(mb,'tar',p,h+.1);SHELL.append((p,h));obj(")
r("def walkapt(","def walkapt(mb,E,fi,p,k,fl,clr):\n    FLAG[0]=lambda k,a,b,c:(k=='conc' and a>1 and b>1) or (k=='iron' and c>2)\n    f=E[fi]\n    _walkapt(mb,E,fi,p,k,fl,clr);FLAG[0]=None\n    for q in range(1,fl):\n        u0_,u1_=f.L-5.2,f.L-.2;gp=(u1_-1.25,u1_) if q%2 else (u0_,u0_+1.25)\n        for a_,b_ in((0,gp[0]),(gp[1],f.L)):\n            if b_-a_>.1:cbox(f,a_,b_,1.33,1.38,q*H,q*H+1.05)\ndef _walkapt(")
r("def stairs(","def stairs(f,u0,u1,z0,z1,d0,rail=True):\n    o=FLAG[0];FLAG[0]=None;v=_stairs(f,u0,u1,z0,z1,d0,rail);FLAG[0]=o\n    n=round((z1-z0)/H);w=1.2;g=.1;a,b=u0+1.25,u1-1.25;D1=d0+2*w+g;L=b-a;an=math.atan2(H,L);hy=math.hypot(L,H)\n    for i in range(n):\n        dd=d0+(i%2)*(w+g);z=z0+i*H;sg=1 if i%2==0 else -1;c=f.P((a+b)/2,dd+w/2,z+H/2-.07);COLL.append((c,(hy,w,.14),f.r,sg*an,'B'))\n        for d in(dd+.03,dd+w-.03):COLL.append((f.P((a+b)/2,d,z+H/2+.5),(hy,.06,1.0),f.r,sg*an,'N'))\n        e=(b,u1) if i%2==0 else(u0,a);zt=z+H;cbox(f,e[0],e[1],d0,D1,zt-.14,zt);cbox(f,e[0],e[1],D1-.06,D1,zt,zt+1,'N');q=e[1] if i%2==0 else e[0];cbox(f,q-.03,q+.03,d0,D1,zt,zt+1,'N')\n    return v\ndef _stairs(")
r("            gaps[j]=(u-.45,u+.45);","            gaps[j]=(u-.45,u+.45);cbox(e,u-.33,u+.33,.02,.35,0,h+.9,'T');")
r("    f.b('conc',-w/2,w/2,-h/2,h/2,0,.1)","    f.b('conc',-w/2,w/2,-h/2,h/2,0,.1);FLAG[0]=lambda k,a,b,c:k!='wht'")
r("tag(F,u-6" if "tag(F,u-6" in S else "graffiti(F,3,1,u-9,u-3)","FLAG[0]=None;graffiti(F,3,1,u-9,u-3)")
# properti versi ringan
i=S.index("for q in range(3):\n    @prop(f'palm{q}')");j=S.index("@prop('weeds')");k_=S.index("@prop('pole')")
S=S[:i]+'''
def fcell(mb,pts,x0,y0,x1,y1):
    uv=[(x0,1-y1),(x1,1-y1),(x1,1-y0),(x0,1-y0)];mb.add('fol',pts,[(0,1,2,3)],[uv]);mb.add('fol',pts,[(3,2,1,0)],[uv[::-1]])
for q in range(3):
    @prop(f'palm{q}')
    def _(mb,f):
        h=(12,14,10)[q];b=(.5,-.7,.3)[q];tube(mb,'trunk',[(b*(t/4)**2,0,h*t/4) for t in range(5)],.24,6,.15)
        for i in range(17):
            dead=i>=12;a=i*2.4+Q.uniform(-.2,.2);e=Q.uniform(-1.4,-1) if dead else (1.05-(i/12)*1.35);l=1.9 if dead else Q.uniform(2.7,3.3);p=Vector((b,0,h-(Q.uniform(0,.7) if dead else 0)));sd=Vector((-math.sin(a),math.cos(a),0))*(.42 if dead else .62);x0=.25 if dead else 0
            for j in range(1 if dead else 3):
                n=1 if dead else 3;d=Vector((math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)));nx=p+d*l/n;fcell(mb,[tuple(p-sd),tuple(p+sd),tuple(nx+sd),tuple(nx-sd)],x0,1-(j+1)/n if 0 else 1-(j+1)/n,x0+.25,1-j/n);p=nx;e-=.55
for q in range(2):
    @prop(f'tree{q}')
    def _(mb,f):
        tube(mb,'trunk',[(0,0,0),(.15,0,1.6),(-.1,.1,3.6)],.26,6,.15);tube(mb,'trunk',[(.1,0,1.7),(1,.5,3)],.12,4,.07)
        for x,y,z,r_,n in((0,0,4.6,2.1,9),(1.2,.6,3.9,1.4,6),(-1.1,-.5,4.1,1.5,6)) if q else((0,0,4.2,2.4,11),(.9,-.9,5,1.5,7)):
            for i in range(n):
                d=Vector((Q.gauss(0,1),Q.gauss(0,1),Q.gauss(0,.8))).normalized();c=Vector((x,y,z))+Vector((d.x,d.y,d.z*.7))*r_*.45;u=d.cross(Vector((0,0,1)));u=(u.normalized() if u.length>.1 else Vector((1,0,0)))*r_*.8;w=u.cross(d).normalized()*r_*.7;fcell(mb,[tuple(c-u-w),tuple(c+u-w),tuple(c+u+w),tuple(c-u+w)],.5,0,1,.5)
@prop('weeds')
def _(mb,f):
    for a in(.3,1.9):x,y=.55*math.cos(a),.55*math.sin(a);fcell(mb,[(-x,-y,0),(x,y,0),(x,y,.6),(-x,-y,.6)],.5,.5,1,1)
'''+S[k_:]
i=S.index("def leafball(");j=S.index("\n",S.index("    mb.add(k,v,f)",i))
S=S[:i]+'''def leafball(mb,x,y,z,r,n,k='leaf',s=.3):
    for a in(.2,1.25,2.3):c,s_=r*1.25*math.cos(a),r*1.25*math.sin(a);fcell(mb,[(x-c,y-s_,z-r*.8),(x+c,y+s_,z-r*.8),(x+c,y+s_,z+r),(x-c,y-s_,z+r)],.5,0,1,.5)
'''+S[j+1:]
open('city_rbx.py','w').write(S)
G={'BASE':'/home/claude/mapgen/kit','SGN':SGN,'Q':Q,'__name__':'x'}
import bpy;bpy.ops.wm.read_factory_settings(use_empty=True)
exec(compile(S,'city_rbx.py','exec'),G);print('rep',G['rep'],'graf',sum(G['HN'].values()))
REC,COLL,SHELL,D,PR=G['REC'],G['COLL'],G['SHELL'],G['D'],G['PR'];ST=3
TILE=dict(cream=6.4,pink=6.4,mint=6.4,blue=6.4,ochre=6.4,white=6.4,tan=6.4,brick=3.36,brick2=3.36,cinder=3.2,siding=3.3,siding2=3.3,shingle=3,shutter=1.1,tar=6.4,conc=5,asph=16,lot=16,grass=14)
ALPHA={'bars':.96,'fence':1.92}
def grp(k,prop):
    if k[:2] in('gf',) or k in('win','sign','fol'):return k,None
    if k in ALPHA:return k,ALPHA[k]
    if k.startswith('bg_'):return k,(10.4,12.8)
    if k in TILE and not prop:return k,TILE[k]
    return 'pal',None
def poly2(k,prop,V,F,U,out,xf):
    g,t=grp(k,prop)
    for f,u in zip(F,U):
        p=[xf(V[i]) for i in f]
        if g=='pal':
            i=PID[k];cx,cy=(i%8)/8,(i//8)/8;a=[q[0] for q in u];b=[q[1] for q in u];wa=max(max(a)-min(a),1e-6);wb=max(max(b)-min(b),1e-6)
            u=[(cx+.015+.095*(q[0]-min(a))/wa,1-(cy+.015+.095*(q[1]-min(b))/wb)) for q in u]
        elif isinstance(t,tuple):u=[(q[0]/t[0],q[1]/t[1]) for q in u]
        elif t:u=[(q[0]/t,q[1]/t) for q in u]
        out(g).append((p,u))
def tris(pg):
    # poligon -> segitiga; L pakai earclip
    p,u=pg;n=len(p)
    if n==3:return[(0,1,2)]
    if n==4:return[(0,1,2),(0,2,3)]
    a=np.array(p);nr=np.zeros(3)
    for i in range(n):nr+=np.cross(a[i],a[(i+1)%n])
    ax=int(np.argmax(abs(nr)));q=np.delete(a,ax,1)
    if (nr[ax]<0)!=(ax==1):q=q*np.array([-1,1])
    I=list(range(n));T=[];cr=lambda A,B,C_:(B[0]-A[0])*(C_[1]-A[1])-(B[1]-A[1])*(C_[0]-A[0]);g=0
    while len(I)>3 and g<200:
        g+=1
        for j in range(len(I)):
            i0,i1,i2=I[j-1],I[j],I[(j+1)%len(I)]
            if cr(q[i0],q[i1],q[i2])<=1e-9:continue
            if any(cr(q[i0],q[i1],q[m])>1e-9 and cr(q[i1],q[i2],q[m])>1e-9 and cr(q[i2],q[i0],q[m])>1e-9 for m in I if m not in(i0,i1,i2)):continue
            T.append((i0,i1,i2));I.pop(j);break
        else:break
    T.append(tuple(I[:3]));return T
MESH={}
def put(nm):return lambda g:MESH.setdefault(nm.replace('@',g),(g,[]))[1]
INST=[];ID=lambda p:p
for name,mb,col,loc,rot,s in REC:
    if name.startswith('PRP_'):
        t=name[4:-4]
        if t!='weeds':INST.append((t,loc,rot,s));continue
        c_,s_=math.cos(rot),math.sin(rot);xf=lambda p,l=loc:(l[0]+s*(p[0]*c_-p[1]*s_),l[1]+s*(p[0]*s_+p[1]*c_),l[2]+s*p[2]);ch=G['CH'](loc);nm=f'CK{ch[0]}{ch[1]}_@'
    else:
        xf=ID;pts=[v for V,_,_ in mb.g.values() for v in V[:4]];ch=G['CH'](np.mean(pts,0)) if pts else (0,0);nm=f'CK{ch[0]}{ch[1]}_@'
        if name.startswith('BG_'):nm='BG_@'
        if name.startswith('GND_') or name.startswith('KBL') or name=='GRF_Properti':nm=None
    for k,(V,F,U) in mb.g.items():
        if nm:poly2(k,False,V,F,U,put(nm),xf)
        elif name=='GND_Dasar' or name=='GND_Aspal' or name=='GND_Trotoar' or name.startswith('GND_Taman'):poly2(k,False,V,F,U,put('GND_@'),xf)
        else:
            for f,u in zip(F,U):ch=G['CH'](V[f[0]]);poly2(k,False,V,[f],[u],put(f'CK{ch[0]}{ch[1]}_@'),xf)
used={t for t,*_ in INST}
for t in sorted(used):
    for k,(V,F,U) in PR[t].g.items():poly2(k,True,V,F,U,put(f'PR_{t}_@'),ID)
# pisahkan permukaan searah yang hampir berimpit supaya tidak kedip
from collections import defaultdict
from shapely.geometry import Polygon as PG
def separate(lists,rnd=5,TH=.028,GAP=.036):
    F=[]
    for g,l in lists:
        for i,(p,u) in enumerate(l):
            a=np.array(p,float);nr=np.zeros(3)
            for q in range(len(a)):nr+=np.cross(a[q],a[(q+1)%len(a)])
            L=np.linalg.norm(nr)
            if L<1e-7:continue
            nr/=L
            if nr[2]<-.5:continue
            F.append([l,i,a,nr,L/2,(g,tuple((np.mean(u,0)*8).astype(int)) if g=='pal' else 0)])
    tot=0
    for it in range(rnd):
        B=defaultdict(list);mv=0
        for i,f in enumerate(F):
            q=np.delete(f[2],int(np.argmax(abs(f[3]))),1);lo,hi=q.min(0)//4,q.max(0)//4;k=tuple(np.round(f[3],1)+0.)
            for x in range(int(lo[0]),int(hi[0])+1):
                for y in range(int(lo[1]),int(hi[1])+1):B[k+(x,y)].append((float(f[3]@f[2][0]),i))
        seen=set()
        for l in B.values():
            l.sort()
            for a in range(len(l)):
                for c in range(a+1,len(l)):
                    if l[c][0]-l[a][0]>.15:break
                    i,j=l[a][1],l[c][1];kk=(min(i,j),max(i,j))
                    if kk in seen:continue
                    seen.add(kk);A,C_=F[i],F[j]
                    if A[5]==C_[5] or A[3]@C_[3]<.9995:continue
                    d=float(A[3]@(C_[2].mean(0)-A[2].mean(0)))
                    if abs(d)>=TH:continue
                    m=int(np.argmax(abs(A[3])));p1,p2=PG(np.delete(A[2],m,1)),PG(np.delete(C_[2],m,1))
                    if not(p1.is_valid and p2.is_valid) or p1.intersection(p2).area<.0008:continue
                    if abs(d)<.0015:o=C_ if C_[4]<=A[4] else A;d=0
                    else:o=C_ if d>0 else A
                    o[2]=o[2]+o[3]*(GAP-abs(d));o[0][o[1]]=([tuple(v) for v in o[2]],o[0][o[1]][1]);mv+=1
        tot+=mv
        if not mv:break
    return tot,it+1
cl=defaultdict(list)
for nm,(g,pg) in MESH.items():
    if nm[:2]=='CK':cl[nm[:4]].append((g,pg))
    elif nm[:3]=='PR_':cl['_'.join(nm.split('_')[:2])].append((g,pg))
print('dipisah',{k:v for k,v in ((k,separate(l)) for k,l in cl.items()) if v[0]})
# segitiga + simpul gabungan, satuan stud, sumbu Roblox (x,z,-y)
OUT={};tot=0
for nm,(g,pg) in MESH.items():
    parts=[[]];n=0
    for q in pg:
        T=tris(q)
        if n+len(T)>17500:parts.append([]);n=0
        parts[-1].append((q,T));n+=len(T)
    for i,ps in enumerate(parts):
        P=[];N=[];U=[];I=[]
        for (p,u),T in ps:
            p=[(a[0]*ST,a[2]*ST,-a[1]*ST) for a in p];a=np.array(p);nr=np.zeros(3)
            for t in T:nr+=np.cross(a[t[1]]-a[t[0]],a[t[2]]-a[t[0]])
            l=np.linalg.norm(nr)
            if l<1e-9:continue
            nr/=l;o=len(P);P+=p;N+=[nr]*len(p);U+=[(x,1-y) for x,y in u];I+=[v+o for t in T for v in t]
        if I:OUT[nm+(f'_{i}' if len(parts)>1 else '')]=(g,np.array(P,'<f4'),np.array(N,'<f4'),np.array(U,'<f4'),np.array(I,'<u4'))
cnt={}
for t,*_ in INST:cnt[t]=cnt.get(t,0)+1
def nt(o):return len(o[4])//3
base=sum(nt(o) for k,o in OUT.items() if k[:3]!='PR_');pr=0
for t,c in cnt.items():pr+=c*sum(nt(o) for k,o in OUT.items() if k.startswith(f'PR_{t}_'))
print('mesh',len(OUT),'tri unik',sum(map(nt,OUT.values())),'tri dasar',base,'tri properti',pr,'TOTAL',base+pr,'maks',max((nt(o),k) for k,o in OUT.items()),'inst',len(INST))
def glb(path,items):
    B=bytearray();acc=[];bv=[];ms=[];nd=[]
    def ad(a,tp,ct,tg,mm=False):
        while len(B)%4:B.append(0)
        bv.append(dict(buffer=0,byteOffset=len(B),byteLength=a.nbytes,target=tg));B.extend(a.tobytes());d=dict(bufferView=len(bv)-1,componentType=ct,count=len(a),type=tp)
        if mm:d['min']=[float(v) for v in a.min(0)];d['max']=[float(v) for v in a.max(0)]
        acc.append(d);return len(acc)-1
    for k,(g,P,N,U,I) in items:
        c=(P.min(0)+P.max(0))/2;at=dict(POSITION=ad((P-c).astype('<f4'),'VEC3',5126,34962,True),NORMAL=ad(N,'VEC3',5126,34962),TEXCOORD_0=ad(U,'VEC2',5126,34962));ix=ad(I.astype('<u2') if len(P)<65535 else I,'SCALAR',5123 if len(P)<65535 else 5125,34963)
        ms.append(dict(name=k,primitives=[dict(attributes=at,indices=ix,material=0)]));nd.append(dict(name=k,mesh=len(ms)-1,translation=[float(v) for v in c]))
    while len(B)%4:B.append(0)
    J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nd))))],nodes=nd,meshes=ms,materials=[dict(name='m',pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0))],accessors=acc,bufferViews=bv,buffers=[dict(byteLength=len(B))]),separators=(',',':')).encode();J+=b' '*(-len(J)%4)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x004E4942)+bytes(B));print(path,round(os.path.getsize(path)/1e6,1),'MB',len(items))
os.makedirs('out',exist_ok=True)
it=sorted(OUT.items());packs=[[]];sz=0
for k,o in it:
    b=sum(a.nbytes for a in o[1:])
    if sz+b>15e6 or len(packs[-1])>=140:packs.append([]);sz=0
    packs[-1].append((k,o));sz+=b
for f in os.listdir('out'):os.unlink('out/'+f)
for i,p in enumerate(packs):glb(f'out/kota_{i+1}.glb',p)
import pickle;pickle.dump(dict(OUT=OUT,INST=INST,COLL=COLL,SHELL=SHELL,D=D),open('build.pkl','wb'));print('coll',len(COLL),'shell',len(SHELL),'n spawn obj',[o.name for o in bpy.data.objects if o.name[:5]=='SPAWN'][:3])
pickle.dump({o.name:tuple(o.location) for o in bpy.data.objects if o.name[:4] in('SPAW','CAR_','ZONE')},open('mark.pkl','wb'))
