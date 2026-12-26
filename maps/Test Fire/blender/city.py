# Versus 5 - Map 1 Kota. Jalan di dalam Blender 5.x. Skala akhir: 1 unit Blender = 1 stud.
# Semua ditulis dalam meter lalu dikali ST saat jadi mesh.
import bpy,json,math,random,os
from mathutils import Vector,Matrix
BASE=globals().get('BASE') or os.path.dirname(os.path.abspath(__file__))
ST=3.0;random.seed(9);R=random.uniform;C=random.choice;pi=math.pi
D=json.load(open(os.path.join(BASE,'city.json')));NAME='Versus5_Kota'
old=bpy.data.scenes.get(NAME)
if old:
    for o in list(old.collection.all_objects):bpy.data.objects.remove(o)
    for c in list(old.collection.children_recursive):bpy.data.collections.remove(c)
    if len(bpy.data.scenes)==1:bpy.data.scenes.new('Scene')
    bpy.data.scenes.remove(old);bpy.data.orphans_purge(do_recursive=True)
sc=bpy.data.scenes.new(NAME)
if bpy.context.window:bpy.context.window.scene=sc
COL={}
for n in('01_Tanah','02_Gedung','03_Tulisan','04_Properti','05_Kabel','06_Latar','07_Penanda'):
    c=bpy.data.collections.new(n);sc.collection.children.link(c);COL[n[:2]]=c
M={}
def hx(h):return tuple((int(h[i:i+2],16)/255)**2.2 for i in(0,2,4))
def mat(key,c,r=.8,m=0,grime=.5,bump=.02,brick=None,em=0,streak=True,alpha=None,win=None):
    a=bpy.data.materials.new('V5_'+key);a.use_nodes=True;t=a.node_tree;N=t.nodes;L=t.links.new;S=N['Principled BSDF'];O=N['Material Output']
    a.diffuse_color=(*c,1);S.inputs['Roughness'].default_value=r;S.inputs['Metallic'].default_value=m
    g=N.new('ShaderNodeNewGeometry');sv=N.new('ShaderNodeVectorMath');sv.operation='SCALE';sv.inputs['Scale'].default_value=1/ST;L(g.outputs['Position'],sv.inputs[0]);pos=sv.outputs[0]
    s=N.new('ShaderNodeSeparateXYZ');L(pos,s.inputs[0]);uv=N.new('ShaderNodeUVMap').outputs[0]
    q=N.new('ShaderNodeRGB');q.outputs[0].default_value=(*c,1);cur=q.outputs[0];hgt=None
    if brick or win:
        k=N.new('ShaderNodeTexBrick');L(uv,k.inputs['Vector']);k.inputs['Scale'].default_value=1;w=brick or win
        k.inputs['Brick Width'].default_value=w[0];k.inputs['Row Height'].default_value=w[1];k.inputs['Mortar Size'].default_value=w[2]
        if win:k.offset=0;k.inputs['Mortar Smooth'].default_value=0;k.inputs['Color1'].default_value=(.02,.025,.03,1);k.inputs['Color2'].default_value=(.07,.07,.07,1);k.inputs['Mortar'].default_value=(*c,1)
        else:k.inputs['Color1'].default_value=(*c,1);k.inputs['Color2'].default_value=(*[v*.6 for v in c],1);k.inputs['Mortar'].default_value=(*[min(1,v*w[3]) for v in c],1);hgt=k.outputs['Fac']
        cur=k.outputs[0]
    def noise(sc_,vec,lo,hi,d=6):
        n=N.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=sc_;n.inputs['Detail'].default_value=d;L(vec,n.inputs['Vector']);x=N.new('ShaderNodeMapRange');x.inputs[1].default_value=lo;x.inputs[2].default_value=hi;L(n.outputs[0],x.inputs[0]);return n,x
    def mul(cur,f,dark):
        x=N.new('ShaderNodeMix');x.data_type='RGBA';x.blend_type='MULTIPLY';L(f,x.inputs[0]);L(cur,x.inputs[6]);x.inputs[7].default_value=(*dark,1);return x.outputs[2]
    if grime:
        _,x=noise(.7,pos,.42,.72);x.inputs[4].default_value=grime;cur=mul(cur,x.outputs[0],(.45,.38,.3))
        if streak:
            vm=N.new('ShaderNodeVectorMath');vm.operation='MULTIPLY';vm.inputs[1].default_value=(3,3,.12);L(pos,vm.inputs[0]);_,x=noise(1,vm.outputs[0],.5,.75);x.inputs[4].default_value=grime;cur=mul(cur,x.outputs[0],(.3,.25,.2))
            lo=N.new('ShaderNodeMapRange');lo.inputs[1].default_value=1.1;lo.inputs[2].default_value=0;lo.inputs[4].default_value=grime;L(s.outputs[2],lo.inputs[0]);cur=mul(cur,lo.outputs[0],(.4,.33,.26))
    L(cur,S.inputs['Base Color'])
    if bump:
        nb,_=noise(26,pos,0,1,8);bp=N.new('ShaderNodeBump');bp.inputs['Distance'].default_value=bump*ST;bp.inputs['Strength'].default_value=.6;L(nb.outputs[0],bp.inputs['Height']);last=bp
        if hgt:b2=N.new('ShaderNodeBump');b2.invert=True;b2.inputs['Distance'].default_value=.03*ST;L(hgt,b2.inputs['Height']);L(bp.outputs[0],b2.inputs['Normal']);last=b2
        L(last.outputs[0],S.inputs['Normal'])
    if em:S.inputs['Emission Color'].default_value=(*c,1);S.inputs['Emission Strength'].default_value=em
    if alpha:
        sx=N.new('ShaderNodeSeparateXYZ');L(uv,sx.inputs[0])
        def ln(op):
            if op:q=N.new('ShaderNodeMath');q.operation=op;L(sx.outputs[0],q.inputs[0]);L(sx.outputs[1],q.inputs[1]);src=q.outputs[0]
            else:src=sx.outputs[0]
            q2=N.new('ShaderNodeMath');q2.operation='PINGPONG';q2.inputs[1].default_value=.06;L(src,q2.inputs[0]);q3=N.new('ShaderNodeMath');q3.operation='LESS_THAN';q3.inputs[1].default_value=.007 if op else .011;L(q2.outputs[0],q3.inputs[0]);return q3.outputs[0]
        if alpha=='bars':L(ln(None),S.inputs['Alpha'])
        else:
            mx=N.new('ShaderNodeMath');mx.operation='MAXIMUM';L(ln('ADD'),mx.inputs[0]);L(ln('SUBTRACT'),mx.inputs[1]);L(mx.outputs[0],S.inputs['Alpha'])
    M[key]=a
WALL=dict(cream='CDB890',pink='C08C78',mint='8FA08A',blue='6F8792',ochre='B98B4A',white='CFC8B8',tan='A78E6E')
for n,h in WALL.items():mat(n,hx(h),bump=.03);mat('bg_'+n,hx(h),win=(2.6,3.2,.62))
mat('brick',hx('8A4A36'),brick=(.42,.14,.012,1.6));mat('brick2',hx('7A6250'),brick=(.42,.14,.012,1.5));mat('bg_brick',hx('8A4A36'),win=(2.6,3.2,.7))
mat('cinder',hx('9B948A'),brick=(.8,.4,.012,.6));mat('siding',hx('B9B29C'),brick=(30,.22,.012,.35));mat('siding2',hx('7F8F86'),brick=(30,.22,.012,.35))
mat('shingle',hx('5B4A40'),brick=(.5,.24,.012,.4),streak=False);mat('asph',hx('55534F'),.85,grime=.75,bump=.03,streak=False);mat('conc',hx('A39B8D'),grime=.6,streak=False);mat('lot',hx('8F8270'),grime=.8,streak=False);mat('dirt',hx('8B7550'),streak=False);mat('grass',hx('868548'),grime=.6,bump=.04,streak=False);mat('tar',hx('5D5851'),.9,grime=.7,streak=False)
mat('glass',(.02,.025,.03),.07,grime=0,bump=0);mat('frame',hx('D8D0C0'),.6,bump=0);mat('iron',hx('23211F'),.5,.5,grime=.2,bump=0);mat('rust',hx('7B4A2C'),.8,.3,bump=0);mat('shutter',hx('8C8F8E'),.45,.6,brick=(40,.11,.02,.4),bump=0);mat('wood',hx('5E4630'),bump=0);mat('plank',hx('A08056'),bump=0)
mat('yel',hx('C79A2B'),.7,grime=.6,streak=False,bump=0);mat('wht',hx('D2CDC0'),.7,grime=.8,streak=False,bump=0);mat('chrome',(.7,.7,.7),.25,1,.2,0);mat('tire',hx('1B1A19'),.85,grime=0,bump=0)
mat('palm',hx('5F7034'),.6,0,.2,0,streak=False);mat('dead',hx('8A6B42'),.9,0,.3,0,streak=False);mat('trunk',hx('7D6750'),bump=0);mat('leaf',hx('4C5E2C'),.6,0,.3,0,streak=False)
mat('red',hx('A6281E'),.5,bump=0);mat('green',hx('2F5A44'),.6,bump=0);mat('navy',hx('24507E'),.6,bump=0);mat('neon',hx('FF5A3C'),.5,0,0,0,em=6);mat('warm',hx('FFC27A'),.5,0,0,0,em=4);mat('fence',hx('A9ABA8'),.4,.8,0,0,alpha='net');mat('bars',hx('23211F'),.5,.5,0,0,alpha='bars')
for n,h in dict(gb='2456A8',gy='E3B324',gw='EDE8DC',gk='16130F',gr='B3202A',gt='2BA39B',gp='7A3C96',go='D9702A').items():mat(n,hx(h),.55,grime=.2,bump=0)
mat('courtp',hx('8A4B38'),.85,grime=.8,streak=False);mat('tA',hx('1F6FC4'),.6,bump=0);mat('tB',hx('C53030'),.6,bump=0)
class Mb:
    def __init__(s):s.g={}
    def add(s,k,v,f,uv=None):
        V,F,U=s.g.setdefault(k,([],[],[]));o=len(V);V.extend(v)
        for i,q in enumerate(f):F.append([a+o for a in q]);U.append(uv[i] if uv else [(v[a][0],v[a][1]) for a in q])
    def mesh(s,name):
        V=[];F=[];U=[];I=[];ms=[]
        for k,(v,f,u) in s.g.items():
            o=len(V);V+=[(a*ST,b*ST,c*ST) for a,b,c in v];F+=[[a+o for a in q] for q in f];U+=u;I+=[len(ms)]*len(f);ms.append(M[k])
        m=bpy.data.meshes.new(name);m.from_pydata(V,[],F);l=m.uv_layers.new(name='UVMap');l.data.foreach_set('uv',[c for u in U for p in u for c in p]);m.polygons.foreach_set('material_index',I)
        for x in ms:m.materials.append(x)
        m.update();return m
