# denah -> city.json (meter, pusat = bundaran). 1 unit denah = 2 studs = 2/3 m
import json,math,random
from shapely.geometry import *
from shapely.geometry.polygon import orient
from shapely.ops import unary_union,triangulate
from shapely import constrained_delaunay_triangles as cdt
random.seed(21);R=random.uniform
D=json.load(open('map.json'));K=2/3
X=lambda p:((p[0]-340)*K,(340-p[1])*K)
main=[LineString([X(p) for p in l]) for l in D['main']];minor=[LineString([X(p) for p in l]) for l in D['minor']]
plaza=Point(0,0).buffer(44*K,32)
road=unary_union([l.buffer(8) for l in main]+[l.buffer(4.7) for l in minor]+[plaza]).simplify(.06)
swalk=unary_union([l.buffer(10.8) for l in main]+[l.buffer(6.9) for l in minor]+[Point(0,0).buffer(44*K+2.6,32)]).simplify(.06).difference(road)
def tri(g):return [[[round(c,2) for c in p] for p in t.exterior.coords[:3]] for q in getattr(g,'geoms',[g]) if q.geom_type=='Polygon' for t in cdt(q).geoms]
def rings(g):return [[[round(a,2),round(b,2)] for a,b in r.coords[:-1]] for q in getattr(g,'geoms',[g]) for o in[orient(q)] for r in[o.exterior,*o.interiors]]
parks=[Polygon([]) for _ in D['parks']]
parks=[unary_union([Polygon([X(a) for a in t]).buffer(.01) for t in p]).simplify(.1).difference(unary_union([road,swalk]).buffer(.3)) for p in D['parks']]
B=[]
def front(P,rd):
    c=list(P.exterior.coords);best=None
    for i in range(len(c)-1):
        L=math.dist(c[i],c[i+1])
        if L<4:continue
        mx,my=(c[i][0]+c[i+1][0])/2,(c[i][1]+c[i+1][1])/2;ox,oy=(c[i+1][1]-c[i][1])/L,-(c[i+1][0]-c[i][0])/L
        d=min(rd.distance(Point(mx+ox*q,my+oy*q))-0 for q in(1,)) ;s=d-min(L,14)*.35
        if best is None or s<best[0]:best=(s,i)
    return best[1] if best else 0
polys=[(k,orient(Polygon([X(p) for p in w]))) for k in('cl','roof','out') for w in D[k]]
allb=unary_union([p for _,p in polys])
for k,P in polys:
    if P.area<28 and k!='out':continue
    P=P.simplify(.25);P=orient(P);c=[[round(a,2),round(b,2)] for a,b in P.exterior.coords[:-1]];i=front(P,road)
    others=allb.difference(P.buffer(.3));cl=[]
    for j in range(len(c)):
        a,b=c[j],c[(j+1)%len(c)];L=math.dist(a,b) or 1;o=((b[1]-a[1])/L,-(b[0]-a[0])/L)
        q=Polygon([a,b,(b[0]+o[0]*9,b[1]+o[1]*9),(a[0]+o[0]*9,a[1]+o[1]*9)]).buffer(-.2);cl.append(round(min(9,Polygon([a,b,b]).buffer(0).distance(others) if 0 else (LineString([a,b]).distance(others.intersection(q)) if others.intersects(q) else 9)),1))
    B.append(dict(k=k,p=c,f=i,cl=cl,rd=round(P.distance(road),1),ar=round(P.area)))
pr=[];occ=[]
spA=Polygon([X(p) for p in((44,316),(74,316),(74,428),(44,428))]);spB=Polygon([X(p) for p in((610,252),(636,252),(636,364),(610,364))])
bz=unary_union([spA.buffer(3).union(LineString([spA.centroid,X((84,372))]).buffer(14)),spB.buffer(3).union(LineString([spB.centroid,X((596,308))]).buffer(14))])
def put(t,x,y,r,rad,s=1,rgap=.35,bgap=.3,ok=None):
    P=Point(x,y)
    if road.distance(P)<rgap+min(rad,.5) or allb.distance(P)<rad+bgap or bz.contains(P):return False
    if any((x-a)**2+(y-b)**2<(rad+c)**2 for a,b,c in occ):return False
    occ.append((x,y,rad));pr.append([t,round(x,2),round(y,2),round(r,3),round(s,2)]);return True
