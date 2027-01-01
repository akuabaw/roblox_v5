import numpy as np
from PIL import Image
from scipy.ndimage import zoom,gaussian_filter
rng=np.random.default_rng(11);N=512
def fbm(n=N,b=4,o=5,sx=1):
    s=np.zeros((n,n));a=1
    for k in range(o):
        g=rng.standard_normal((b*2**k+3,max(3,int(b*sx*2**k))+3));z=zoom(g,(n/(g.shape[0]-1),n/(g.shape[1]-1)),order=3)[:n,:n];s+=a*z;a*=.52
    return s/s.std()
ss=lambda a,b,x:np.clip((x-a)/(b-a),0,1)**2*(3-2*np.clip((x-a)/(b-a),0,1))
def fire(t):
    t=np.clip(t,0,1);xs=[0,.12,.35,.62,.85,1]
    c=np.stack([np.interp(t,xs,v) for v in([.55,.85,1,1,1,1],[.06,.2,.47,.78,.95,1],[.01,.03,.08,.28,.7,1])],-1)
    return np.dstack([c,ss(0,.3,t)])
y,x=np.mgrid[0:N,0:N];u=(x-N/2)/(N/2);v=(y-N/2)/(N/2)
def star():
    r=np.hypot(u,v);th=np.arctan2(v,u);k=rng.integers(6,9);R=np.full_like(r,.2);o=rng.uniform(0,6.28)
    for i in range(k):
        a=o+i*6.283/k+rng.uniform(-.25,.25);d=np.angle(np.exp(1j*(th-a)));R+=rng.uniform(.35,.85)*np.exp(-(np.abs(d)/rng.uniform(.16,.27))**1.15)
    R=R*(1+.07*fbm(b=7))
    t=1-r/np.clip(R,.05,.93);t=np.clip(t,0,1)**.62*1.05+np.exp(-(r/.17)**2)*.9
    return gaussian_filter(fire(t*ss(1,.82,r)),(1.2,1.2,0))
def flame():
    s=(1-v)/2;n=fbm(b=5,sx=1.6)
    w=.05+.3*np.clip(s/.16,0,1)**.7*np.clip(1-s,0,1)**.85;uu=u+.05*fbm(b=3)*s
    t=1-np.abs(uu)/(w*(1+.2*n*np.clip(s*2,0,1))+1e-3);t=np.clip(t,0,1)**.7*(1.15-.75*s)*ss(.985,.8,s)*ss(0,.05,s)
    return gaussian_filter(fire(t),(1.2,1.2,0))
def smoke():
    r=np.hypot(u,v);n=fbm(b=4,o=6);a=ss(.95,.1,r+.13*n)*(.62+.2*fbm(b=6));c=np.clip(.82+.07*fbm(b=5),.55,1)
    return np.dstack([c,c,c,np.clip(a,0,1)*ss(1,.8,r)])
def sheet(f,nm):
    g=[f() for _ in range(4)];m=np.vstack([np.hstack(g[:2]),np.hstack(g[2:])]);Image.fromarray((np.clip(m,0,1)*255).astype('uint8'),'RGBA').save(nm)
sheet(star,'FlashStar.png');sheet(flame,'FlashFlame.png');sheet(smoke,'FlashSmoke.png')
t=np.exp(-(u/.16)**2)*np.exp(-(v/.5)**4)*ss(1,.8,np.abs(v));Image.fromarray((np.clip(np.dstack([np.ones_like(t)]*3+[t]),0,1)*255).astype('uint8'),'RGBA').resize((128,128)).save('FlashSpark.png')
m=Image.new('RGB',(1560,520),(30,34,42))
for i,n in enumerate(['FlashStar','FlashFlame','FlashSmoke']):
    im=Image.open(n+'.png').resize((520,520));m.paste(im,(i*520,0),im)
m.save('m.png')
