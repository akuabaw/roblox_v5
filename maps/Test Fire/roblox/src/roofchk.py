import pickle,math,numpy as np
b=pickle.load(open('build.pkl','rb'))
S=[c for c in b['COLL'] if abs(c[3])>.05 and c[4]=='B' and abs(c[1][2]-.35)<.02];P=[]
for k,(g,V,N,U,I) in b['OUT'].items():
    if g=='shingle' and k[:2]=='CK':
        for t in I.reshape(-1,3):
            if .5<N[t[0]][1]<.999:P.append(V[t].mean(0)/3)
ok=0;w=0
for x,y,z in P:
    p=np.array([x,-z,y]);best=9
    for c,s,r,t,_ in S:
        d=p-np.array(c);cr,sr=math.cos(r),math.sin(r);u=d[0]*cr+d[1]*sr;v=-d[0]*sr+d[1]*cr;a=u*math.cos(t)+d[2]*math.sin(t);n=-u*math.sin(t)+d[2]*math.cos(t)
        if abs(a)<=s[0]/2+.05 and abs(v)<=s[1]/2+.05:best=min(best,abs(n-s[2]/2))
    ok+=best<.15;w=max(w,best)
print('muka atap',len(P),'cocok',ok,'selisih maks',round(w*3,2),'stud')
