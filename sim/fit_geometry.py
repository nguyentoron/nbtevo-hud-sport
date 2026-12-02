exec(open('/tmp/m.py').read())
from PIL import Image
def cfj(v):  # Fujitsu GDC 16 bpp: R[15:11] G[10:6] B[4:0] (bit 5 unused)
    return ((v>>11&31)*255//31,(v>>6&31)*255//31,(v&31)*255//31)
def load(k): return Image.open(k).convert('RGB')
photos=[load('/tmp/p3_c52ab4bc.png')]+[load('/tmp/q_'+k+'.png') for k in ['12b07185','75596e56','98ea45af','1fa09c91']]
streams=[open('/tmp/rawe/c05-000.bin','rb').read()[10:]]+[open('/tmp/rawf/c05-%03d.bin'%k,'rb').read()[10:] for k in range(4)]
dec=[m_byte(s,1,False) for s in streams]
def cls(p):
    r,g,b=p; mx=max(p); mn=min(p)
    if mx<70: return 'k'
    if mn>140: return 'w'
    if g>=r and g>=b: return 'g'
    if b>=r and b>=g: return 'b'
    return 'r'
GX,GY=10,6
def grid(im): return [cls(p) for p in im.resize((GX,GY)).getdata()]
PG=[grid(p) for p in photos]
res=[]
for cfname,cf in (('fujitsu555',cfj),('rgb555',c555),('rgb565',c565)):
 for stride in (250,):
  for dirv in (0,1):           # 1: vertical order (column-major)
   for mir in (0,1,2,3):        # 1 x-mirror, 2 y-mirror, 3 both
    for colh in (116,250,125,232):   # column length when vertical
     if not dirv and colh!=116: continue
     score=tot=0
     for d,pg in zip(dec,PG):
      g=[]
      for gy in range(GY):
       for gx in range(GX):
        X=int((gx+0.5)*250/GX); Y=int((gy+0.5)*116/GY)
        if mir&1: X=249-X
        if mir&2: Y=115-Y
        i = X*colh+Y if dirv else Y*stride+X
        g.append(cls(cf(d[i])) if 0<=i<len(d) else 'k')
      for a,b in zip(g,pg):
        if b=='k': continue
        tot+=1; score+=(a==b)
     res.append((score/tot,cfname,dirv,mir,colh))
res.sort(reverse=True)
for r in res[:10]: print('%.2f colours=%s vertical=%d mirror=%d colh=%d'%r)