def obj(name,mesh,col,loc=(0,0,0),rot=0,s=1):
    o=bpy.data.objects.new(name,mesh);o.location=[a*ST for a in loc];o.rotation_euler[2]=rot;o.scale=(s,s,s);COL[col].objects.link(o);return o
class Fr:
    # bingkai dinding: u sepanjang dinding, d keluar, z ke atas
    def __init__(s,mb,a,b,off=0):
        s.mb=mb;s.L=math.dist(a,b);s.a=a;s.x=((b[0]-a[0])/s.L,(b[1]-a[1])/s.L);s.n=(s.x[1],-s.x[0]);s.off=off;s.r=math.atan2(s.x[1],s.x[0])
    def P(s,u,d,z):d+=s.off;return(s.a[0]+s.x[0]*u+s.n[0]*d,s.a[1]+s.x[1]*u+s.n[1]*d,z)
    def b(s,k,u0,u1,d0,d1,z0,z1):
        if d0>d1:d0,d1=d1,d0
        if u0>u1:u0,u1=u1,u0
        c=[(u,d,z) for z in(z0,z1) for u,d in((u0,d1),(u1,d1),(u1,d0),(u0,d0))]
        f=[(3,2,1,0)[::-1],(4,5,6,7)[::-1],(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)];f[0]=(0,3,2,1);f[1]=(4,5,6,7)
        uv=[[(c[i][0],c[i][1]) for i in f[0]],[(c[i][0],c[i][1]) for i in f[1]]]+[[(c[i][0] if j%2==0 else c[i][1],c[i][2]) for i in q] for j,q in enumerate(f[2:])]
        s.mb.add(k,[s.P(*p) for p in c],f,uv)
    def quad(s,k,u0,u1,d,z0,z1):s.mb.add(k,[s.P(u0,d,z0),s.P(u1,d,z0),s.P(u1,d,z1),s.P(u0,d,z1)],[(0,1,2,3)],[[(u0,z0),(u1,z0),(u1,z1),(u0,z1)]])
    def win(s,u,z,w=1.2,h=1.2,bars=False,fr='frame'):
        s.quad('glass',u,u+w,.03,z,z+h)
        for a in((u-.08,u+w+.08,z-.12,z),(u-.08,u+w+.08,z+h,z+h+.08),(u-.08,u,z,z+h),(u+w,u+w+.08,z,z+h),(u+w/2-.02,u+w/2+.02,z,z+h)):s.b(fr,a[0],a[1],0,.09,a[2],a[3])
        if bars:
            s.quad('bars',u-.05,u+w+.05,.18,z-.05,z+h+.05)
            for q in(0,.5,1):s.b('iron',u-.06,u+w+.06,.17,.2,z+h*q-.02,z+h*q+.02)
    def door(s,u,k='green',w=1):s.b('frame',u-.08,u+w+.08,0,.07,0.05,2.35);s.b(k,u,u+w,.05,.1,.05,2.25)
FT={};TC={}
TS=bpy.data.scenes.new('V5_tmp')
for n in('sedgwick','spray','bangers','anton','marker','bubble','wet','knewave'):
    FT[n]=bpy.data.fonts.load(os.path.join(BASE,n+'.ttf'),check_existing=True)
def tmesh(t,k,font,off=0,ext=0,shear=0):
    key=(t,k,font,off,ext,shear)
    if key not in TC:
        c=bpy.data.curves.new('tmp','FONT');c.body=t;c.font=FT[font];c.size=ST;c.extrude=ext*ST;c.offset=off;c.shear=shear;c.align_x='CENTER';c.align_y='CENTER';c.resolution_u=1 if font in('spray','wet','sedgwick','marker') else 2
        o=bpy.data.objects.new('tmp',c);TS.collection.objects.link(o);TS.view_layers[0].update();dg=TS.view_layers[0].depsgraph;m=bpy.data.meshes.new_from_object(o.evaluated_get(dg),depsgraph=dg);m.name='TXT_'+t[:12]
        if font in('spray','wet','bubble'):
            import bmesh
            bm=bmesh.new();bm.from_mesh(m);bmesh.ops.remove_doubles(bm,verts=bm.verts,dist={'spray':.05,'wet':.03,'bubble':.035}[font]*ST);bmesh.ops.dissolve_limit(bm,angle_limit=.3,verts=bm.verts,edges=bm.edges);bm.to_mesh(m);bm.free()
        m.materials.clear();m.materials.append(M[k])
        w=max((abs(v.co.x) for v in m.vertices),default=1)/ST*2
        bpy.data.objects.remove(o);bpy.data.curves.remove(c);TC[key]=(m,w)
    return TC[key]
def text(f,t,u,z,size,k,d=.06,font='anton',off=0,ext=.02,shear=0,maxw=None,tilt=0):
    m,w=tmesh(t,k,font,off,ext,shear)
    if maxw and w*size>maxw:size=maxw/w
    o=bpy.data.objects.new('TXT_'+t[:14],m);o.location=[a*ST for a in f.P(u,d,z)];o.rotation_euler=(Matrix.Rotation(f.r,3,'Z')@Matrix.Rotation(pi/2,3,'X')@Matrix.Rotation(tilt,3,'Z')).to_euler();o.scale=(size,)*3;COL['03'].objects.link(o);return size
TAGS=['VERSUS','HOPOUT','5IVE','EASTSIDE','V5','ZONA 5','KINGS','DEUCE','BLOCK 5','NO LOVE','CHROME','SMOKE','GHOST','REX','NERO','KLAP','WOLF','FAME','VAPOR','RAZE','OUTLAW','LOST','HUSTLE','ZERO','HAZE','TOXIC','CRUSH','RIOT','DUSK','SOLO','RUIN','VENOM','ACE','JINX','ROGUE','MAYHEM']
PHR=['RIDE OR DIE','NO SNITCH','ONLY 5 LEFT','STAY LOW','TRUST NOBODY','OUR BLOCK','KEEP OUT','HOP OUT OR GO HOME','RIP TONE','ZONE CLOSED']
PAL=[('gw','gb','gk'),('gy','gr','gk'),('gt','gk','gw'),('gw','gp','gk'),('go','gk','gy'),('gw','gr','gk'),('gt','gp','gw'),('gy','gp','gk'),('go','gb','gw'),('gr','gw','gk'),('gb','gw','gk'),('gp','gy','gk')]
HAND=['sedgwick','marker','knewave'];BIG=['bangers','bubble','wet','knewave','spray'];HN={};LAST=[]
def word(l=TAGS):
    for _ in range(9):
        t=C(l)
        if t not in LAST:break
    LAST.append(t);del LAST[:-9];return t
def poly(f,k,pts,d):f.mb.add(k,[f.P(u,d,z) for u,z in pts],[tuple(range(len(pts)))],[pts])
def drips(f,u,w,z,k,d,n):
    for _ in range(n):x=u+R(-.42,.42)*w;l=R(.15,.75);f.quad(k,x-.015,x+.015,d,max(.4,z-l),z)
def sym(f,u,z,s,k,d):
    t=C(['mahkota','bintang','panah','petir','silang','mata'])
    if t=='mahkota':poly(f,k,[(u+a*s,z+b*s) for a,b in((-.5,-.3),(.5,-.3),(.55,.3),(.27,0))],d);poly(f,k,[(u+a*s,z+b*s) for a,b in((-.5,-.3),(.27,0),(0,.42),(-.27,0),(-.55,.3))][0:1]+[(u+a*s,z+b*s) for a,b in((.2,-.3),(.27,0),(0,.42),(-.27,0),(-.55,.3))],d+.004)
    elif t=='bintang':
        for i in range(5):a=pi/2+i*math.tau/5;poly(f,k,[(u,z),(u+.2*s*math.cos(a-.628),z+.2*s*math.sin(a-.628)),(u+.5*s*math.cos(a),z+.5*s*math.sin(a)),(u+.2*s*math.cos(a+.628),z+.2*s*math.sin(a+.628))],d)
    elif t=='panah':poly(f,k,[(u-.7*s,z-.06*s),(u+.3*s,z-.06*s),(u+.3*s,z+.06*s),(u-.7*s,z+.06*s)],d);poly(f,k,[(u+.25*s,z-.27*s),(u+.75*s,z),(u+.25*s,z+.27*s)],d)
    elif t=='petir':poly(f,k,[(u-.1*s,z-.02*s),(u+.12*s,z-.02*s),(u+.25*s,z+.5*s),(u-.02*s,z+.5*s)],d);poly(f,k,[(u-.18*s,z-.55*s),(u+.28*s,z+.08*s),(u+.03*s,z+.08*s)],d+.003)
    elif t=='silang':
        for a in(1,-1):poly(f,k,[(u-.4*s,z-a*.4*s-.06*s),(u+.4*s,z+a*.4*s-.06*s),(u+.4*s,z+a*.4*s+.06*s),(u-.4*s,z-a*.4*s+.06*s)],d+(.004 if a>0 else 0))
    else:
        for r_,k_,e in((.45,k,0),(.33,'gw' if k!='gw' else 'gk',.006),(.15,'gk' if k!='gk' else 'gr',.012)):poly(f,k_,[(u+r_*s*math.cos(q*.5236),z+r_*s*(.62 if r_>.2 else 1)*math.sin(q*.5236)) for q in range(12)],d+e)
