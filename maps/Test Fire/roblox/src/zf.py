# cari permukaan searah yang hampir berimpit (penyebab kedip)
import pickle,numpy as np,math
from collections import defaultdict,Counter
from shapely.geometry import Polygon
b=pickle.load(open('build.pkl','rb'));TH=.075
def scan(items):
    B=defaultdict(list);F=[]
    for k,(g,P,N,U,I) in items:
        T=I.reshape(-1,3)
        for t in T:
            p=P[t];n=N[t[0]];F.append((k,g,p,n,tuple((U[t].mean(0)*8).astype(int)) if g=='pal' else 0))
    for i,(k,g,p,n,u) in enumerate(F):
        d=float(n@p[0]);c=p.mean(0)
        a=int(np.argmax(abs(n)));q=np.delete(p,a,1);lo,hi=q.min(0)//12,q.max(0)//12
        if (hi-lo).max()>14 and g not in('asph','lot','conc','grass'):pass
        key=tuple(np.round(n,1)+0.)
        if (hi[0]-lo[0]+1)*(hi[1]-lo[1]+1)>4000:continue
        for x in range(int(lo[0]),int(hi[0])+1):
            for y in range(int(lo[1]),int(hi[1])+1):B[(key,x,y)].append((d,i))
    seen=set();out=Counter();ex={}
    for key,l in B.items():
        l.sort()
        for a in range(len(l)):
            for c in range(a+1,len(l)):
                if l[c][0]-l[a][0]>TH+.3:break
                i,j=l[a][1],l[c][1]
                if (i,j) in seen:continue
                seen.add((i,j));A,Bf=F[i],F[j]
                if A[1]==Bf[1] and A[4]==Bf[4]:continue
                if A[3][1]<-.5 or A[3]@Bf[3]<.9995 or abs(A[3]@(A[2][0]-Bf[2].mean(0)))>TH:continue
                m=int(np.argmax(abs(A[3])));p1,p2=Polygon(np.delete(A[2],m,1)),Polygon(np.delete(Bf[2],m,1))
                if not p1.is_valid or not p2.is_valid:continue
                ar=p1.intersection(p2).area
                if ar>.05:kk=tuple(sorted((f'{A[1]}{A[4] or ""}',f'{Bf[1]}{Bf[4] or ""}')));out[kk]+=1;ex.setdefault(kk,(round(ar,2),A[3].round(1).tolist(),A[2].mean(0).round(1).tolist(),A[0]))
    return out,ex
cells=defaultdict(list)
for k,o in b['OUT'].items():
    if k[:2]=='CK':cells[k[:4]].append((k,o))
tot=Counter();E={}
gn=[(k,o) for k,o in b['OUT'].items() if k[:3]=='GND']
for c in cells.values():
    o,e=scan(c);tot+=o
    for k,v in e.items():E.setdefault(k,v)
pr=defaultdict(list)
for k,o in b['OUT'].items():
    if k[:3]=='PR_':pr[k.split('_')[1]].append((k,o))
for t,c in pr.items():
    o,e=scan(c)
    for k,v in o.items():tot[(t,)+k]+=v;E[(t,)+k]=e[k]
o,e=scan([(k,o) for k,o in b['OUT'].items() if k[:2]=='BG']);tot+=o;E|=e
for k,v in tot.most_common(40):print(v,k,E.get(k))
