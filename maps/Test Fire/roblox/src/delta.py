# kirim hanya mesh yang berubah + data garasi
import pickle,numpy as np,json,struct,os,subprocess,re
b=pickle.load(open('build.pkl','rb'));a=pickle.load(open('build_v3.pkl','rb'))['OUT'];O=b['OUT']
same=lambda x,y:all(p.shape==q.shape and np.allclose(p,q,atol=1e-4) for p,q in zip(x[1:],y[1:]))
ch=sorted(k for k in O if k not in a or not same(a[k],O[k]))
s=open('build.py').read();i=s.index("def glb(path,items):");j=s.index("os.makedirs('out'",i);exec("import math\n"+s[i:j])
glb('out/garasi.glb',[(k,O[k]) for k in ch])
P=O[ch[0]][1];print('jangkar',ch[0],((P.max(0)+P.min(0))/2).round(5).tolist(),len(ch))
# data: collider garasi + properti garasi
D=dict(b);D['SHELL']=[];D['COLL']=b['COLL'][b['NCOL']:];D['INST']=b['GINST'];D['D']=dict(b['D'],props=[]);D['OUT']={}
os.rename('build.pkl','build_full.pkl')
try:
    pickle.dump(D,open('build.pkl','wb'));subprocess.run(['python3','coll.py'],check=True);subprocess.run(['python3','colglb.py'],check=True)
    r=open('rbxm.py').read().replace("S='\\n'.join(R)","R=[q for q in R if not q.startswith(('MB','CY')) and q.split(' ')[1] not in('Tugu','Tembok','Lantai','Batas_Map')];S='\\n'.join(R)").replace("out/data.rbxm","out/garasi.rbxm").replace("V5_Data2","V5_DataG").replace("print(len(R),N,len(o),R[258])","print('baris',len(R),N,len(o),R[0])");exec(r)
finally:os.replace('build_full.pkl','build.pkl')
v=pickle.load(open('build_v3.pkl','rb'));n=0
for c,sz,r_,t,k in v['COLL']:
    X,Z=c[0]*3,-c[1]*3
    if (-593<X<-531 and -49<Z<177) or (539<X<593 and -177<Z<49):n+=1
print('collider garasi lama',n)
