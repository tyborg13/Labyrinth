"""Dragon body fx on the painting's own pixel grid (6 raw px = 1 art px = 2 px at fight size).
Glow (glow_values.json) + per-element particles authored as pixel patterns."""
import warnings; warnings.filterwarnings("ignore")
from PIL import Image, ImageFilter
import numpy as np, math, json, random, sys
S="/private/tmp/claude-501/-Users-borgerding-workspace-Labyrinth/020b9ac4-7b92-4113-a7d2-bc6e802828dd/scratchpad/"
GV=json.load(open(S+"dfx/glow_values.json"))
A=6; G=1254//A; CELL=418; BG=np.array((22,20,26),float)
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
def hsv(a):
    rgb=a[...,:3]/255; mx=rgb.max(-1); mn=rgb.min(-1); d=mx-mn+1e-9
    r,g,b=rgb[...,0],rgb[...,1],rgb[...,2]
    h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))/6
    return h,d/np.maximum(mx,1e-9),mx
def key(a):
    a=a.astype(float); r,g,b=a[...,0],a[...,1],a[...,2]
    al=np.clip(1-(g-np.maximum(r,b)-30)/90,0,1)
    a[...,1]=np.where(al<1,np.minimum(g,np.maximum(r,b)),g)
    return a[...,:3],al
def pool(m):  # raw mask -> art grid (any)
    return m[:G*A,:G*A].reshape(G,A,G,A).max(axis=(1,3))
def box(x):
    return np.dstack([np.asarray(Image.fromarray(x[...,i].astype(np.float32),"F").resize((CELL,CELL),Image.BOX)) for i in range(x.shape[2])])