def g_hand(f,u,w,h):
    HN['coretan']=HN.get('coretan',0)+1;fo=C(HAND);k=C(['gk','gk','gr','gb','gw','gt','gp']);z=R(1,min(2.1,h-.6));text(f,word(),u,z,R(.5,1),k,.03,fo,.004,0,0,w,R(-.14,.2))
    if random.random()<.5:text(f,word(TAGS+PHR),u+R(-.2,.2)*w,z-R(.5,.7),R(.28,.45),C(['gk','gr','gw','gb']),.036,C(HAND),.002,0,0,w*.8,R(-.1,.12))
def g_throw(f,u,w,h):
    HN['throw-up']=HN.get('throw-up',0)+1;a,b,c=C(PAL);fo=C(['bubble','bangers','knewave']);t=word([x for x in TAGS if len(x)<7]);z=R(1.35,1.7);tl=R(-.05,.09);s=R(1.4,2.1)
    s=text(f,t,u,z,s,b,.03,fo,.16,0,.12,w,tl);text(f,t,u,z,s,a,.05,fo,.02,0,.12,None,tl);text(f,t,u-.03*s,z+.045*s,s*.97,C(['gw',a]),.06,fo,-.05,0,.12,None,tl) if 0 else None
    if random.random()<.5:drips(f,u,w*.7,z-.3*s,b,.04,5)
def g_piece(f,u,w,h):
    HN['karya besar']=HN.get('karya besar',0)+1;a,b,c=C(PAL);t=word();z=1.65;s=R(1.8,2.5);bg=C([k for k in('gt','gp','go','gb','gy') if k not in(a,b)]);hh=min(h-.5,2.9)
    n=int(w/.55)
    for i in range(n+1):rr=R(.4,.75);x=u-w/2+rr+i*(w-2*rr)/n;poly(f,bg,[(x+rr*math.cos(q*.6283),max(.4,z+R(-.35,.35)+rr*1.25*math.sin(q*.6283))) for q in range(10)],.012+i%5*.0025)
    f.quad(bg,u-w/2,u+w/2,.011,z-.7,z+.65);fo=C(['bangers','wet','bubble'])
    s=text(f,t,u+.09,z-.09,s,c,.034,fo,.1,0,.15,w*.92,.03);text(f,t,u,z,s,b,.048,fo,.1,0,.15,None,.03);text(f,t,u,z,s,a,.062,fo,.01,0,.15,None,.03)
    for _ in range(3):sym(f,u+R(-.45,.45)*w,z+C([-1,1])*R(.65,.85),R(.25,.45),C(['gw','gk','gy']),.07)
    drips(f,u,w,z-.7,bg,.03,8);g=u+w/2-.5;text(f,word(),g,.62,.3,'gk',.07,'marker',0,0,0,.9)
def g_roller(f,u,w,h):
    HN['huruf roller']=HN.get('huruf roller',0)+1;text(f,word(),u,1.7,R(2,2.8),C(['gw','gk','gr','gb']),.03,'anton',.01,0,0,w)
def g_spray(f,u,w,h):
    HN['semprotan']=HN.get('semprotan',0)+1;text(f,word(),u,R(1.2,1.8),R(1.1,1.8),C(['gr','gk','gb','gw','gt']),.03,C(['spray','wet']),0,0,0,w,R(-.08,.12))
def g_buff(f,u,w,h):
    HN['cat tutupan']=HN.get('cat tutupan',0)+1
    for i in range(random.randint(1,3)):x=u+R(-.25,.25)*w;ww=R(.25,.45)*w;z=R(.7,1.3);f.quad(C(['frame','cinder','conc','tan','mint']),x-ww/2,x+ww/2,.012+i*.005,z,z+R(.6,1.2))
    g_hand(f,u,w*.7,h)
def g_poster(f,u,w,h):
    HN['poster']=HN.get('poster',0)+1;n=max(2,int(w/.75));k=C(['gw','gy','go']);t=word(['VERSUS','LIVE','FIGHT','5 VS 5','LOST DOG','WANTED'])
    for i in range(n):
        if random.random()<.12:continue
        x=u-w/2+(i+.5)*w/n;z=1.5+R(-.05,.05);f.quad(k if random.random()<.8 else 'gt',x-.29,x+.29,.02,z-.42,z+.42);f.quad('gk',x-.2,x+.2,.028,z-.3,z+.08);text(f,t,x,z+.24,.2,'gr',.034,'anton',0,0,0,.5)
def g_sym(f,u,w,h):
    HN['simbol']=HN.get('simbol',0)+1;k=C(['gk','gr','gw','gb','gy']);[sym(f,u+(i-.5)*w*.5,R(1.2,1.8),R(.6,1),k,.03+i*.01) for i in range(random.randint(1,2))]
def g_mural(f,u,w,h):
    HN['mural']=HN.get('mural',0)+1;hh=min(h-.4,3.2);B0=.4
    for i,k in enumerate(('gp','gr','go','gy')):f.quad(k,u-w/2,u+w/2,.012,B0+hh*(i/4),B0+hh*(i+1)/4)
    rr=hh*.3;poly(f,'gw',[(u+rr*math.cos(q*.2618),B0+hh*.52+rr*math.sin(q*.2618)) for q in range(24)],.02);f.quad('gk',u-w/2,u+w/2,.028,B0,B0+hh*.16)
    for x in(u-w*.36,u+w*.33):
        f.quad('gk',x-.05,x+.05,.034,B0,B0+hh*.72)
        for a in(-.5,.1,.7,1.3,1.9,2.5,3.1,3.65):poly(f,'gk',[(x-.05*math.sin(a),B0+hh*.72+.05*math.cos(a)),(x+.45*math.cos(a),B0+hh*.72+.1+.4*math.sin(a)),(x+.85*math.cos(a),B0+hh*.72-.12+.55*math.sin(a))],.036)
    text(f,C(['EASTSIDE','VERSUS','ZONA 5']),u,B0+hh*.3,hh*.4,'gw',.05,'bangers',.02,0,.15,w*.85)
def tag(f,u,z,size,maxw):
    # grafiti tunggal untuk bidang kecil
    (g_throw if maxw>2 and random.random()<.55 else C([g_hand,g_spray,g_sym]))(f,u,maxw,2.6)
def graffiti(f,h,dens=.85,u0=.35,u1=None):
    u=u0;end=(u1 or f.L-.35);first=True
    while end-u>1.1:
        left=end-u
        if random.random()>dens and not first:u+=R(.8,2);continue
        o=[(g_hand,(1.1,2.4),5),(g_sym,(1.1,1.8),2),(g_spray,(1.6,3.2),3),(g_buff,(2,3.2),1.5)]
        if left>2.6:o+=[(g_throw,(2.6,4.2),5),(g_poster,(2.2,4),1.3)]
        if left>4.2:o+=[(g_piece,(4.2,6.5),4),(g_roller,(3.2,5.5),1.6)]
        if left>6 and h>3.4 and HN.get('mural',0)<9:o+=[(g_mural,(6,9),1.6)]
        g,(a,b),_=random.choices(o,[q[2] for q in o])[0];w=R(a,min(b,left)) if left>a else left;g(f,u+w/2,w,h);u+=w+R(.15,.7);first=False
SHOP=[('LIQUOR & MARKET','red','gy'),('PAWN - CASH','gw','gr'),('LUCKY LAUNDROMAT','gw','gb'),('EASTSIDE AUTO & TIRE','gw','gk'),("TITO'S TACOS",'go','gw'),('BARBER SHOP','gb','gw'),('99 CENT STORE','gy','gr'),('SMOKE SHOP','gp','gw'),('NAILS & HAIR','gt','gw'),('GUNS & AMMO','gk','gy'),('CHECK CASHING','green','gw'),('DONUTS','go','gw'),('BAIL BONDS','gr','gw'),('BOXING GYM','gk','gw'),('MOTEL 5','navy','gy'),('PHARMACY','green','gw'),('TATTOO','gk','gr'),('RECORDS & TAPES','gp','gy'),('FURNITURE','gw','gb'),('POOL HALL','green','gy'),('CARNICERIA','gr','gw'),('HARDWARE','navy','gw')]
H=3.2
def cap(mb,k,p,z):mb.add(k,[(*a,z) for a in p],[tuple(range(len(p)))])
def edges(mb,p):return[Fr(mb,p[i],p[(i+1)%len(p)]) for i in range(len(p))]
def shell(mb,E,p,k,h,par=.8,gaps={},roof='tar'):
    for i,f in enumerate(E):
        f.quad(k,0,f.L,0,0,h);f.b('conc',0,f.L,-.02,.05,0,.35)
        seg=[(0,f.L)]
        if i in gaps:g=gaps[i];seg=[(0,g[0]),(g[1],f.L)]
        for a,b in seg:
            if b-a>.05:f.b(k,a,b,-.24,0,h,h+par);f.b('frame',a-.04,b+.04,-.28,.05,h+par,h+par+.1)
    cap(mb,roof,p,h+.02)
def inside(p,x,y):
    r=False;j=len(p)-1
    for i in range(len(p)):
        if (p[i][1]>y)!=(p[j][1]>y) and x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0]:r=not r
        j=i
    return r
def edist(p,x,y):
    m=1e9
    for i in range(len(p)):
        a,b=p[i],p[(i+1)%len(p)];l=(b[0]-a[0])**2+(b[1]-a[1])**2;t=max(0,min(1,((x-a[0])*(b[0]-a[0])+(y-a[1])*(b[1]-a[1]))/l));m=min(m,math.dist((x,y),(a[0]+t*(b[0]-a[0]),a[1]+t*(b[1]-a[1]))))
    return m
