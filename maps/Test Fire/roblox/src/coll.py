import pickle,math,numpy as np
from xml.sax.saxutils import escape
b=pickle.load(open('build.pkl','rb'));mk=pickle.load(open('mark.pkl','rb'));X=[];n=[0]
def mat(r,t=0,rx=None):
    c,s=math.cos(r),math.sin(r);Ry=np.array([[c,0,s],[0,1,0],[-s,0,c]]);c,s=math.cos(t),math.sin(t);return Ry@np.array([[c,-s,0],[s,c,0],[0,0,1]])
def part(name,pos,size,Rm,coll=True,query=True,cls='Part',shape=1,vis=1,mat_=256):
    n[0]+=1;p=(pos[0]*3,pos[2]*3,-pos[1]*3) if len(pos)==3 else pos[1:];f=lambda v:f'{v:.4f}'.rstrip('0').rstrip('.')
    cf=''.join(f'<{k}>{f(v)}</{k}>' for k,v in zip(('X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'),[*p,*Rm.ravel()]))
    B=lambda k,v:f'<bool name="{k}">{"true" if v else "false"}</bool>'
    return f'<Item class="{cls}" referent="R{n[0]}"><Properties><string name="Name">{escape(name)}</string>{B("Anchored",1)}{B("CanCollide",coll)}{B("CanQuery",query)}{B("CanTouch",0)}{B("CastShadow",0)}<CoordinateFrame name="CFrame">{cf}</CoordinateFrame><Vector3 name="size"><X>{f(max(.05,size[0]))}</X><Y>{f(max(.05,size[1]))}</Y><Z>{f(max(.05,size[2]))}</Z></Vector3><float name="Transparency">{vis}</float><token name="Material">{mat_}</token>'+(f'<token name="shape">{shape}</token>' if cls=='Part' else '')+'</Properties></Item>'
def fold(name,items):n[0]+=1;return f'<Item class="Folder" referent="R{n[0]}"><Properties><string name="Name">{name}</string></Properties>'+''.join(items)+'</Item>'
col=[];I3=np.eye(3)
bx=lambda nm,c,s,r,t=0,q=True,cls='Part':col.append(part(nm,c,(s[0]*3,s[2]*3,s[1]*3),mat(r,t),True,q,cls))
def rects(p):
    a=max(range(len(p)),key=lambda i:math.dist(p[i],p[(i+1)%len(p)]));q=p[(a+1)%len(p)];r=math.atan2(q[1]-p[a][1],q[0]-p[a][0]);c,s=math.cos(r),math.sin(r);L=[(x*c+y*s,-x*s+y*c) for x,y in p];x0,x1=min(u for u,_ in L),max(u for u,_ in L);y0,y1=min(v for _,v in L),max(v for _,v in L);R_=[(x0,x1,y0,y1)]
    if len(L)==6:
        cr=[(L[i][0]-L[i-1][0])*(L[(i+1)%6][1]-L[i][1])-(L[i][1]-L[i-1][1])*(L[(i+1)%6][0]-L[i][0]) for i in range(6)];k=min(range(6),key=lambda i:cr[i]);rx,ry=L[k]
        cor=max(((x,y) for x in(x0,x1) for y in(y0,y1)),key=lambda z:min(math.dist(z,l) for l in L));lo=(y0,ry) if cor[1]==y1 else(ry,y1);hi=(ry,y1) if cor[1]==y1 else(y0,ry);R_=[(x0,x1,*lo),((x0,rx) if cor[0]==x1 else(rx,x1))+hi]
    return[(((a+b_)/2*c-(d+e)/2*s,(a+b_)/2*s+(d+e)/2*c),(b_-a,e-d),r) for a,b_,d,e in R_]
for p,h in b['SHELL']:
    for (x,y),(w,d),r in rects(p):bx('Gedung',(x,y,h/2),(w,d,h),r)
