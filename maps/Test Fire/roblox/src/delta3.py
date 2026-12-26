# paket rumah: mesh berubah + tekstur baru + selisih data (hapus/tambah)
import pickle,numpy as np,json,struct,os,subprocess,io
from collections import Counter
b=pickle.load(open('build.pkl','rb'));a5=pickle.load(open('build_v5.pkl','rb'));a=a5['OUT'];O=b['OUT']
same=lambda x,y:all(p.shape==q.shape and np.allclose(p,q,atol=1e-4) for p,q in zip(x[1:],y[1:]))
ch=sorted(k for k in O if k not in a or not same(a[k],O[k]));gone=sorted(k for k in a if k not in O)
s=open('build.py').read();i=s.index("def glb(path,items):");j=s.index("os.makedirs('out'",i);exec("import math\n"+s[i:j])
h=(len(ch)+1)//2;glb('out/rumah_1.glb',[(k,O[k]) for k in ch[:h]]);glb('out/rumah_2.glb',[(k,O[k]) for k in [ch[0]]+ch[h:]])
P=O[ch[0]][1];print('jangkar',ch[0],((P.max(0)+P.min(0))/2).round(5).tolist(),'berubah',len(ch),'hilang',gone,'tri',sum(len(O[k][4])//3 for k in ch))
def rows(f):
    os.system(f'cp {f} _t.pkl');os.rename('build.pkl','_full.pkl');os.rename('_t.pkl','build.pkl')
    try:
        subprocess.run(['python3','coll.py'],check=True);subprocess.run(['python3','colglb.py'],check=True);r=open('rbxm.py').read();G={};exec(r[:r.index("S='\\n'.join(R)")],G);return Counter(G['R'])
    finally:os.replace('_full.pkl','build.pkl')
o=rows('build_v5.pkl');n=rows('build.pkl');D=['-'+k for k in (o-n).elements()];A=['+'+k for k in (n-o).elements()]
print('hapus',Counter(q.split(' ')[1] for q in D).most_common(20));print('tambah',Counter(q.split(' ')[1] for q in A).most_common(20))
r=open('rbxm.py').read();r=r[r.index("S='\\n'.join(R)"):].replace("out/data.rbxm","out/rumah.rbxm").replace("V5_Data2","V5_DataR").replace(",R[258])",")");exec("import struct\nf=None\nR=D+A\n"+r,dict(D=D,A=A))
# tekstur: satu kubus per tekstur dengan warna+normal+kekasaran
s=open('nrm3.py').read();s=s[s.index("names=list(H)"):];s=s.replace("names=list(H)","names=['hs','tile','shg','sdb','sdy','sdw']").replace("c=img(","w=img(f'tex/{n}.png',n+'_c');c=img(",1).replace("pbrMetallicRoughness=dict(","pbrMetallicRoughness=dict(baseColorTexture=dict(index=w),").replace("out/normal_v3.glb","out/rumah_tex.glb");s=s[:s.index("o=Image.new")]
from PIL import Image
exec(s)