def roofprops(mb,p,h,n,rot,cover=False):
    xs=[a[0] for a in p];ys=[a[1] for a in p];pl=[]
    for _ in range(60):
        if len(pl)>=n:break
        x,y=R(min(xs),max(xs)),R(min(ys),max(ys))
        if inside(p,x,y) and edist(p,x,y)>1.9 and all(math.dist((x,y),q)>2.6 for q in pl):
            pl.append((x,y));f=Fr(mb,(x,y),(x+math.cos(rot),y+math.sin(rot)));t=C(['ac','ac','vent','tank'] if not cover else ['ac','ac','crate'])
            if t=='ac':f.b('shutter',-.8,.8,-.55,.55,h+.15,h+1.25);f.b('iron',-.85,.85,-.6,.6,h,h+.15);f.b('iron',-.45,.45,-.4,.4,h+1.25,h+1.3)
            elif t=='vent':f.b('chrome',-.2,.2,-.2,.2,h,h+.9);f.b('iron',-.32,.32,-.32,.32,h+.9,h+1)
            elif t=='crate':f.b('plank',-.6,.6,-.6,.6,h,h+1.2)
            else:
                for a in(-.5,.5):
                    for b in(-.5,.5):f.b('iron',a-.05,a+.05,b-.05,b+.05,h,h+1)
                f.b('wood',-.75,.75,-.75,.75,h+1,h+2.4);f.b('iron',-.8,.8,-.8,.8,h+2.4,h+2.5)
def sidewalls(E,fi,fl,clr,bars=True,skip=()):
    for i,f in enumerate(E):
        if i==fi or i in skip or f.L<3:continue
        tg=clr[i]>.9 and f.L>2.4 and random.random()<.88
        for q in range(1 if tg else 0,fl):
            u=.9
            while u<f.L-1.9:
                if random.random()<.5:f.win(u,q*H+1.05,1.1,1.15,bars and q==0)
                u+=2.7
        if tg:graffiti(f,fl*H)
def shopfront(f,s,h):
    b,t='','';n,bg,fg=s;u0=.25;u1=f.L-.25
    f.b(bg,u0,u1,.02,.22,2.95,3.95);text(f,n,f.L/2,3.42,.78,fg,.25,'anton',maxw=f.L-1.2)
    if 'AUTO' in n or random.random()<.18:
        k=max(1,int((f.L-.8)/3.8));w=(f.L-.8)/k
        for i in range(k):f.b('shutter',.4+i*w+.25,.4+(i+1)*w-.25,.01,.07,.05,2.8)
        return
    dw=1.3;du=f.L*C([.12,.5,.7]);du=min(max(.5,du),f.L-1.9);f.door(du,C(['iron','red','green','navy']),dw)
    for a,b in((.6,du-.35),(du+dw+.35,f.L-.6)):
        if b-a<1:continue
        if b-a>5:m=(a+b)/2;S=[(a,m-.2),(m+.2,b)]
        else:S=[(a,b)]
        for a,b in S:
            if random.random()<.28:
                f.b('shutter',a,b,.0,.08,.3,2.75)
                if b-a>1.6:tag(Fr(f.mb,f.P(0,.08,0)[:2],f.P(1,.08,0)[:2]),(a+b)/2,1.4,R(.7,1.2),b-a-.2)
            else:
                f.win(a,.75,b-a,1.9,random.random()<.55,'iron')
                if random.random()<.4:text(f,C(['OPEN','ATM','24 HRS','CASH ONLY','COLD BEER','SALE']),(a+b)/2,2.25,.34,C(['neon','neon','warm','gw']),.07,'anton',maxw=b-a-.2)
    if random.random()<.5:f.b(C(['green','red','navy','gy']),.4,f.L-.4,0,1.2,2.78,2.88)
def walkapt(mb,E,fi,p,k,fl,clr):
    f=E[fi]
    for q in range(fl):
        z=q*H
        if q:
            f.b('conc',0,f.L,0,1.4,z-.18,z);
            u0_,u1_=f.L-5.2,f.L-.2;gp=(u1_-1.25,u1_) if q%2 else (u0_,u0_+1.25)
            for a_,b_ in((0,gp[0]),(gp[1],f.L)):
                if b_-a_>.05:f.b('iron',a_,b_,1.33,1.38,z+1,z+1.06);f.quad('bars',a_,b_,1.35,z,z+1)
        u=.5
        while u<f.L-3.2:f.door(u,C(['green','wood','navy','red']),.95) if q==0 else (f.b('frame',u-.08,u+1.03,0,.07,z,z+2.25),f.b(C(['green','wood','navy']),u,u+.95,.05,.1,z,z+2.15));f.win(u+1.4,z+.95,1.35,1.1,q==0);u+=3.9
    n=max(1,round(f.L/4.5))
    for i in range(n+1):u=min(f.L-.1,i*f.L/n);f.b('iron',u,u+.1,1.28,1.38,0,fl*H)
    f.b('conc',-.1,f.L+.1,0,1.5,fl*H-.05,fl*H+.15)
    if fl>1:stairs(f,f.L-5.2,f.L-.2,0,(fl-1)*H,1.45,rail=False)
STZ=[]
def beam(f,k,u0,z0,u1,z1,d0,d1,t):
    if u0>u1:u0,z0,u1,z1=u1,z1,u0,z0
    v=[(u0,d1,z0-t),(u1,d1,z1-t),(u1,d0,z1-t),(u0,d0,z0-t),(u0,d1,z0),(u1,d1,z1),(u1,d0,z1),(u0,d0,z0)]
    q=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)];f.mb.add(k,[f.P(*p) for p in v],q,[[(v[a][0],v[a][2]) for a in w] for w in q])
def stairs(f,u0,u1,z0,z1,d0,rail=True):
    # tangga besi utuh: rangka miring, anak tangga rapat, bordes, pagar, tiang
    if z0==0:STZ.append((f,u0-1.6,u1+1.6,d0+4.2))
    n=round((z1-z0)/H);w=1.2;g=.1;a,b=u0+1.25,u1-1.25;D1=d0+2*w+g;k=14;st='rust' if random.random()<.4 else 'iron'
    for i in range(n):
        A,B_=[(a,b),(b,a)][i%2];z=z0+i*H;dd=d0+(i%2)*(w+g);sg=1 if B_>A else -1;du=(B_-A)/k;dz=H/k
        for j in range(k):
            u=A+du*j;zz=z+dz*(j+1);f.b(st,u,u+du*1.12,dd+.04,dd+w-.04,zz-.05,zz)
            f.b(st,u,u+.03*sg,dd+.04,dd+w-.04,zz-dz-.01,zz-.04)
        for d in(dd,dd+w-.06):
            beam(f,st,A-du*.3,z+.04,B_,z+H+.02,d,d+.06,.3)
            beam(f,st,A,z+dz+.98,B_,z+H+.98,d,d+.06,.06);beam(f,st,A,z+dz+.5,B_,z+H+.5,d+.015,d+.045,.035)
            for j in range(0,k+1,2):u=A+du*min(j+.5,k-.2);zz=z+dz*min(j+1,k);f.b(st,u-.02,u+.02,d+.01,d+.05,zz-.05,zz+.95+dz*.4)
        e=(b,u1) if i%2==0 else(u0,a);top=i==n-1;zt=z+H
        f.b(st,e[0],e[1],d0,D1,zt-.1,zt);[f.b(st,e[0],e[1],d,d+.08,zt-.28,zt-.1) for d in(d0,D1-.08)]
        out=e[1] if i%2==0 else e[0]
        for q in e:
            for d in(d0+.02,D1-.1):f.b(st,q-.04,q+.04,d,d+.08,0,zt-.1)
        for hh in(.5,.98):
            f.b(st,e[0],e[1],D1-.07,D1-.01,zt+hh-.05,zt+hh);f.b(st,out-.03,out+.03,d0,D1,zt+hh-.05,zt+hh)
        for t in range(5):u=e[0]+(e[1]-e[0])*t/4;f.b(st,u-.02,u+.02,D1-.06,D1-.02,zt,zt+.95);v=d0+(D1-d0)*t/4;f.b(st,out-.02,out+.02,v-.02,v+.02,zt,zt+.95)
        inn=e[0] if i%2==0 else e[1]
        if top:
            o=(dd-w-g) if i%2 else (dd+w+g)
            for hh in(.5,.98):f.b(st,inn-.03,inn+.03,o,o+w,zt+hh-.05,zt+hh)
        if i<n-1:pass
    return 'b' if n%2 else 'a'
