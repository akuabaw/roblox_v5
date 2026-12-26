import pickle,numpy as np,math
from collections import defaultdict
b=pickle.load(open('build.pkl','rb'));W=('cream','pink','mint','blue','ochre','white','tan','brick','brick2','cinder','siding','siding2')
# tepi tegak tembok: tiap sudut gedung harus dipakai >=2 muka di titik yang sama persis
pt=defaultdict(int)
for k,(g,P,N,U,I) in b['OUT'].items():
    if k[:2]=='CK' and (g in W):
        for p,n in zip(P,N):
            if abs(n[1])<.1:pt[tuple(np.round(p[[0,2]]*50).astype(int))]+=1
miss=0;tot=0;mx=0
for i,(poly,h) in enumerate(b['SHELL']):
    if b['D']['b'][i]['k']=='out':continue
    for x,y in poly:
        tot+=1;c=(round(x*3*50),round(-y*3*50));n=max(pt.get((c[0]+a,c[1]+d),0) for a in(-1,0,1) for d in(-1,0,1))
        if n<2:miss+=1
print('sudut dicek',tot,'yang tidak rapat',miss)
