import json,struct,os,io,numpy as np
from PIL import Image
AL=lambda n:n[:2]=='gf' or n in('sign','fol','bars','fence')
v=[];nr=[];uv=[];ix=[]
for a in range(3):
    for s in(-1,1):
        n=np.zeros(3);n[a]=s;u=np.zeros(3);u[(a+1)%3]=1;w=np.cross(n,u);o=len(v)
        for p,q in((-1,-1),(1,-1),(1,1),(-1,1)):v.append(n+u*p+w*q);nr.append(n);uv.append(((p+1)/2,(1-q)/2))
        ix+=[o,o+1,o+2,o,o+2,o+3]
v,nr,uv=[np.array(a,'<f4') for a in(v,nr,uv)];ix=np.array(ix,'<u2')
fs=sorted(os.listdir('tex'));packs=[[]];sz=0
D={}
for f in fs:
    im=Image.open('tex/'+f);b=io.BytesIO()
    if im.mode=='RGB':im.save(b,'JPEG',quality=93);D[f]=(b.getvalue(),'image/jpeg')
    else:im.save(b,'PNG',optimize=False);D[f]=(b.getvalue(),'image/png')
    if sz+len(D[f][0])>14e6:packs.append([]);sz=0
    packs[-1].append(f);sz+=len(D[f][0])
for i,p in enumerate(packs):
    B=bytearray();bv=[]
    def ad(x,t=None):
        while len(B)%4:B.append(0)
        d=dict(buffer=0,byteOffset=len(B),byteLength=len(x))
        if t:d['target']=t
        bv.append(d);B.extend(x);return len(bv)-1
    im=[];mt=[];ms=[];nd=[];ac=[]
    for j,f in enumerate(p):
        n=f[:-4];sc=1+j*.05;P=v*sc;o=len(ac)
        ac+=[dict(bufferView=ad(P.astype('<f4').tobytes(),34962),componentType=5126,count=24,type='VEC3',min=[-sc]*3,max=[sc]*3),dict(bufferView=ad(nr.tobytes(),34962),componentType=5126,count=24,type='VEC3'),dict(bufferView=ad(uv.tobytes(),34962),componentType=5126,count=24,type='VEC2'),dict(bufferView=ad(ix.tobytes(),34963),componentType=5123,count=36,type='SCALAR')]
        im.append(dict(name=n,mimeType=D[f][1],bufferView=ad(D[f][0])));m=dict(name=n,pbrMetallicRoughness=dict(baseColorTexture=dict(index=j),metallicFactor=0,roughnessFactor=.9))
        if AL(n):m['alphaMode']='BLEND'
        mt.append(m);ms.append(dict(name='TX_'+n,primitives=[dict(attributes=dict(POSITION=o,NORMAL=o+1,TEXCOORD_0=o+2),indices=o+3,material=j)]));nd.append(dict(name='TX_'+n,mesh=j,translation=[j*4,0,0]))
    while len(B)%4:B.append(0)
    J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nd))))],nodes=nd,meshes=ms,materials=mt,textures=[dict(source=j,sampler=0) for j in range(len(im))],samplers=[dict(wrapS=10497,wrapT=10497)],images=im,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(B))])).encode();J+=b' '*(-len(J)%4)
    open(f'out/tekstur_{i+1}.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x004E4942)+bytes(B));print(i+1,len(p),os.path.getsize(f'out/tekstur_{i+1}.glb')/1e6)