def house(mb,p,fi,k,clr):
    # rumah atap pelana memakai persegi panjang polygon
    a,b,c=p[fi],p[(fi+1)%4],p[(fi+2)%4];f=Fr(mb,a,b);dep=math.dist(b,c);h=2.9;W=f.L
    E=edges(mb,p)
    for e in E:e.quad(k,0,e.L,0,0,h);e.b('cinder',0,e.L,-.02,.05,0,.4)
    rs=min(2.2,(W if W<dep else dep)*.24);ov=.45;t=.14
    def slab(q):mb.add('shingle',[f.P(u,d,z+dz) for dz in(0,t) for u,d,z in q],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],[[(q[i%4][0],q[i%4][1]) for i in w] for w in[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]])
    if W<=dep:
        m=W/2;y=rs*ov/m
        slab([(-ov,ov,h-y),(-ov,-dep-ov,h-y),(m,-dep-ov,h+rs),(m,ov,h+rs)][::-1]);slab([(W+ov,-dep-ov,h-y),(W+ov,ov,h-y),(m,ov,h+rs),(m,-dep-ov,h+rs)][::-1])
        mb.add(k,[f.P(0,0,h),f.P(W,0,h),f.P(m,0,h+rs)],[(0,1,2)],[[(0,h),(W,h),(m,h+rs)]]);mb.add(k,[f.P(W,-dep,h),f.P(0,-dep,h),f.P(m,-dep,h+rs)],[(0,1,2)],[[(0,h),(W,h),(m,h+rs)]])
    else:
        m=dep/2;y=rs*ov/m
        slab([(-ov,ov,h-y),(W+ov,ov,h-y),(W+ov,-m,h+rs),(-ov,-m,h+rs)]);slab([(W+ov,-dep-ov,h-y),(-ov,-dep-ov,h-y),(-ov,-m,h+rs),(W+ov,-m,h+rs)])
        mb.add(k,[f.P(W,0,h),f.P(W,-dep,h),f.P(W,-m,h+rs)],[(0,1,2)],[[(0,h),(dep,h),(m,h+rs)]]);mb.add(k,[f.P(0,-dep,h),f.P(0,0,h),f.P(0,-m,h+rs)],[(0,1,2)],[[(0,h),(dep,h),(m,h+rs)]])
    du=W*C([.2,.55]);pd=min(1.9,clr['front']-.4)
    f.b('conc',du-.7,du+2,0,max(.5,pd),0,.2);f.door(du,C(['red','green','navy','wood']))
    if pd>1:
        f.b('shingle',du-.9,du+2.1,0,pd+.2,2.55,2.7)
        for u in(du-.75,du+1.85):f.b('frame',u,u+.12,pd-.1,pd+.02,.2,2.55)
    for a_,b_ in((.5,du-1),(du+2.2,W-.5)):
        if b_-a_>1.2:f.win(a_+(b_-a_-min(1.8,b_-a_))/2,1.05,min(1.8,b_-a_),1.2,random.random()<.6)
    for i in range(4):
        if i!=fi:
            e=E[i]
            if e.L>3:e.win(e.L*.25,1.1,1.1,1.1,random.random()<.3)
            if e.L>7:e.win(e.L*.65,1.1,1.1,1.1)
            if clr.get('g',0) and e.L>5 and random.random()<.45:g_hand(e,e.L*.47,1.5,2.4)

rep=dict(rumah=0,toko=0,apartemen=0,gudang=0,atap=0,latar=0);shops=SHOP[:];random.shuffle(shops);si=0
order=list(range(len(D['b'])))
for n in order:
    b=D['b'][n];p=[tuple(a) for a in b['p']];mb=Mb();E=edges(mb,p);fi=b['f'];clr=b['cl'];f=E[fi]
    if b['k']=='out':
        fl=C([2,2,3,3,4,5]);k=C(list(WALL)+['brick','brick']);h=fl*H
        for e in E:w=max(1,round(e.L/2.6))*2.6;mb.add('bg_'+k,[e.P(0,0,0),e.P(e.L,0,0),e.P(e.L,0,h),e.P(0,0,h)],[(0,1,2,3)],[[(0,0),(w,0),(w,h),(0,h)]]);e.b('frame',0,e.L,-.2,.06,h,h+.6)
        cap(mb,'tar',p,h+.1);obj(f'BG_{n:03}',mb.mesh(f'BG_{n:03}'),'06');rep['latar']+=1;continue
    W=C(list(WALL));kind='shop'
    if b['k']=='roof':kind='roof'
    elif len(p)==4 and b['ar']<120 and random.random()<.62 and min(e.L for e in E)>4.2:kind='house'
    elif f.L>10.5 and clr[fi]>3 and random.random()<.6:kind='apt'
    elif b['ar']>130 and random.random()<.4:kind='gudang'
    if kind=='house':
        cl=dict(front=min(clr[fi],b['rd']*.6+1.2),g=1);house(mb,p,fi,C(['siding','siding2','cream','pink','blue','ochre','mint','white']),cl);rep['rumah']+=1
    elif kind=='apt':
        fl=C([2,2,3]);shell(mb,E,p,W,fl*H,.5);walkapt(mb,E,fi,p,W,fl,clr);sidewalls(E,fi,fl,clr);roofprops(mb,p,fl*H,3,f.r);rep['apartemen']+=1
    elif kind=='gudang':
        k=C(['brick','brick2','cinder']);h=C([4.4,5.2]);shell(mb,E,p,k,h);s=shops[si%len(shops)];si+=1;shopfront(f,s,h);roofprops(mb,p,h,3,f.r)
        for i,e in enumerate(E):
            if i!=fi and e.L>4:
                for u in range(1,int(e.L)-1,3):e.win(u,h-1.5,1.5,.8,False,'iron')
                if clr[i]>.9:graffiti(e,h-1.6,.95)
        rep['gudang']+=1
    else:
        fl=2 if kind=='roof' else C([1,1,1,2]);h=fl*H+(.9 if fl==1 else 0);k=W if random.random()<.65 else C(['brick','brick2']);gaps={};skip=[]
        if kind=='roof':
            c=sorted([i for i in range(len(E)) if i!=fi and E[i].L>6.4 and clr[i]>2.7],key=lambda i:-clr[i]);
            if not c:c=sorted([i for i in range(len(E)) if i!=fi],key=lambda i:-min(clr[i],3)*min(E[i].L,7))
            i=c[0];e=E[i];l=min(7,e.L-.2);u0=(e.L-l)/2;stairs(e,u0,u0+l,0,h,.06);gaps[i]=(u0,u0+1.2);skip.append(i)
            j=max([q for q in range(len(E)) if q!=i],key=lambda q:(clr[q]>.9)*(E[q].L if q!=fi else 1));e=E[j];u=e.L-1.3 if e.L>2.6 else e.L/2
            for q in(-.3,.3):e.b('iron',u+q-.03,u+q+.03,.12,.18,0,h+1)
            z=.3
            while z<h+.9:e.b('iron',u-.3,u+.3,.13,.17,z-.02,z+.02);z+=.33
            gaps[j]=(u-.45,u+.45);rep['atap']+=1
        else:rep['toko']+=1
        shell(mb,E,p,k,h,1.0 if kind=='roof' else .7,gaps)
        s=shops[si%len(shops)];si+=1
        if f.L>3.6:shopfront(f,s,h)
        if fl>1:
            u=.8
            while u<f.L-1.7:f.win(u,H+1.05,1.1,1.3);u+=2.4
        sidewalls(E,fi,fl,clr,skip=skip);[graffiti(E[q],2.6,.6) for q in skip];roofprops(mb,p,h,4 if kind=='roof' else 2,f.r,kind=='roof')
        if b['k']=='roof':cap(mb,'conc',p,h+.03)
    nm=f"BLD_{n:03}_{kind}";obj(nm,mb.mesh(nm),'02')
# tanah
def flat(name,k,T,z):
    mb=Mb()
    for t in T:
        a,b_,c=t
        if (b_[0]-a[0])*(c[1]-a[1])-(b_[1]-a[1])*(c[0]-a[0])<0:t=t[::-1]
        mb.add(k,[(*q,z) for q in t],[(0,1,2)])
    return mb
mb=Mb();g=204;mb.add('lot',[(-g,-g,.02),(g,-g,.02),(g,g,.02),(-g,g,.02)],[(0,1,2,3)]);mb.add('dirt',[(-700,-700,-.1),(700,-700,-.1),(700,900,-.1),(-700,900,-.1)],[(0,1,2,3)]);obj('GND_Dasar',mb.mesh('GND_Dasar'),'01')
obj('GND_Aspal',flat('a','asph',D['road'],.05).mesh('GND_Aspal'),'01')
mb=flat('t','conc',D['swalk'],.2)
for r in D['curb']:
    for i in range(len(r)):a,b_=r[i],r[(i+1)%len(r)];L=math.dist(a,b_);mb.add('conc',[(*a,0),(*b_,0),(*b_,.2),(*a,.2)],[(0,1,2,3)],[[(0,0),(L,0),(L,.2),(0,.2)]])
obj('GND_Trotoar',mb.mesh('GND_Trotoar'),'01')
for i,T in enumerate(D['parks']):obj(f'GND_Taman{i+1}',flat('p','grass',T,.1).mesh(f'GND_Taman{i+1}'),'01')
mb=Mb()
for l in D['lines']:
    for s in(-.17,.07):
        for a,b_ in zip(l,l[1:]):
            q=[]
            for (x,y,r),o in((a,s),(a,s+.1),(b_,s+.1),(b_,s)):q.append((x-math.sin(r)*o,y+math.cos(r)*o,.065))
            mb.add('yel',q,[(3,2,1,0)] )
for x,y,r in D['cross']:
    for i in range(10):
        o=-6.9+i*1.45;c,s=math.cos(r),math.sin(r);mb.add('wht',[(x+a*c-b_*s,y+a*s+b_*c,.066) for a,b_ in((-1.4,o),(1.4,o),(1.4,o+.7),(-1.4,o+.7))],[(0,1,2,3)])
obj('GND_Marka',mb.mesh('GND_Marka'),'01')
# properti
PR={}
def prop(n):
    def d(fn):
        mb=Mb();fn(mb,Fr(mb,(0,0),(1,0)));PR[n]=mb.mesh('PRP_'+n);return fn
    return d
def cyl(mb,k,x,y,z0,z1,r0,r1=None,n=10,cap_=True):
    r1=r0 if r1 is None else r1;v=[(x+r*math.cos(math.tau*i/n),y+r*math.sin(math.tau*i/n),z) for r,z in((r0,z0),(r1,z1)) for i in range(n)]
    mb.add(k,v,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+([tuple(range(n,2*n)),tuple(range(n-1,-1,-1))] if cap_ else []))
def tube(mb,k,pts,r,n=6,r1=None):
    r1=r1 or r;v=[]
    for i,p in enumerate(pts):
        a=Vector(pts[max(0,i-1)]);b_=Vector(pts[min(len(pts)-1,i+1)]);d=(b_-a).normalized();u=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized();w=d.cross(u);q=r+(r1-r)*i/(len(pts)-1)
        v+=[tuple(Vector(p)+(u*math.cos(math.tau*j/n)+w*math.sin(math.tau*j/n))*q) for j in range(n)]
    mb.add(k,v,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(pts)-1) for j in range(n)])