wires=[]
def walk(l,step,off,start=4):
    d=start
    while d<l.length-2:
        a=l.interpolate(d);b=l.interpolate(d+.5);r=math.atan2(b.y-a.y,b.x-a.x);n=(-math.sin(r),math.cos(r));yield a.x+n[0]*off,a.y+n[1]*off,r,d;d+=step
nodes=[X(p) for p in((330,134),(350,548),(84,372),(596,308))]
for n in nodes[:2]:
    for l in main:
        if l.distance(Point(n))<1:
            for off in(-9.3,9.3):
                e=l.project(Point(n));dd=e+17 if e<l.length/2 else e-17;a=l.interpolate(dd);b=l.interpolate(dd+.5);r=math.atan2(b.y-a.y,b.x-a.x)
                if off*(1 if e<l.length/2 else -1)>0:put('traffic',a.x-math.sin(r)*off,a.y+math.cos(r)*off,r+(math.pi if off>0 else 0),.4)
for li,l in enumerate(main+minor):
    w=8 if li<len(main) else 4.7;side=1 if li%2 else -1;prev=None
    for x,y,r,d in walk(l,27 if w==8 else 24,side*(w+.75)):
        if put('pole',x,y,r,.35):
            if prev and math.dist(prev,(x,y))<31:wires.append([*[round(v,2) for v in prev],round(prev_r,3),round(x,2),round(y,2),round(r,3)])
            prev=(x,y);prev_r=r
        else:prev=None
    for x,y,r,d in walk(l,30,-side*(w+.6),14):put('lamp',x,y,r+(0 if -side>0 else math.pi),.3)
for l in main:
    for s in(-1,1):
        for x,y,r,d in walk(l,13,s*9,8):
            if random.random()<.55:put('palm%d'%random.randrange(3),x,y,R(0,6),.5,R(.85,1.2))
for l in main:
    for s in(-1,1):
        for x,y,r,d in walk(l,11,s*10.1,6):
            if random.random()<.62:put(random.choice(['bench','bins','hydrant','news','trash','bins','planter','bench']),x,y,r+(0 if s<0 else math.pi),.9)
        for x,y,r,d in walk(l,83,s*9.8,37):put('busstop',x,y,r+(0 if s<0 else math.pi),2)
for l in minor:
    for s in(-1,1):
        for x,y,r,d in walk(l,12,s*6.3,7):
            if random.random()<.4:put(random.choice(['bins','trash','hydrant','trash','crates']),x,y,r+(0 if s<0 else math.pi),.6)
# sepanjang tembok gedung
for b in B:
    if b['k']=='out':continue
    c=b['p']
    for j in range(len(c)):
        if j==b['f']:continue
        a,q=c[j],c[(j+1)%len(c)];L=math.dist(a,q)
        if L<5:continue
        r=math.atan2(q[1]-a[1],q[0]-a[0])
        for u in range(2,int(L)-1,4):
            if random.random()<.45:
                t=random.choice(['dumpster','pallets','tires','crates','trash','sofa','barrel','cart','weeds','weeds','boxes']);e={'dumpster':1.05,'sofa':.9}.get(t,.8);g=e+.15
                P=(a[0]+math.cos(r)*u+math.sin(r)*g,a[1]+math.sin(r)*u-math.cos(r)*g);put(t,*P,r,e,bgap=-.1)
