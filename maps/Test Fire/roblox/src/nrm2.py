import re,json,struct,io,os,numpy as np
from PIL import Image,ImageFilter
s=open('tex.py').read();exec(s[:s.index('def grime(')])
N=512;Y,X=np.mgrid[0:N,0:N]/N
def nmap(h,k):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k;n=np.dstack([-dx,dy,np.ones_like(h)]);n/=np.linalg.norm(n,axis=2,keepdims=True);return Image.fromarray(((n*.5+.5)*255).round().astype('uint8'))
def blur(h,r):return np.array(Image.fromarray(np.uint8(np.clip(np.pad(h,32,mode='wrap'),0,1)*255)).filter(ImageFilter.GaussianBlur(r)),float)[32:-32,32:-32]/255
def brick(nx,ny,m,off,sd):
    ry=(Y*ny).astype(int);xx=(X*nx+(ry%2)*off)%nx;fx=xx%1;fy=(Y*ny)%1;e=np.minimum(np.minimum(fx-m[0],1-fx)/nx,np.minimum(fy-m[1],1-fy)/ny)*N;t=np.random.RandomState(sd).rand(ny,nx)[ry,xx.astype(int)];return np.clip(e/3,0,1)*(.75+.25*t)
fine=lambda s,b=.6:noise(N,b,s)
H={}
for i,n in enumerate(('cream','pink','mint','blue','ochre','white','tan')):H[n]=(fine(400+i,.55)*.035+fine(420+i,1.4)*.02,14,.93)
H['brick']=(brick(8,24,(.045,.13),.5,1)*.6+fine(430)*.03,7,.92);H['brick2']=(brick(8,24,(.045,.13),.5,2)*.6+fine(431)*.03,7,.92);H['cinder']=(brick(4,8,(.025,.045),.5,3)*.6+fine(432)*.05,7,.95)
for i,n in enumerate(('siding','siding2')):f=(Y*15)%1;H[n]=(np.where(f>.9,0,.35+.5*f)+fine(433+i)*.015,4,.85)
f=(Y*12)%1;H['shingle']=(brick(6,12,(.03,.12),.5,5)*.4+f*.5+fine(435)*.06,6,.96);H['shutter']=(np.sin(((Y*10)%1)*np.pi)*1.0,6,.62)
H['tar']=(fine(436,.35)*.06,12,.97);H['conc']=(fine(437,.5)*.04+fine(438,1.5)*.03,11,.95)
H['asph']=(fine(439,.2)*.09,11,.97);H['lot']=(fine(440,.45)*.07,12,.98);H['grass']=(fine(441,.3)*.11,12,1.0)
def lum(n):a=np.array(Image.open(f'tex/{n}.png').convert('L').resize((N,N)),float)/255;return a
h=blur(lum('win'),1.2);H['win']=(h*.55,6,None)
for n in('cream','pink','mint','blue','ochre','white','tan','brick'):H['bg_'+n]=(blur(lum('bg_'+n),1.5)*.5,6,None)
TG=dict(cream=.11,pink=.11,mint=.11,blue=.11,ochre=.11,white=.11,tan=.11,tar=.1,conc=.08,asph=.12,lot=.11,grass=.17)
for n,t in TG.items():
    h,k,r=H[n];h=h-h.min();h=blur(h/h.max(),.7);g=np.hypot(np.roll(h,-1,1)-np.roll(h,1,1),np.roll(h,-1,0)-np.roll(h,1,0));H[n]=(h,t/np.sqrt((g**2).mean()),r)
H={k:v for k,v in H.items() if k in TG}
for i,(n,(h,k,r)) in enumerate(H.items()):
    b=io.BytesIO();nmap(h,k).save(b,'PNG');nm=nmap(h,k);nm.save(f'nr/{n}_n.png')
    if r is None:l=lum(n);ro=np.where(l<.27,.5,.88)
    else:ro=np.full((N,N),r)
    ro=np.clip(ro+noise(N,1.2,500+i)*.03,.3,1);m=np.dstack([np.full((N,N),255),ro*255,np.zeros((N,N))]).astype('uint8');Image.fromarray(m).resize((256,256)).save(f'nr/{n}_r.png')
ro=np.clip(.93+noise(N,1.1,600)*.03,.7,1);Image.fromarray(np.dstack([np.full((N,N),255),ro*255,np.zeros((N,N))]).astype('uint8')).resize((256,256)).save('nr/polos_r.png');nmap(fine(601,.5)*.02,10).save('nr/polos_n.png')
# bungkus glb: tiap material punya normal + roughness (warna dipasang di Studio)
names=list(H);src=open('texglb.py').read();exec(src[src.index('v=[];nr=[]'):src.index("fs=sorted")])
B=bytearray();bv=[];im=[];mt=[];ms=[];nd=[];ac=[];tx=[]
def ad(x,t=None):
    while len(B)%4:B.append(0)
    d=dict(buffer=0,byteOffset=len(B),byteLength=len(x))
    if t:d['target']=t
    bv.append(d);B.extend(x);return len(bv)-1
def img(p,n):
    a=Image.open(p).convert('RGB');b=io.BytesIO();a.save(b,'PNG',optimize=True);im.append(dict(name=n,mimeType='image/png',bufferView=ad(b.getvalue())));tx.append(dict(source=len(im)-1,sampler=0));return len(tx)-1
for j,n in enumerate(names):
    sc=1+j*.05;P=v*sc;o=len(ac)
    ac+=[dict(bufferView=ad(P.astype('<f4').tobytes(),34962),componentType=5126,count=24,type='VEC3',min=[-sc]*3,max=[sc]*3),dict(bufferView=ad(nr.tobytes(),34962),componentType=5126,count=24,type='VEC3'),dict(bufferView=ad(uv.tobytes(),34962),componentType=5126,count=24,type='VEC2'),dict(bufferView=ad(ix.tobytes(),34963),componentType=5123,count=36,type='SCALAR')]
    c=img(f'nr/{n}_n.png',n+'_n');r=img(f'nr/{n}_r.png',n+'_r');mt.append(dict(name=n,normalTexture=dict(index=c),pbrMetallicRoughness=dict(metallicRoughnessTexture=dict(index=r),metallicFactor=1,roughnessFactor=1)))
    ms.append(dict(name='NR_'+n,primitives=[dict(attributes=dict(POSITION=o,NORMAL=o+1,TEXCOORD_0=o+2),indices=o+3,material=j)]));nd.append(dict(name='NR_'+n,mesh=j,translation=[j*4,0,0]))
while len(B)%4:B.append(0)
J=json.dumps(dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(nd))))],nodes=nd,meshes=ms,materials=mt,textures=tx,samplers=[dict(wrapS=10497,wrapT=10497)],images=im,accessors=ac,bufferViews=bv,buffers=[dict(byteLength=len(B))])).encode();J+=b' '*(-len(J)%4)
open('out/normal_halus.glb','wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x004E4942)+bytes(B));print(len(names),os.path.getsize('out/normal_halus.glb')/1e6,'MB');pass
o=Image.new('RGB',(1280,256))
for i,n in enumerate(('conc','asph','cream','lot','grass')):o.paste(Image.open(f'nr/{n}_n.png').resize((256,256)),(256*i,0))
o.save('nr.jpg')