def leafball(mb,x,y,z,r,n,k='leaf',s=.3):
    v=[];f=[]
    for _ in range(n):
        d=Vector((random.gauss(0,1),random.gauss(0,1),random.gauss(0,1))).normalized();c=Vector((x,y,z))+Vector((d.x*r,d.y*r,d.z*r*.75))*R(.6,1)*(1+.18*math.sin(d.x*7+d.y*5));u=Vector((R(-1,1),R(-1,1),R(-1,1))).normalized();w=u.cross(d)
        if w.length<.1:continue
        w=w.normalized()*s*.65;u=u*s;i=len(v);v+=[tuple(c-u),tuple(c+w),tuple(c+u),tuple(c-w)];f.append((i,i+1,i+2,i+3))
    mb.add(k,v,f)
for q in range(3):
    @prop(f'palm{q}')
    def _(mb,f):
        h=(12,14,10)[q];b=(.5,-.7,.3)[q];tube(mb,'trunk',[(b*(t/6)**2,0,h*t/6) for t in range(7)],.24,8,.15)
        for i in range(40):
            dead=i>=26;a=R(0,6.28);e=R(-1.45,-1) if dead else R(-.5,1.2);l=R(1.3,1.8) if dead else R(2.3,3);p=Vector((b,0,h-(R(0,1) if dead else 0)));v=[];fc=[]
            for j in range(7):
                d=Vector((math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e)));sd=Vector((-math.sin(a),math.cos(a),0));nx=p+d*l/7
                if j:
                    for g_ in(-1,1):
                        for o in(.2,.7):
                            c=p+(nx-p)*o;w=(.68-.07*abs(j-4))*(.8 if dead else 1);tp=c+sd*g_*w+d*.35-Vector((0,0,.22));i0=len(v);v+=[tuple(c-d*.06),tuple(c+d*.06),tuple(tp)];fc.append((i0,i0+1,i0+2))
                p=nx;e-=.03 if dead else .25
            mb.add('dead' if dead else 'palm',v,fc)
for q in range(2):
    @prop(f'tree{q}')
    def _(mb,f):
        tube(mb,'trunk',[(0,0,0),(.15,0,1.6),(-.1,.1,3.6)],.26,7,.15);tube(mb,'trunk',[(.1,0,1.7),(1,.5,3)],.12,5,.07)
        for x,y,z,r,n in((0,0,4.6,2.1,620),(1.2,.6,3.9,1.4,280),(-1.1,-.5,4.1,1.5,300)) if q else((0,0,4.2,2.4,760),(.9,-.9,5,1.5,320)):leafball(mb,x,y,z,r,n)
@prop('weeds')
def _(mb,f):
    v=[];fc=[]
    for _ in range(46):
        x,y=random.gauss(0,.35),random.gauss(0,.35);a=R(0,6.3);i=len(v);v+=[(x-.03*math.cos(a),y-.03*math.sin(a),0),(x+.03*math.cos(a),y+.03*math.sin(a),0),(x+R(-.18,.18),y+R(-.18,.18),R(.2,.6))];fc.append((i,i+1,i+2))
    mb.add('grass',v[:69],fc[:23]);mb.add('dead',v[69:],[tuple(a-69 for a in q) for q in fc[23:]])
@prop('pole')
def _(mb,f):
    cyl(mb,'wood',0,0,0,10.5,.17,.12,8)
    for z,w in((9.8,1.3),(8.9,1)):f.b('wood',-.06,.06,-w,w,z,z+.13)
    cyl(mb,'rust',.32,.0,7.3,8.3,.22,n=10)
    for z,w in((9.98,1.2),(9.98,.55),(9.08,.9)):
        for s in(-1,1):f.b('conc',-.05,.05,s*w-.05,s*w+.05,z-.05,z+.1)
@prop('lamp')
def _(mb,f):cyl(mb,'iron',0,0,0,7.6,.11,.07,8);cyl(mb,'conc',0,0,0,.45,.25,n=8);tube(mb,'iron',[(0,0,7.5),(0,-.9,7.95),(0,-2.1,8)],.05,5);f.b('iron',-.16,.16,1.8,2.6,7.92,8.06);f.b('warm',-.11,.11,1.9,2.5,7.89,7.92)
@prop('traffic')
def _(mb,f):
    cyl(mb,'iron',0,0,0,6,.13,.09,8);tube(mb,'iron',[(0,0,5.9),(0,-5,6.4)],.07,6)
    for y in(2.8,4.8):
        f.b('yel',-.14,.14,y-.17,y+.17,5.2,6.2)
        for z,k in((6,'neon'),(5.7,'iron'),(5.4,'iron')):f.b(k,-.17,.17,y-.1,y+.1,z-.1,z+.1)
@prop('hydrant')
def _(mb,f):cyl(mb,'red',0,0,0,.65,.14,n=10);cyl(mb,'red',0,0,.65,.8,.17,.05,10);f.b('red',-.25,.25,-.07,.07,.4,.54);cyl(mb,'red',0,0,0,.08,.2,n=10)
@prop('bins')
def _(mb,f):
    for x,k in((-.42,'green'),(.42,'navy')):
        f.b(k,x-.3,x+.3,-.32,.32,.1,1.02);f.b('iron',x-.33,x+.33,-.36,.36,1.02,1.1)
        for y in(-.25,.25):f.b('tire',x-.26,x+.26,y-.08,y+.08,0,.16)
@prop('dumpster')
def _(mb,f):f.b('green',-1,1,-.6,.6,.15,1.3);f.b('iron',-1.04,1.04,-.64,.64,1.3,1.4);[f.b('green',u-.04,u+.04,.6,.68,.2,1.25) for u in(-.9,-.3,.3,.9)];[f.b('tire',x-.08,x+.08,y-.08,y+.08,0,.16) for x in(-.85,.85) for y in(-.45,.45)]
@prop('trash')
def _(mb,f):
    for x,y,r in((0,0,.34),(.45,.2,.28),(-.3,.38,.26),(.1,-.4,.24)):
        n=8;prev=None
        for a,b_ in((0,.5),(.5,1),(1,1.25)):
            g_=lambda t:r*math.sqrt(max(.02,1-(t-.45)**2/.7));cyl(mb,'tire',x,y,a*r*1.3,b_*r*1.3,g_(a),g_(b_),n,b_>1)
    f.b('plank',-.85,-.4,-.35,.05,0,.32)
@prop('crates')
def _(mb,f):f.b('plank',-.6,.1,-.35,.35,0,.7);f.b('plank',.15,.75,-.3,.3,0,.6);f.b('plank',-.45,.2,-.3,.3,.7,1.3);[f.b('wood',-.62,.12,.35,.37,z,z+.1) for z in(.02,.3,.58)]
@prop('pallets')
def _(mb,f):
    for i in range(6):
        z=i*.15;[f.b('plank',-.6,.6,y-.05,y+.05,z+.1,z+.13) for y in(-.45,-.22,0,.22,.45)];[f.b('wood',x-.04,x+.04,-.5,.5,z,z+.1) for x in(-.55,0,.55)]
@prop('tires')
def _(mb,f):
    for x,y,n in((0,0,5),(.68,.1,3),(.3,-.62,2)):
        for i in range(n):cyl(mb,'tire',x+R(-.03,.03),y+R(-.03,.03),i*.2,i*.2+.18,.33,n=14);
        cyl(mb,'iron',x,y,n*.2-.02,n*.2+.002,.17,n=10)