pk=[]
for i,p in enumerate(sorted(parks,key=lambda p:-p.area)):
    c=p.representative_point() if not p.contains(p.centroid) else p.centroid
    t=['court','skate','picnic','playground'][i];rad={'court':14,'skate':11,'picnic':6,'playground':7}[t];r=p.minimum_rotated_rectangle;e=list(r.exterior.coords);k=0 if math.dist(e[0],e[1])>math.dist(e[1],e[2]) else 1;rot=math.atan2(e[k+1][1]-e[k][1],e[k+1][0]-e[k][0])
    put(t,c.x,c.y,rot,rad);x0,y0,x1,y1=p.bounds
    for _ in range(900):
        x,y=R(x0,x1),R(y0,y1)
        if p.buffer(-1.5).contains(Point(x,y)):
            t=random.choices(['tree0','tree1','palm0','palm1','table','weeds','weeds','bench','logs'],[7,7,3,3,1.2,14,14,1.5,.8])[0];put(t,x,y,R(0,6.28),{'tr':2.9,'pa':2,'we':1}.get(t[:2],1.6),R(.8,1.25))
bl=[b for b in B if b['k']!='out']
for i in range(8):
    t=math.tau*(i+.5)/8;pr.append([('palm%d'%(i%3)),round(12.6*math.cos(t),2),round(12.6*math.sin(t),2),t,.9]);t+=.39;pr.append(['bench',round(8.6*math.cos(t),2),round(8.6*math.sin(t),2),t-math.pi/2,1])
# lahan kosong: pohon kecil, semak, tumpukan
land=box(*X((44,636)),*X((636,44))).difference(unary_union([road,swalk,allb.buffer(1.6)]+parks+[bz]))
x0,y0,x1,y1=land.bounds
for _ in range(2600):
    x,y=R(x0,x1),R(y0,y1)
    if land.contains(Point(x,y)):
        t=random.choices(['weeds','tree0','tree1','palm2','crates','container','barrier','pallets','stall','billboard','laundry'],[22,3,3,2,2,2.5,4,2,2.5,.7,1.5])[0]
        rad={'tree0':2.6,'tree1':2.6,'container':3.4,'stall':1.9,'billboard':3,'laundry':2.4,'barrier':1.3}.get(t,1);put(t,x,y,R(0,6.28),rad,1 if t[:2]!='tr' else R(.7,1),bgap=.2)
for p in pr:
    if p[0][:4] not in('palm','benc') and road.distance(Point(p[1],p[2]))<.05 and math.hypot(p[1],p[2])>20:print('DI JALAN',p)
lines=[]
for l in main:
    s=[]
    for x,y,r,d in walk(l,1.5,0,.5):
        if math.hypot(x,y)>44*K+4 and all(math.dist((x,y),n)>13 for n in nodes):s.append([round(x,2),round(y,2),round(r,3)])
        elif len(s)>2:lines.append(s);s=[]
        else:s=[]
    if len(s)>2:lines.append(s)
cross=[]
for n in nodes[:2]+[(0,0)]:
    for l in main:
        if l.distance(Point(n))<1:
            for e in [l.project(Point(n))]:
                q=14.5 if n!=(0,0) else 44*K+3.2
                for dd in(e+q,e-q):
                    if 3<dd<l.length-3:a=l.interpolate(dd);b=l.interpolate(dd+.5);cross.append([round(a.x,2),round(a.y,2),round(math.atan2(b.y-a.y,b.x-a.x),3)])
sp=[dict(t=t,x=round(g.centroid.x,2),y=round(g.centroid.y,2),w=round(g.bounds[2]-g.bounds[0],2),h=round(g.bounds[3]-g.bounds[1],2),s=s) for t,g,s in(('A',spA,1),('B',spB,-1))]
zones=[[0,0]]+[list(X(p)) for p in((220,220),(460,220),(220,460),(460,460))]
json.dump(dict(road=tri(road),swalk=tri(swalk),curb=rings(swalk),parks=[tri(p) for p in parks],b=B,props=pr,wires=wires,lines=lines,cross=cross,spawn=sp,zones=zones),open('kit/city.json','w'),separators=(',',':'))
from collections import Counter
print(len(B),Counter(p[0] for p in pr),len(wires),Counter(len(b['p']) for b in B),sorted(b['ar'] for b in B if b['k']!='out')[::12])
