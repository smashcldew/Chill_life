"""湖邊場景的背景，拆成會動的圖層。用法：python art/make_backdrop.py <輸出資料夾>
畫法和專案檔案庫 design/water/hires_src/hires.py 相同，只是把雲、樹、草分開存，遊戲裡才能各自移動。
新場景要做會動的背景時，照 lake 的寫法用 grab() 把每棵樹、每朵雲抓出來，存檔名稱改成 background_<場景>。

輸出：background.png（天空和水下）、_land（遠山和遠處的樹）、_trees（一棵一棵的樹）、_plants（水草）、
_front（灌木和岸）、_grass（草葉往左、直立、往右三張）、_cloud_N，以及 backdrop_lake.json（樹、水草和雲的位置）。
"""
import sys, os, json
import numpy as np, random, math
from PIL import Image, ImageDraw
rng=np.random.default_rng(3); R=random.Random(5)
W,H=480,320
B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
K=(42,27,45)
def ramp(img,y0,y1,cols):
    """有限色數的漸層，用橫向條紋和抖動銜接"""
    n=len(cols)-1
    streak=np.repeat(rng.random((H,W//12+1)),12,axis=1)[:,:W]
    for y in range(y0,y1):
        t=(y-y0)/(y1-y0)*n
        i=np.clip(np.floor(t+(B[y%4][np.arange(W)%4]*.35+streak[y]*.65)-.5),0,n).astype(int)
        img[y]=np.array(cols)[i]
a=np.zeros((H,W,3),np.uint8)
OUT=sys.argv[1]
MARK=(1,2,3)
def grab(fn,*args):
    """在空白畫布上執行一個畫圖動作，只回傳它畫出來的部分（RGBA）。"""
    keep=a.copy(); a[:]=MARK
    fn(*args)
    m=(a!=np.array(MARK,np.uint8)).any(2)
    got=np.dstack([a,np.where(m,255,0).astype(np.uint8)]); a[:]=keep
    return got
def put(base,top):
    """把 top 疊到 base 上面。"""
    m=top[...,3]>0; base[m]=top[m]
def empty(): return np.zeros((H,W,4),np.uint8)
def store(img,name): Image.fromarray(img).save(os.path.join(OUT,name))
ramp(a,0,112,[(38,150,178),(42,166,186),(50,180,192),(70,194,200),(104,208,206),(146,220,210),(188,230,214)])
# 雲：四個色階
def cloud(cx,cy,s):
    yy,xx=np.mgrid[0:H,0:W]; f=np.full((H,W),-9.)
    for dx,dy,r in [(-26,5,11),(-13,-1,15),(3,-7,18),(19,-1,14),(33,5,10)]:
        d=1-np.hypot((xx-cx-dx*s),(yy-cy-dy*s)*1.35)/(r*s); f=np.maximum(f,d)
    f[cy+int(9*s):]=-9
    n=np.kron(rng.random((H//2,W//3+1)),np.ones((2,3)))[:H,:W]
    m=f>0
    l=(cy+9*s-yy)/(24*s)+ (n-.5)*.35 - (xx-cx)/(200*s)
    for th,c in [(-9,(206,190,168)),(.22,(232,214,180)),(.42,(248,234,200)),(.68,(255,248,226))]:
        a[m&(l>th)]=c
clouds=[]
# 每秒飄幾個像素：大朵的近，飄得快一點
for i,(cx,cy,s,speed) in enumerate([(92,44,.95,2.4),(366,54,.9,2.0),(258,30,.45,1.3)]):
    g=grab(cloud,cx,cy,s); ys,xs=np.nonzero(g[...,3]); box=(int(xs.min()),int(ys.min()),int(xs.max())+1,int(ys.max())+1)
    name="background_cloud_%d.png"%(i+1); store(g[box[1]:box[3],box[0]:box[2]],name)
    clouds.append({"sprite":name,"x":box[0],"y":box[1],"speed":speed})
# 遠山
def mountain(base,amp,seed,cols,y1):
    r=np.random.default_rng(seed); x=np.arange(W)
    h=sum(amp/(k**1.05)*np.abs(((x/ (150/k)+r.random())%1)*2-1) for k in (1,2,5,11,23))
    top=(base-h).astype(int); n=np.kron(r.random((H,W//4+1)),np.ones((1,4)))[:,:W]
    sl=np.gradient(h); sl=np.convolve(sl,np.ones(5)/5,'same')
    for i in x:
        for y in range(top[i],y1):
            v=.5+sl[i]*.45+(n[y,i]-.5)*.5-(y-top[i])*.004+ (.35 if y-top[i]<2 else 0)
            a[y,i]=cols[int(np.clip(v*len(cols),0,len(cols)-1))]
land=empty()
for args in [(98,30,4,[(70,150,176),(78,160,184),(88,172,192),(104,186,200)],112),(106,16,9,[(48,132,150),(54,142,156),(64,154,164),(80,168,172)],112)]: put(land,grab(mountain,*args))
# 針葉樹、灌木
def conifer(cx,base,h,cols,w=.27):
    for j in range(h):
        y=base-h+j; hw=(j*w)*(0.62+.38*((j%7)/6))+.6
        for x in range(int(cx-hw),int(cx+hw)+1):
            if not 0<=x<W or y<0: continue
            e=abs(x-cx)/hw
            if e>.75 and R.random()<.4: continue
            v=.55-(x-cx)/hw*.28-(j%7)/6*.32+R.uniform(-.2,.2)
            a[y,x]=cols[int(max(0,min(len(cols)-1,v*len(cols))))]
def bush(cx,base,r,cols):
    for y in range(int(base-r),base):
        for x in range(int(cx-r*1.4),int(cx+r*1.4)):
            d=math.hypot((x-cx)/1.4,y-base)/r
            if 0<=x<W and d<1-R.random()*.16:
                v=.45+(base-y)/r*.45-(x-cx)/r*.15+R.uniform(-.28,.28)-(.25 if (x*3+y*5)%11<2 else 0)
                a[y,x]=cols[int(max(0,min(len(cols)-1,v*len(cols))))]
far=[(30,104,122),(38,120,132),(50,136,142),(72,154,152)]
mid=[(20,74,84),(26,92,94),(38,112,102),(60,136,112),(96,164,124)]
near=[(18,58,62),(24,78,70),(40,102,76),(70,132,82),(118,166,92)]
warm=[(110,62,58),(150,84,60),(196,118,66),(232,160,88),(248,200,120)]
for x in range(-4,W+6,7): put(land,grab(conifer,x+R.randint(-2,2),112,R.randint(18,34),far))
trees=[]
def tree(cx,h,cols,w=.27): trees.append((cx,h,grab(conifer,cx,112,h,cols,w)))
for x in list(range(-4,W,15)): tree(x+R.randint(-4,4),R.randint(24,44),mid)
for x,h in [(8,62),(24,50),(150,56),(164,44),(334,50),(424,66),(440,82),(458,70),(474,54)]: tree(x,h,near)
for x,h in [(140,40),(346,36),(410,48)]: tree(x,h,warm,.3)
front=empty()
for x in range(0,W,17): put(front,grab(bush,x+R.randint(-5,5),112,R.randint(6,12),R.choice([near,mid,near,warm])))
# 草地與岸
keep=a.copy(); a[:]=MARK
g=[(44,104,52),(62,134,58),(84,164,64),(110,192,76),(156,216,98)]
for y in range(109,120):
    for x in range(W):
        if y<111 and R.random()<.6: continue
        v=.95-(y-109)/13+R.uniform(-.22,.22); a[y,x]=g[int(max(0,min(4,v*5)))]
for _ in range(60):
    x,y=R.randrange(W),R.randrange(112,117); a[y,x]=R.choice([(255,240,190),(244,140,160),(250,206,96)])
s=[(58,36,42),(84,52,48),(112,72,58),(142,96,72),(176,128,92)]
for y in range(119,129):
    for x in range(W):
        a[y,x]=s[0]
x=-3
while x<W:
    w=R.randint(9,20); y0=R.randint(119,121)
    for yy in range(y0,128):
        for xx in range(x,x+w-1):
            if 0<=xx<W:
                corner=(yy in(y0,127)) and xx in (x,x+w-2)
                if corner: continue
                v=.75-(yy-y0)/11-(xx-x)/w*.2+R.uniform(-.14,.14); a[yy,xx]=s[int(max(1,min(4,v*5)))]
    x+=w
tufts=[]
for x in range(0,W,2):
    if R.random()<.7: tufts.append((x,[g[R.randint(0,2)] for _ in range(118,119+R.randint(1,6))]))
m=(a!=np.array(MARK,np.uint8)).any(2)
put(front,np.dstack([a,np.where(m,255,0).astype(np.uint8)])); a[:]=keep
# 水下
ramp(a,128,H,[(46,150,112),(40,138,100),(34,122,92),(30,106,84),(26,90,76),(22,76,68),(18,62,60)])
yy,xx=np.mgrid[0:H,0:W]
def shift(mask,d): a[mask]=np.clip(a[mask].astype(int)+d,0,255)
for x0,w in [(60,22),(108,10),(230,30),(300,12),(400,24)]:
    xl=x0+(yy-168)*.45; m=(yy>166)&(xx>xl)&(xx<xl+w+(yy-168)*.12)&(B[yy%4,xx%4]>(yy-150)/150); shift(m,np.array([10,16,12]))
def rock(pts,cols,seed):
    im=Image.new('L',(W,H));ImageDraw.Draw(im).polygon(pts,fill=1);m=np.array(im)>0
    r=np.random.default_rng(seed); n=np.kron(r.random((H//2,W//5+1)),np.ones((2,5)))[:H,:W]; n2=r.random((H,W))
    top=np.where(m.any(0),m.argmax(0),H); sl=np.convolve(-np.gradient(top.astype(float)),np.ones(7)/7,'same')
    v=.38+(n-.5)*.42+(n2-.5)*.18+np.clip(sl,-1,1)[None]*.22-(yy-top[None])*.0035+np.where(yy-top[None]<3,.35,0)
    i=np.clip((v*len(cols)).astype(int),0,len(cols)-1); a[m]=np.array(cols,np.uint8)[i][m]
def hill(base,amp,seed):
    r=np.random.default_rng(seed); x=np.arange(0,W+8,8); y=base+np.cumsum(r.integers(-4,5,len(x))).clip(-amp,amp)
    return [(0,H)]+list(zip(x.tolist(),y.tolist()))+[(W+8,H)]
rock(hill(262,14,2),[(22,78,72),(25,86,77),(29,94,82)],1)
rock([(326,320),(346,262),(366,248),(392,236),(424,250),(440,284),(452,320)],[(18,58,60),(24,72,70),(32,88,80),(46,108,94),(74,138,110)],2)
rock([(10,320),(26,282),(38,268),(62,258),(86,276),(100,320)],[(18,58,60),(24,72,70),(32,88,80),(46,108,94),(74,138,110)],3)
rock(hill(296,8,7),[(14,44,50),(18,54,56),(24,66,64),(34,82,74),(56,106,88)],4)
# 水草：一棵一棵分開存，遊戲裡才能隨水流飄。每棵是 (中心 x, 根部 y, 高度, 圖)
plants=[]
def thin_weed(x,h,ph,base=305):
    for j in range(h):
        xx_=int(x+math.sin(j*.28+ph)*2.2); c=[(24,86,60),(38,116,70),(70,152,84)][min(2,int(j/h*3))]
        for q in ((0,1) if j<h*.7 else (0,)):
            if 0<=xx_+q<W: a[base-1-j,xx_+q]=c
for _ in range(34):
    x=R.randrange(W); 
    if 326<x<450: continue
    h=R.randint(10,34); ph=R.random()*6; plants.append((x,305,h,grab(thin_weed,x,h,ph)))
P=random.Random(21)
def dot2(x,y,c):
    if 0<=x<W and 0<=y<H: a[y,x]=c
def kelp(x,base,h,c):
    """昆布：一根莖，兩旁交錯長著長葉子，越往上葉子越小"""
    for j in range(h):
        dot2(x,base-1-j,c[0]); dot2(x+1,base-1-j,c[1])
    side=1
    for j in range(5,h-3,5):
        n=int(12-6*j/h)+P.randint(-1,1)
        for k in range(1,n+1):                    # 葉子中間厚、兩端尖，往外往上翹
            y=base-1-j-int(k*.55); t=max(1,round(3.2*math.sin(math.pi*(k+.6)/(n+1.6))))
            for q in range(t): dot2(x+(1 if side>0 else 0)+side*k,y+q,c[3] if q==0 and k>2 else c[2] if q<t-1 or t==1 else c[1])
        side=-side
    for k in range(5): 
        dot2(x,base-h-k+1,c[3]); dot2(x+1,base-h-k+1 if k<4 else base-h,c[2])
def feather(x,base,h,c):
    """羽毛狀的水草：中間一根細莖，兩旁是一排一排的細葉"""
    for j in range(h):
        y=base-1-j; dot2(x,y,c[1])
        n=round(6*math.sin(min(1,(h-j)/h*1.15)*math.pi*.5)) if j>3 else 0
        if j%3==0:
            for k in range(1,n+1):
                for d in (-1,1): dot2(x+d*k,y-k//2,c[3] if k==n else c[2])
        elif j%3==1:
            for k in range(1,n):
                for d in (-1,1): dot2(x+d*k,y-k//2,c[0])
def ribbon(x,base,h,c):
    """一叢帶狀的長葉，往兩旁彎"""
    for i,d in enumerate((-3,3,-2,2,-1,1,0)):
        n=int(h*(1-.13*abs(d)))-P.randint(0,3)
        for j in range(n):
            xx_=x+d+round(d*1.9*(j/h)**1.8); w=2 if j<n*.75 else 1
            for q in range(w): dot2(xx_+q,base-1-j,c[1+(i%2)+(1 if q==0 and j>n*.4 else 0)])
KELP=[(18,62,56),(22,78,62),(32,100,72),(54,126,84)]
KELP_FAR=[(18,64,64),(20,72,68),(24,84,76),(32,98,84)]
FERN=[(20,72,74),(26,88,86),(36,110,100),(62,140,118)]
WINE=[(48,52,66),(66,58,76),(88,70,88),(116,88,100)]
for fn,x,base,h,c in [(kelp,142,300,54,KELP_FAR),(kelp,286,300,60,KELP_FAR),(kelp,468,300,64,KELP_FAR),
        (feather,108,305,30,FERN),(kelp,122,306,74,KELP),(kelp,133,307,48,KELP),(ribbon,166,307,30,WINE),
        (feather,206,306,40,FERN),(feather,218,308,28,FERN),(ribbon,246,307,38,KELP),
        (kelp,300,306,46,KELP),(ribbon,312,308,24,WINE),(kelp,460,308,56,KELP),(feather,474,308,34,FERN),(ribbon,6,308,34,KELP)]:
    plants.append((x,base,h+4,grab(fn,x,base,h,c)))
store(np.dstack([a,np.full((H,W),255,np.uint8)]),"background.png")
store(land[:128],"background_land.png")
store(front[:128],"background_front.png")

# 每棵樹各佔一格。被畫面邊緣切掉的那一側用另一側補上，擺動時才不會露出缺口
def pack(items,name):
    """items 是 (中心 x, 根部 y, 高度, 半寬, 圖)。存成一張大圖，回傳每一棵在圖裡的位置和在畫面上的左上角。"""
    sheet=empty(); boxes=[]; sx=sy=row=0
    for cx,base,h,half,g_ in items:
        w=half*2+1; cell=np.zeros((h,w,4),np.uint8)
        for x in range(w):
            px=cx-half+x; mx=2*cx-px
            if 0<=px<W: cell[:,x]=g_[base-h:base,px]
            elif 0<=mx<W: cell[:,x]=g_[base-h:base,mx]
        if sx+w>W: sx=0; sy+=row+1; row=0
        sheet[sy:sy+h,sx:sx+w]=cell; boxes.append([sx,sy,w,h,cx-half,base-h]); sx+=w+1; row=max(row,h)
    store(sheet[:sy+row],name)
    return boxes
boxes=pack([(cx,112,h,int(max(1,h*.3))+2,g_) for cx,h,g_ in trees],"background_trees.png")
plant_boxes=pack([(x,base,h,14 if h>34 or i>=len(plants)-15 else 4,g_) for i,(x,base,h,g_) in enumerate(plants)],"background_plants.png")

# 草：每 8 像素一格，草葉的根不動，尖端往左、直立、往右。三張上下疊在一起，遊戲依風向選一張
CELL,GTOP,GH=8,104,22
strip=np.zeros((GH*3,W,4),np.uint8); G=random.Random(12)
blades=[(cx+G.randint(1,CELL-2),G.randint(3,6),G.choice(g[1:4]),g[4] if G.random()<.35 else g[3]) for cx in range(0,W,CELL) for _ in range(G.randint(2,3))]
for f,lean in enumerate((-1,0,1)):
    def dot(x,y,c):
        if 0<=x<W: strip[f*GH+y-GTOP,x]=(*c,255)
    for x,h,c,tip in blades:
        for j in range(h):                        # 底部兩格不動，上面才彎
            bend=lean*((j>=2)+(j>=4))
            dot(x+bend,111-j,tip if j==h-1 else c)
    for x,cols in tufts:                          # 垂在岸邊的草
        for j,c in enumerate(cols): dot(x+(lean if j>=3 else 0),118+j,c)
store(strip,"background_grass.png")
json.dump({"clouds":clouds,"trees":boxes,"plants":plant_boxes,"grass":{"cell":CELL,"y":GTOP,"height":GH}},open(os.path.join(OUT,"backdrop_lake.json"),"w"),separators=(",",":"))