@prop('boxes')
def _(mb,f):f.b('plank',-.5,.1,-.3,.3,0,.5);f.b('plank',.15,.6,-.25,.2,0,.35);f.b('plank',-.35,.05,-.2,.2,.5,.85)
@prop('sofa')
def _(mb,f):f.b('gr',-.95,.95,-.4,.4,.1,.45);f.b('gr',-.95,.95,-.42,-.2,.45,.9);[f.b('gr',x-.12,x+.12,-.4,.42,.1,.65) for x in(-.95,.95)];[f.b('red',x-.42,x+.42,-.2,.42,.45,.55) for x in(-.43,.43)]
@prop('barrel')
def _(mb,f):cyl(mb,'rust',0,0,0,.9,.3,n=14,cap_=False);cyl(mb,'warm',0,0,.7,.72,.28,n=14);[tube(mb,'neon',[(x,y,.72),(x*.6,y*.6,z)],.09,4,.01) for x,y,z in((0,0,1.4),(.12,.08,1.2),(-.12,.05,1.15),(.02,-.13,1.1))];[cyl(mb,'rust',0,0,z,z+.04,.32,n=14,cap_=False) for z in(.28,.58)]
@prop('cart')
def _(mb,f):f.quad('bars',-.45,.45,.28,.45,.95);f.quad('bars',-.45,.45,-.28,.45,.95);f.b('chrome',-.45,.45,-.28,.28,.42,.45);[f.b('chrome',-.46,.46,y-.015,y+.015,.94,.97) for y in(-.28,.28)];f.b('red',-.62,-.57,-.28,.28,1,1.05);[f.b('chrome',x-.02,x+.02,y-.02,y+.02,.08,.95) for x in(-.44,.44) for y in(-.26,.26)];[f.b('tire',x-.06,x+.06,y-.02,y+.02,0,.12) for x in(-.44,.44) for y in(-.26,.26)]
@prop('bench')
def _(mb,f):[f.b('plank',-.9,.9,y,y+.12,.42,.47) for y in(-.2,-.04,.12)];[f.b('plank',-.9,.9,-.3,-.26,z,z+.12) for z in(.6,.78)];[f.b('iron',x-.04,x+.04,-.3,.24,0,.42) for x in(-.7,.7)];[f.b('iron',x-.04,x+.04,-.34,-.3,0,.9) for x in(-.7,.7)]
@prop('news')
def _(mb,f):[(f.b(k,x-.22,x+.22,-.2,.2,.3,1.05),f.quad('glass',x-.16,x+.16,.21,.65,.98),f.b('iron',x-.04,x+.04,-.04,.04,0,.3)) for x,k in((-.5,'red'),(0,'navy'),(.5,'gy'))]
@prop('planter')
def _(mb,f):f.b('conc',-.9,.9,-.45,.45,0,.6);f.b('dirt',-.8,.8,-.35,.35,.6,.62);leafball(mb,-.35,0,.8,.45,60,s=.16);leafball(mb,.4,0,.75,.38,50,s=.16)
@prop('busstop')
def _(mb,f):[f.b('iron',x-.05,x+.05,y-.05,y+.05,0,2.5) for x in(-1.7,1.7) for y in(-.6,.5)];f.b('iron',-1.85,1.85,-.75,.75,2.5,2.62);f.quad('glass',-1.6,1.6,-.62,.4,2.2);f.b('plank',-1.3,.7,-.5,-.1,.42,.48);[f.b('iron',x-.03,x+.03,-.4,-.2,0,.42) for x in(-1.1,.5)];f.b('go',1.62,1.72,-.5,.4,.5,2.1)
@prop('table')
def _(mb,f):f.b('plank',-.9,.9,-.4,.4,.7,.76);[f.b('plank',-.9,.9,y-.13,y+.13,.42,.47) for y in(-.72,.72)];[f.b('wood',x-.05,x+.05,-.75,.75,.34,.42) for x in(-.6,.6)];[f.b('wood',x-.05,x+.05,y-.05,y+.05,0,.7) for x in(-.6,.6) for y in(-.35,.35)]
@prop('logs')
def _(mb,f):[tube(mb,'trunk',[(-1.3,y,z),(1.3,y+.05,z)],.24,8) for y,z in((-.26,.24),(.26,.24),(0,.66))]
@prop('container')
def _(mb,f):
    f.b('rust',-3,3,-1.2,1.2,.1,2.6)
    for i in range(24):u=-2.9+i*.25;f.b('rust',u,u+.12,1.2,1.25,.2,2.5);f.b('rust',u,u+.12,-1.25,-1.2,.2,2.5)
    [f.b('iron',2.98,3.05,y-.02,y+.02,.2,2.5) for y in(-.7,-.2,.2,.7)]
@prop('barrier')
def _(mb,f):f.b('conc',-1.2,1.2,-.3,.3,0,.25);f.b('conc',-1.2,1.2,-.14,.14,.25,.95);[f.b('go',u,u+.3,-.15,.15,.6,.78) for u in(-1,-.15,.7)]
@prop('stall')
def _(mb,f):f.b('go',-1.3,1.3,-.5,.3,0,1);f.b('plank',-1.4,1.4,-.6,.5,1,1.07);[f.b('iron',x-.03,x+.03,y-.03,y+.03,0,2.4) for x in(-1.35,1.35) for y in(-.9,.5)];[f.b('gw' if i%2 else 'gr',-1.6+i*.4,-1.2+i*.4,-1.1,.9,2.4,2.46) for i in range(8)];[f.b(k,x-.12,x+.12,-.2,.05,1.07,1.3) for x,k in((-.8,'gy'),(-.3,'gr'),(.3,'green'),(.8,'plank'))]
@prop('billboard')
def _(mb,f):[f.b('rust',x-.12,x+.12,-.12,.12,0,6) for x in(-2.2,2.2)];f.b('iron',-3.4,3.4,-.15,.12,5.2,8.6);f.quad('gy',-3.3,3.3,.13,5.3,8.5);f.b('iron',-3.4,3.4,.1,.7,5.05,5.12)
@prop('laundry')
def _(mb,f):
    [cyl(mb,'iron',x,0,0,2.2,.04,n=6) for x in(-2.2,2.2)];tube(mb,'gw',[(-2.2,0,2.15),(0,0,2),(2.2,0,2.15)],.012,4)
    for u,w,h,k in((-1.8,.6,.8,'gw'),(-1,.5,.9,'gb'),(-.3,.7,.7,'gr'),(.6,.5,.9,'gw'),(1.3,.6,.75,'gt')):f.b(k,u,u+w,-.01,.01,2-h,2.02)
@prop('court')
def _(mb,f):
    f.b('courtp',-11,11,-6.5,6.5,0,.14)
    for a in((-10.5,10.5,6,6.08),(-10.5,10.5,-6.08,-6),(-10.5,-10.42,-6,6),(10.42,10.5,-6,6),(-.04,.04,-6,6)):f.b('wht',*a,.14,.15)
    for s in(-1,1):
        f.b('iron',s*10.9-.08,s*10.9+.08,-.08,.08,.14,3.6);f.b('wht',s*10.2-.03,s*10.2+.03,-.9,.9,2.8,3.9);f.b('iron',min(s*10.2,s*10.9),max(s*10.2,s*10.9),-.05,.05,3.3,3.4);v=[(s*9.9+.23*math.cos(t*.785),.23*math.sin(t*.785),3.05) for t in range(9)];tube(mb,'go',v,.02,4)
        for a,b_ in((-11.6,-2),(2,11.6)):f.quad('fence',a,b_,s*7.2,0,3)
        f.b('chrome',-11.6,11.6,s*7.2-.03,s*7.2+.03,2.97,3.03);[f.b('chrome',u-.04,u+.04,s*7.2-.04,s*7.2+.04,0,3) for u in(-11.6,-8.4,-5.2,-2,2,5.2,8.4,11.6)]
@prop('skate')
def _(mb,f):
    f.b('conc',-8.5,8.5,-5.5,5.5,0,.14)
    for s in(-1,1):
        v=[(s*(8.4-2.6*math.sin(t*pi/16)),y,.14+2*(1-math.sin(t*pi/16))**1.6) for y in(-4,4) for t in range(9)];v=[(x,y,z) for x,y,z in v];q=[(i,i+1,i+10,i+9) if s<0 else(i+9,i+10,i+1,i) for i in range(8)];mb.add('cinder',v,q);f.b('cinder',min(s*8.4,s*9.2),max(s*8.4,s*9.2),-4,4,0,2.14);f.b('iron',s*8.4-.05,s*8.4+.05,-4,4,2.1,2.2)
    f.b('conc',-1.6,1.6,-.6,.6,.14,.65);f.b('iron',-1.6,1.6,.56,.62,.62,.68);f.b('iron',-3,3,-3.03,-2.97,.6,.66);[f.b('iron',x-.03,x+.03,-3.03,-2.97,.14,.6) for x in(-2.8,0,2.8)]
@prop('picnic')
def _(mb,f):f.b('conc',-3.5,3.5,-2.6,2.6,0,.16);[f.b('wood',x-.12,x+.12,y-.12,y+.12,.16,2.7) for x in(-3.1,3.1) for y in(-2.2,2.2)];mb.add('shingle',[(-4,-3,2.6),(4,-3,2.6),(4,0,3.9),(-4,0,3.9),(-4,3,2.6),(4,3,2.6)],[(0,1,2,3),(3,2,5,4)]);[(f.b('plank',x-.9,x+.9,-.4,.4,.86,.92),f.b('wood',x-.1,x+.1,-.1,.1,.16,.86),f.b('plank',x-.9,x+.9,.6,.85,.55,.6),f.b('plank',x-.9,x+.9,-.85,-.6,.55,.6)) for x in(-1.6,1.6)]
@prop('playground')
def _(mb,f):
    f.b('dirt',-5,5,-3.5,3.5,0,.12);[tube(mb,'red',[(-4,y,0),(-3.5,0,2.6)],.05,6) for y in(-1,1)];[tube(mb,'red',[(0,y,0),(-.5,0,2.6)],.05,6) for y in(-1,1)];tube(mb,'red',[(-3.5,0,2.6),(-.5,0,2.6)],.05,6)
    for x in(-2.7,-1.3):[f.b('iron',x+a-.01,x+a+.01,-.01,.01,.55,2.6) for a in(-.22,.22)];f.b('tire',x-.27,x+.27,-.14,.14,.5,.55)
    [f.b('navy',x-.05,x+.05,y-.05,y+.05,0,2.6) for x in(2,3.4) for y in(-.7,.7)];f.b('plank',1.95,3.45,-.75,.75,1.4,1.48);mb.add('gy',[(2,-.35,1.48),(2,.35,1.48),(-.2,.35,.25),(-.2,-.35,.25)][::-1],[(0,1,2,3)]);f.b('red',1.8,3.6,-.9,.9,2.6,2.7)
def bebas(x,y,t):
    q={'container':3.2,'dumpster':1.1,'stall':1.6}.get(t,.6)
    for f,a,b_,d_ in STZ:
        dx,dy=x-f.a[0],y-f.a[1];u=dx*f.x[0]+dy*f.x[1];d=dx*f.n[0]+dy*f.n[1]-f.off
        if a-q<u<b_+q and -1<d<d_+q:return False
    return True
n0=len(D['props']);D['props']=[p for p in D['props'] if bebas(p[1],p[2],p[0])];print('dibuang dekat tangga',n0-len(D['props']))
cnt={}
for t,x,y,r,s in D['props']:
    z=.2 if t in('pole','lamp','traffic','hydrant','busstop','news','planter','bench') or(t in('bins','trash')) else .05
    if t[:4] in('tree','weed','tabl','logs','cour','skat','picn','play') or (t[:4]=='palm'):z=.08
    cnt[t]=cnt.get(t,0)+1;o=obj(f'PRP_{t}_{cnt[t]:03}',PR[t],'04',(x,y,z),r,s)
    if t=='billboard':text(Fr(Mb(),(x,y),(x+math.cos(r),y+math.sin(r))),C(['VERSUS 5','LIVE FAST','HOP OUT','COLD BEER']),0,6.95,1.7,'gk',.16,'anton',maxw=6)