for c,s,r,t,k in b['COLL']:bx({'B':'Struktur','N':'Pagar','T':'Tangga'}[k],c,s,r,t,k!='N','TrussPart' if k=='T' else 'Part')
PC=dict(pole=[(0,0,5,.34,.34,10)],lamp=[(0,0,3.8,.24,.24,7.6)],traffic=[(0,0,3,.26,.26,6)],hydrant=[(0,0,.4,.36,.36,.8)],bins=[(0,0,.55,1.5,.7,1.1)],dumpster=[(0,0,.7,2.08,1.28,1.4)],crates=[(-.25,0,.35,.7,.7,.7),(.45,0,.3,.6,.6,.6),(-.12,0,1,.65,.6,.6)],pallets=[(0,0,.45,1.2,1,.9)],tires=[(0,0,.5,.66,.66,1),(.68,.1,.3,.66,.66,.6)],boxes=[(0,0,.25,1.1,.6,.5)],sofa=[(0,.0,.28,2.1,.84,.55),(0,.3,.65,2.1,.22,.5)],barrel=[(0,0,.45,.6,.6,.9)],bench=[(0,-.03,.24,1.8,.4,.47)],news=[(0,0,.55,1.5,.4,1.05)],planter=[(0,0,.3,1.8,.9,.6)],busstop=[(0,-.6,1.3,3.4,.1,2.3),(-.3,-.3,.24,2,.4,.48),(0,0,2.56,3.7,1.5,.12)],table=[(0,0,.38,1.8,.8,.76)],logs=[(0,0,.45,2.6,.9,.9)],container=[(0,0,1.35,6,2.5,2.5)],barrier=[(0,0,.48,2.4,.4,.95)],stall=[(0,.05,.53,2.8,1.1,1.07)],billboard=[(-2.2,0,3,.24,.24,6),(2.2,0,3,.24,.24,6)],
court=[(0,0,.07,22,13,.14)]+[(s*10.9,0,1.8,.16,.16,3.6) for s in(-1,1)]+[(u,v,1.5,9.6,.06,3) for u in(-6.8,6.8) for v in(-7.2,7.2)],skate=[(0,0,.07,17,11,.14),(0,0,.4,3.2,1.2,.5),(-8.8,0,1.07,.8,8,2.14),(8.8,0,1.07,.8,8,2.14)]+[(0,s*5.45,1.45,14,.3,2.9) for s in(-1,1)],picnic=[(0,0,.08,7,5.2,.16),(-1.6,0,.5,1.8,.8,.92),(1.6,0,.5,1.8,.8,.92)]+[(x,y,1.4,.24,.24,2.6) for x in(-3.1,3.1) for y in(-2.2,2.2)],playground=[(0,0,.06,10,7,.12),(2.7,0,1.44,1.5,1.5,.08)],tree0=[(0,0,1.8,.5,.5,3.6)],tree1=[(0,0,1.8,.5,.5,3.6)],palm0=[(.1,0,4,.45,.45,8)],palm1=[(-.1,0,4,.45,.45,8)],palm2=[(.1,0,4,.45,.45,8)])
inst=[]
for t,(x,y,z),r,s in b['INST']:
    inst.append(part(t,(x,y,z),(s,1,1),mat(r),False,False))
    for a,c,h,u,v,w in PC.get(t,[]):cs,sn=math.cos(r),math.sin(r);bx('Prop_'+t,(x+s*(a*cs-c*sn),y+s*(a*sn+c*cs),z+s*h),(u*s,v*s,w*s),r)
for s in b['D']['props']:
    if s[0]=='skate':
        for q in(-1,1):cs,sn=math.cos(s[3]),math.sin(s[3]);a=q*7.1;bx('Ramp',(s[1]+a*cs,s[2]+a*sn,1.0),(3.3,8,.15),s[3],q*.62)
def cyl(r,z0,z1):col.append(part('Bundaran',(0,0,(z0+z1)/2),((z1-z0)*3,r*6,r*6),np.array([[0,-1,0],[1,0,0],[0,0,1.]]),shape=2))
cyl(16.3,0,.42);cyl(6,0,1.15);bx('Tugu',(0,0,4),(2.4,2.4,8),0)
for i in range(4):t=i*math.pi/2+.4;bx('Tembok',(13.8*math.cos(t),13.8*math.sin(t),.95),(3.6,.4,1.1),t+math.pi/2)
bx('Lantai',(0,0,.07-.7),(430,430,1.4),0)
for a,c,u,v in((0,204,410,1),(0,-204,410,1),(204,0,1,410),(-204,0,1,410)):bx('Batas_Map',(a,c,15),(u,v,40),0)
slot=[]
for k,(g,P,*_) in b['OUT'].items():
    lo,hi=P.min(0),P.max(0);c=(lo+hi)/2;slot.append(part(k,('w',*c.tolist()),(hi-lo).tolist(),I3,False,False))
mark=[part(k,('w',v[0],v[2],-v[1]),(4,1,4),I3,False,False) for k,v in mk.items()]
x='<roblox version="4">'+f'<Item class="Model" referent="RM"><Properties><string name="Name">Versus5_Data</string></Properties>'+fold('Kolider',col)+fold('Slot',slot)+fold('Inst',inst)+fold('Penanda',mark)+'</Item></roblox>'
open('out/data.rbxmx','w').write(x);print('kolider',len(col),'slot',len(slot),'inst',len(inst),'mark',len(mark),len(x)/1e6,'MB')
