# kirim hanya mesh yang berubah + data garasi
import pickle,numpy as np,json,struct,os,subprocess,re
b=pickle.load(open('build.pkl','rb'));a=pickle.load(open('build_v4.pkl','rb'))['OUT'];O=b['OUT']
same=lambda x,y:all(p.shape==q.shape and np.allclose(p,q,atol=1e-4) for p,q in zip(x[1:],y[1:]))
ch=sorted(k for k in O if k not in a or not same(a[k],O[k]))
s=open('build.py').read();i=s.index("def glb(path,items):");j=s.index("os.makedirs('out'",i);exec("import math\n"+s[i:j])
glb('out/garasi_b.glb',[(k,O[k]) for k in ch])
P=O[ch[0]][1];print('jangkar',ch[0],((P.max(0)+P.min(0))/2).round(5).tolist(),len(ch))