gm=Mb()
for t,x,y,r,s in D['props']:
    L_={'container':(3,1.27),'barrier':(1.2,.15),'skate':(7,5.6)}.get(t)
    if not L_:continue
    c,sn=math.cos(r),math.sin(r);W_=lambda a,b_:(x+a*c-b_*sn,y+a*sn+b_*c)
    for q in((W_(-L_[0],-L_[1]),W_(L_[0],-L_[1])),(W_(L_[0],L_[1]),W_(-L_[0],L_[1]))):
        f=Fr(gm,*q)
        if t=='container':graffiti(f,2.5,.95,.2)
        elif t=='barrier':
            if random.random()<.6:text(f,word([w for w in TAGS if len(w)<6]),1.2,.5,.42,C(['gk','gr','gb','gt']),.03,C(HAND),0,0,0,1.8)
        else:f.b('cinder',0,f.L,-.3,0,0,2.9);f.b('conc',-.05,f.L+.05,-.35,.05,2.9,3);graffiti(f,2.8,1);graffiti(Fr(gm,f.P(f.L,-.3,0)[:2],f.P(0,-.3,0)[:2]),2.8,1)
obj('GRF_Properti',gm.mesh('GRF_Properti'),'03')
# bundaran
mb=Mb();cyl(mb,'conc',0,0,0,.35,16.6,n=48);cyl(mb,'grass',0,0,.3,.42,15.9,n=48);cyl(mb,'conc',0,0,.3,.46,9.6,n=48);cyl(mb,'conc',0,0,.4,1.15,6,n=40);cyl(mb,'tar',0,0,1.1,1.17,5.4,n=40);cyl(mb,'conc',0,0,1.1,2.4,1.5,1.3,8);cyl(mb,'conc',0,0,2.4,2.7,1.8,n=8)
f=Fr(mb,(0,0),(1,0));f.b('rust',-.9,.9,-.35,.35,2.7,3.1);f.b('conc',-.55,.55,-.55,.55,3.1,7.5);mb.add('conc',[(-.55,-.55,7.5),(.55,-.55,7.5),(.55,.55,7.5),(-.55,.55,7.5),(0,0,8.6)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)])
for i in range(4):
    t=i*pi/2+.4;x,y=13.8*math.cos(t),13.8*math.sin(t);q=Fr(mb,(x,y),(x-math.sin(t),y+math.cos(t)));q.b('cinder',-1.8,1.8,-.2,.2,.4,1.5);tag(Fr(mb,q.P(0,.2,0)[:2],q.P(1,.2,0)[:2]),0,.95,.8,3.2)
obj('PLZ_Bundaran',mb.mesh('PLZ_Bundaran'),'01')
# kabel
mb=Mb()
for x0,y0,r0,x1,y1,r1 in D['wires']:
    for o,z,t in((-1.2,10.1,.014),(-.55,10.1,.014),(1.2,10.1,.014),(-.9,9.2,.014),(.9,9.2,.014),(.1,7.1,.03)):
        a=(x0-math.sin(r0)*o,y0+math.cos(r0)*o);b_=(x1-math.sin(r1)*o,y1+math.cos(r1)*o);sg=R(.5,.9);tube(mb,'iron',[(a[0]+(b_[0]-a[0])*t_/8,a[1]+(b_[1]-a[1])*t_/8,z+.15-sg*4*(t_/8)*(1-t_/8)) for t_ in range(9)],t,3)
obj('KBL_Listrik',mb.mesh('KBL_Listrik'),'05')
# spawn: garasi 3 petak per tim, mobil game masuk belakangan
for s in D['spawn']:
    mb=Mb();x,y,w,h,sg=s['x'],s['y'],s['w'],s['h'],s['s'];k='t'+s['t'];f=Fr(mb,(x,y),(x+1,y));bx=x-sg*w/2
    f.b('conc',-w/2,w/2,-h/2,h/2,0,.1)
    F=Fr(mb,(x-sg*(w/2-.3),y-sg*-h/2),(x-sg*(w/2-.3),y+sg*-h/2)) if 0 else (Fr(mb,(x-w/2+.3,y+h/2),(x-w/2+.3,y-h/2)) if sg>0 else Fr(mb,(x+w/2-.3,y-h/2),(x+w/2-.3,y+h/2)))
    F=Fr(mb,F.P(F.L,0,0)[:2],F.P(0,0,0)[:2]) if 0 else F
    d=1 if (F.n[0]*sg)>0 else -1
    if d<0:F=Fr(mb,F.P(F.L,0,0)[:2],F.P(0,0,0)[:2])
    F.b('brick',0,F.L,-.3,0,0,5);F.b('frame',0,F.L,-.35,.05,5,5.15);u=F.L/2
    for i in(-1,0,1):
        c=u+i*12;F.b('shutter',c-2.4,c+2.4,.0,.08,.1,3.4)
        F.b(k,c-3.2,c+3.2,.0,8.5,4,4.18);[F.b('iron',c+q-.08,c+q+.08,8.2,8.36,.1,4) for q in(-3,3)]
        for q in(-3,2.9):F.b('wht',c+q,c+q+.1,1,9.5,.1,.115)
        text(F,'ABC'['ABC'.find('A')] if 0 else str(i+2),c,4.55,.8,k,.03,'anton')
    graffiti(F,3,1,u-9,u-3);graffiti(F,3,1,u+3,u+9);obj('SPN_Garasi_'+s['t'],mb.mesh('SPN_Garasi_'+s['t']),'01')
    for i in range(5):
        e=bpy.data.objects.new(f"SPAWN_{s['t']}{i+1}",None);e.empty_display_type='SINGLE_ARROW';e.empty_display_size=6;q=F.P(u-8+i*4,11 if w>18 else w-3,.2);e.location=[a*ST for a in q];COL['07'].objects.link(e)
    for i in(-1,0,1):e=bpy.data.objects.new(f"CAR_{s['t']}{i+2}",None);e.empty_display_type='CUBE';e.empty_display_size=5;e.location=[a*ST for a in F.P(u+i*12,5,.8)];COL['07'].objects.link(e)
for i,(x,y) in enumerate(D['zones']):e=bpy.data.objects.new(f'ZONE_{i+1}',None);e.empty_display_type='CIRCLE';e.empty_display_size=15;e.rotation_euler[0]=pi/2;e.location=(x*ST,y*ST,1);COL['07'].objects.link(e)
# gedung pusat kota di kejauhan (latar)
random.seed(3)
for i in range(26):
    x=-230+i*18+R(-4,4);y=R(262,360);w=R(16,26);h=R(28,60) if abs(x)>70 else R(70,135);mb=Mb();f=Fr(mb,(x,y),(x+1,y));f.b('bg_'+C(['white','tan','blue','brick']),-w/2,w/2,-w/2,w/2,0,h);obj(f'BG_Menara{i:02}',mb.mesh(f'BG_Menara{i:02}'),'06')
bpy.data.scenes.remove(TS)
# cahaya
W=bpy.data.worlds.new('V5_Sore');sc.world=W;W.use_nodes=True;t=W.node_tree;bg=t.nodes['Background'];bg.inputs[1].default_value=.75
g=t.nodes.new('ShaderNodeTexCoord');z=t.nodes.new('ShaderNodeSeparateXYZ');cr=t.nodes.new('ShaderNodeValToRGB');t.links.new(g.outputs['Generated'],z.inputs[0]);t.links.new(z.outputs[2],cr.inputs[0]);t.links.new(cr.outputs[0],bg.inputs[0])
E=cr.color_ramp.elements;E[0].color=(1,.58,.3,1);E[1].position=.6;E[1].color=(.12,.24,.45,1);e=E.new(.12);e.color=(.95,.62,.4,1);e=E.new(.28);e.color=(.42,.48,.58,1)
s=bpy.data.lights.new('Matahari','SUN');s.energy=5;s.angle=.015;s.color=(1,.68,.4);so=bpy.data.objects.new('Matahari',s);so.rotation_euler=(-Vector((.75,-.5,.5))).to_track_quat('-Z','Y').to_euler();COL['07'].objects.link(so)
sc.view_settings.view_transform='AgX';sc.view_settings.exposure=.75
try:sc.view_settings.look='AgX - Medium High Contrast'
except Exception:pass
def cam(n,l,tg,ln):
    c=bpy.data.cameras.new(n);c.lens=ln;c.clip_end=6000;c.clip_start=.3;o=bpy.data.objects.new(n,c);l=Vector([a*ST for a in l]);o.location=l;o.rotation_euler=(Vector([a*ST for a in tg])-l).to_track_quat('-Z','Y').to_euler();COL['07'].objects.link(o);return o
CAM=dict(atas=cam('Kamera_Atas',(-40,-345,215),(0,-12,0),34),jalan=cam('Kamera_Jalan',(-93,-6.5,2.4),(-40,-3,4),24),utara=cam('Kamera_Utara',(-19,104,2.4),(-24,60,4),24),tangga=cam('Kamera_Tangga',(0,0,3),(1,0,3),24),gang=cam('Kamera_Gang',(-60,-103,17),(-110,-90,3),24))
sc.camera=CAM['atas'];sc.render.resolution_x=1280;sc.render.resolution_y=720
tri=lambda m:sum(len(p.vertices)-2 for p in m.polygons)
tt={m.name:tri(m) for m in bpy.data.meshes if m.users};tot=0;big=[]
for o in sc.collection.all_objects:
    if o.type=='MESH':tot+=tt[o.data.name]
big=sorted(tt.items(),key=lambda a:-a[1])[:6]
STATS=dict(grafiti=HN,rep=rep,objek=len(sc.collection.all_objects),tri_total=tot,tri_unik=sum(tt.values()),terbesar=big,mesh=len(tt),properti=sum(cnt.values()))
print(STATS)
