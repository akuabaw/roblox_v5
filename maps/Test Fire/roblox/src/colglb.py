# collider, titik properti, penanda -> node kubus di glb (nama menyimpan jenisnya)
import re,json,struct,numpy as np,pickle
x=open('out/data.rbxmx').read()
N=[]
for fo,pre in(('Kolider','C'),('Inst','I'),('Penanda','M')):
    s=x[x.index(f'<string name="Name">{fo}</string>'):];s=s[:s.index('<Item class="Folder"',10)] if '<Item class="Folder"' in s[10:] else s
    for m in re.finditer(r'<Item class="(Part|TrussPart)"[^>]*><Properties><string name="Name">([^<]*)</string>.*?</Item>',s):
        b=m[0];v=[float(t) for t in re.findall(r'<(?:X|Y|Z|R\d\d)>([^<]*)<',b)];p=v[:3];M=np.array(v[3:12]).reshape(3,3);sz=v[12:15];q=0
        nm=m[2];cyl='<token name="shape">2' in b
        N.append((pre,m[1],nm,p,M,sz,cyl,'<bool name="CanQuery">false' in b))
def quat(m):
    t=np.trace(m)
    if t>0:s=.5/np.sqrt(t+1);q=((m[2,1]-m[1,2])*s,(m[0,2]-m[2,0])*s,(m[1,0]-m[0,1])*s,.25/s)
    else:
        i=int(np.argmax(np.diag(m)));j,k=(i+1)%3,(i+2)%3;s=2*np.sqrt(max(1e-12,1+m[i,i]-m[j,j]-m[k,k]));q=[0]*4;q[i]=.25*s;q[j]=(m[j,i]+m[i,j])/s;q[k]=(m[k,i]+m[i,k])/s;q[3]=(m[k,j]-m[j,k])/s
    q=np.array(q);return (q/np.linalg.norm(q)).round(6).tolist()
v=[];nr=[];ix=[]
for a in range(3):
    for s in(-1,1):
        n=np.zeros(3);n[a]=s;u=np.zeros(3);u[(a+1)%3]=1;w=np.cross(n,u);o=len(v)
        for p,q in((-1,-1),(1,-1),(1,1),(-1,1)):v.append((n+u*p+w*q)/2);nr.append(n)
        ix+=[o,o+1,o+2,o,o+2,o+3]
B=np.array(v,'<f4').tobytes()+np.array(nr,'<f4').tobytes()+np.array(ix,'<u2').tobytes();B+=b'\0'*(-len(B)%4)
nd=[]
for i,(pre,cl,nm,p,M,sz,cyl,nq) in enumerate(N):
    k=pre+('T' if cl=='TrussPart' else 'Y' if cyl else 'N' if nq and pre=='C' else 'B')
    nd.append(dict(name=f'{k}|{nm}|{i}',mesh=0,translation=p,rotation=quat(M),scale=[max(.05,s) for s in sz]))
J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nd))))],nodes=nd,meshes=[dict(name='kubus',primitives=[dict(attributes=dict(POSITION=0,NORMAL=1),indices=2)])],accessors=[dict(bufferView=0,componentType=5126,count=24,type='VEC3',min=[-.5]*3,max=[.5]*3),dict(bufferView=1,componentType=5126,count=24,type='VEC3'),dict(bufferView=2,componentType=5123,count=36,type='SCALAR')],bufferViews=[dict(buffer=0,byteOffset=0,byteLength=288),dict(buffer=0,byteOffset=288,byteLength=288),dict(buffer=0,byteOffset=576,byteLength=72)],buffers=[dict(byteLength=len(B))]),separators=(',',':')).encode();J+=b' '*(-len(J)%4)
open('out/data.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x004E4942)+B)
from collections import Counter
print(len(nd),Counter(n['name'][:2] for n in nd),len(J)/1e6)
print([n for n in nd if n['name'].startswith('M')][0],nd[0])