class Dragon:
    def __init__(s,name):
        c=GV[name]; s.c=c; s.name=name
        a=np.asarray(Image.open(S+c["comp"]).convert("RGB")).astype(float)
        rgb,al=key(a); h,sa,v=hsv(a)
        m=(al>0.8)&(h>=c["hue"][0])&(h<=c["hue"][1])&(sa>c["sat_min"])&(v>c["val_min"])
        s.mask_grid=pool(m)
        body=pool(al>0.8); s.body_grid=body
        s.body_in=np.asarray(Image.fromarray(body.astype("uint8")*255).filter(ImageFilter.MinFilter(3)))>0
        m2=np.asarray(Image.fromarray((m*255).astype("uint8")).filter(ImageFilter.MaxFilter(3)))/255.0*al
        B=c.get("halo_block",6); R=c.get("halo_radius",1)
        dil=np.asarray(Image.fromarray((m2>0).astype("uint8")*255).filter(ImageFilter.MaxFilter(2*R*B+1)))/255.0
        yy,xx=np.mgrid[0:m.shape[0],0:m.shape[1]]
        chk=(((yy//B)+(xx//B))%2==0).astype(float)
        halo=np.clip(dil-m2,0,1)*chk*c.get("halo",0.0)
        g=hexc(c["color"]); hc=hexc(c.get("halo_color",c["color"]))
        s.P=box(np.dstack([rgb*al[...,None],al]))
        s.D=box((g-rgb)*(m2*al)[...,None]+(hc-rgb)*(halo*al)[...,None])
    def glow(s,k):
        return BG*(1-s.P[...,3:4])+s.P[...,:3]+s.D*k
def level(c,t,events):
    if c["mode"]=="sine":
        p=0.5+0.5*math.sin(t*2*math.pi/c["period"]); return c["amp"]*(c["floor"]+(1-c["floor"])*p)
    k=c["amp"]*c["floor"]
    for t0,dur in events:
        u=(t-t0)/dur
        if 0<=u<1: k=max(k,c["amp"]*(1.0 if u<0.5 else 1-(u-0.5)/0.5*(1-c["floor"])))
    return k
# ---------- particle systems (draw into an art-grid RGBA layer) ----------
def put(L,x,y,col,a=1.0):
    x=int(round(x)); y=int(round(y))
    if 0<=x<G and 0<=y<G:
        L[y,x,:3]=L[y,x,:3]*(1-a)+col*a; L[y,x,3]=max(L[y,x,3],a)
EMBER=[hexc("fff4c0"),hexc("ffc850"),hexc("ff8a2a"),hexc("d8501c")]
def upper_edge(d,frac):
    b=d.body_grid; top=np.zeros_like(b)
    ys=np.argwhere(b)[:,0]; cut=ys.min()+(ys.max()-ys.min())*frac
    up=np.zeros_like(b); up[1:]=b[:-1]
    edge=b&~up; edge[int(cut):]=False; return np.argwhere(edge)
class Embers:
    def __init__(s,d,cfg,rnd):
        crack=np.argwhere(d.mask_grid); edge=upper_edge(d,0.55)
        n=int(len(crack)*cfg["edge_share"]/(1-cfg["edge_share"]))
        s.pts=np.concatenate([crack,edge[np.random.RandomState(1).choice(len(edge),min(n,len(edge)),replace=False)]]); s.rnd=rnd; s.cfg=cfg; s.list=[]; s.t=-cfg["life"][1]
        s.next=s.t
    def schedule(s,T):
        while s.next<T:
            y,x=s.pts[s.rnd.randrange(len(s.pts))]; c=s.cfg
            s.list.append(dict(t0=s.next,x=x,y=y,life=s.rnd.uniform(*c["life"]),rise=s.rnd.uniform(*c["rise"]),
              dx=s.rnd.uniform(-c["drift"],c["drift"]),ph=s.rnd.uniform(0,6.28),big=s.rnd.random()<c["big"]))
            s.next+=s.rnd.expovariate(c["rate"])
    def draw(s,L,T,frame):
        s.schedule(T)
        for p in s.list:
            u=(T-p["t0"])/p["life"]
            if not 0<=u<1: continue
            x=p["x"]+p["dx"]*u+s.cfg["sway"]*math.sin(p["ph"]+T*2*math.pi/0.9); y=p["y"]-p["rise"]*(1-(1-u)**1.6)
            ci=min(3,int(u*4)); col=EMBER[ci]
            if u>0.75 and (frame+int(p["ph"]*10))%2: continue   # dithered fade-out
            if p["big"] and u<0.5:
                for ox,oy in [(0,0),(1,0),(0,-1),(1,-1)]: put(L,x+ox,y+oy,col)
                put(L,x,y+1,EMBER[min(3,ci+1)]); put(L,x+1,y+1,EMBER[min(3,ci+1)])
            else:
                put(L,x,y,col)
                if u<0.6: put(L,x,y+1,EMBER[min(3,ci+1)])
FLAME=[["..a..","..a..",".aba.",".abb.","abcba","abcca",".bcb."],
       ["...a.","..aa.",".abа.".replace("а","a"),".abb.","abcba",".bccb",".bcb."],
       [".a...",".aa..",".aba.","abbb.","abcba","abcca",".bcb."]]
FC={"a":hexc("e8561a"),"b":hexc("ffa030"),"c":hexc("ffe88a")}
class Licks:
    def __init__(s,d,cfg,rnd):
        s.pts=np.argwhere(d.mask_grid); s.rnd=rnd; s.cfg=cfg; s.list=[]; s.next=-1
    def draw(s,L,T,frame):
        while s.next<T:
            y,x=s.pts[s.rnd.randrange(len(s.pts))]
            s.list.append(dict(t0=s.next,x=x,y=y,life=s.cfg["life"],f=s.rnd.randrange(3))); s.next+=s.rnd.expovariate(s.cfg["rate"])
        for p in s.list:
            u=(T-p["t0"])/p["life"]
            if not 0<=u<1: continue
            pat=FLAME[(p["f"]+int(T/0.1))%3]; rows=len(pat)
            show=rows if u<0.6 else max(2,int(rows*(1-(u-0.6)/0.4)))
            for j,row in enumerate(pat[rows-show:]):
                for i,ch in enumerate(row):
                    if ch in FC: put(L,p["x"]-2+i,p["y"]-show+1+j,FC[ch])
class Arcs:
    def __init__(s,d,cfg,rnd):
        s.d=d; s.inside=d.body_in; s.pts=np.argwhere(s.inside); s.rnd=rnd; s.cfg=cfg; s.list=[]; s.next=0.2
    def path(s,y,x,heading,seed):
        r=random.Random(seed); pts=[(x,y)]; h=heading
        for _ in range(r.randint(*s.cfg["steps"])):
            for _try in range(6):
                hh=h+r.uniform(-0.8,0.8); st=r.choice([2,2,3])
                nx=x+math.cos(hh)*st; ny=y+math.sin(hh)*st
                if 0<=int(ny)<G and 0<=int(nx)<G and s.inside[int(ny),int(nx)]: x,y,h=nx,ny,hh; pts.append((x,y)); break
            else: break
        return pts
    def events(s,until):
        while s.next<until:
            y,x=s.pts[s.rnd.randrange(len(s.pts))]
            s.list.append(dict(t0=s.next,y=y,x=x,h=s.rnd.uniform(0,6.28),seed=s.rnd.randrange(10**6),life=s.cfg["life"],br=s.rnd.random()<s.cfg["branch"]))
            s.next+=s.rnd.expovariate(s.cfg["rate"])
        return [(p["t0"],p["life"]) for p in s.list]
    def draw(s,L,T,frame):
        core=hexc("ffffff"); hal=hexc("5ccfff"); mid=hexc("bdf2ff")
        for p in s.list:
            u=(T-p["t0"])/p["life"]
            if not 0<=u<1: continue
            jit=int(u*p["life"]/s.cfg["rejitter"])
            seg=s.path(p["y"],p["x"],p["h"],p["seed"]+jit*7919)
            if p["br"] and len(seg)>4:
                m=seg[len(seg)//2]; seg2=s.path(m[1],m[0],p["h"]+1.2,p["seed"]+13+jit)
            else: seg2=[]
            for pl in (seg,seg2):
                cells=[]
                for (x0,y0),(x1,y1) in zip(pl,pl[1:]):
                    n=int(max(abs(x1-x0),abs(y1-y0)))+1
                    for k in range(n+1): cells.append((round(x0+(x1-x0)*k/n),round(y0+(y1-y0)*k/n)))
                for (cx,cy) in cells:
                    for ox,oy in [(1,0),(-1,0),(0,1),(0,-1)]:
                        if (cx+ox+cy+oy+frame)%2==0: put(L,cx+ox,cy+oy,hal,0.85)
                for (cx,cy) in cells: put(L,cx,cy,core if u<0.6 else mid)
class Glints:
    def __init__(s,d,cfg,rnd):
        s.pts=np.argwhere(d.mask_grid); s.top=np.concatenate([np.argwhere(d.mask_grid),upper_edge(d,0.5)]); s.rnd=rnd; s.cfg=cfg; s.g=[]; s.m=[]; s.ng=0; s.nm=-2
    def draw(s,L,T,frame):
        c=s.cfg; wh=hexc("ffffff"); cy_=hexc("9fe6ff"); pale=hexc("d8f4ff")
        while s.ng<T:
            y,x=s.pts[s.rnd.randrange(len(s.pts))]; s.g.append((s.ng,x,y)); s.ng+=s.rnd.expovariate(c["glint_rate"])
        while s.nm<T:
            y,x=s.top[s.rnd.randrange(len(s.top))]
            s.m.append(dict(t0=s.nm,x=x,y=y,life=s.rnd.uniform(*c["mote_life"]),rise=s.rnd.uniform(*c["mote_rise"]),ph=s.rnd.uniform(0,6.28)))
            s.nm+=s.rnd.expovariate(c["mote_rate"])
        for t0,x,y in s.g:
            u=(T-t0)/c["glint_life"]
            if not 0<=u<1: continue
            r=[0,1,2,2,1,0][min(5,int(u*6))]
            put(L,x,y,wh)
            for k in range(1,r+1):
                col=wh if k<r else cy_
                for ox,oy in [(k,0),(-k,0),(0,k),(0,-k)]: put(L,x+ox,y+oy,col)
        for p in s.m:
            u=(T-p["t0"])/p["life"]
            if not 0<=u<1: continue
            if u>0.7 and (frame+int(p["ph"]*10))%2: continue
            put(L,p["x"]+1.2*math.sin(p["ph"]+T*2*math.pi/1.6),p["y"]-p["rise"]*u,pale if u<0.5 else cy_)
FX={"vyraketh":[(Embers,dict(rate=14,life=(1.1,1.9),rise=(14,28),drift=4,sway=0.8,big=0.5,edge_share=0.4)),(Licks,dict(rate=3,life=0.45))],
    "zekarion":[(Arcs,dict(rate=2.6,life=0.24,rejitter=0.08,steps=(9,18),branch=0.5))],
    "iskaldra":[(Glints,dict(glint_rate=6,glint_life=0.5,mote_rate=9,mote_life=(1.6,2.4),mote_rise=(10,18)))]}
def build(name,seed=5):
    d=Dragon(name); rnd=random.Random(seed)
    systems=[cls(d,cfg,rnd) for cls,cfg in FX[name]]
    return d,systems
def render(d,systems,T,frame):
    ev=[]
    for s in systems:
        if isinstance(s,Arcs): ev=s.events(T+1)
    k=level(d.c,T,ev)
    img=d.glow(k)
    L=np.zeros((G,G,4))
    for s in systems: s.draw(L,T,frame)
    L2=np.repeat(np.repeat(L,2,0),2,1)[:CELL,:CELL]
    img=img*(1-L2[...,3:4])+L2[...,:3]*L2[...,3:4]
    return np.clip(img,0,255).astype("uint8")
if __name__=="__main__":
    names=["vyraketh","zekarion","iskaldra"]; fps=30; dur=float(sys.argv[1]); out=sys.argv[2]
    ds={n:build(n) for n in names}
    import os; os.makedirs(out,exist_ok=True)
    for f in range(int(fps*dur)):
        T=f/fps; W=CELL*3+2*20
        im=np.zeros((CELL+40,W,3),np.uint8); im[:]=BG
        for i,n in enumerate(names): im[20:20+CELL,i*(CELL+20):i*(CELL+20)+CELL]=render(*ds[n],T,f)
        Image.fromarray(im).save(f"{out}/f{f:04d}.png")
