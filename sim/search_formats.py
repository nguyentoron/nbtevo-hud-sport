import sys, glob, colorsys, warnings; warnings.filterwarnings('ignore')
sys.path.insert(0,'/home/claude/nbtevo-hud-sport/sim')
from decoders import W,H
from PIL import Image, ImageStat
def col(px,fmt):
    if fmt in('565le','565be','4444le','4444be','1555le','1555be'):
        v=(px[1]<<8|px[0]) if fmt.endswith('le') else (px[0]<<8|px[1])
        if fmt.startswith('565'): return ((v>>11)*255//31,(v>>5&63)*255//63,(v&31)*255//31, 255 if v else 0)
        if fmt.startswith('4444'): return ((v>>8&15)*17,(v>>4&15)*17,(v&15)*17,(v>>12)*17)
        return ((v>>10&31)*255//31,(v>>5&31)*255//31,(v&31)*255//31,255 if v&0x8000 else 0)
    if fmt=='abgr': return (px[3],px[2],px[1],px[0])
    if fmt=='rgba': return (px[0],px[1],px[2],px[3])
    if fmt=='argb': return (px[1],px[2],px[3],px[0])
    if fmt=='bgra': return (px[2],px[1],px[0],px[3])
    if fmt=='rgb': return (px[0],px[1],px[2],255 if any(px) else 0)
    if fmt=='bgr': return (px[2],px[1],px[0],255 if any(px) else 0)
BPP={'565le':2,'565be':2,'4444le':2,'4444be':2,'1555le':2,'1555be':2,'abgr':4,'rgba':4,'argb':4,'bgra':4,'rgb':3,'bgr':3}
def dec(data,fmt):
    b=BPP[fmt]; out=[]; i=0; T=W*H
    while len(out)<T and i<len(data):
        c=data[i]; i+=1; n=c&0x7F
        if c&0x80:
            if i+b>len(data): break
            p=col(data[i:i+b],fmt); i+=b; out.extend([p]*n)
        else:
            for _ in range(n):
                if i+b>len(data): break
                out.append(col(data[i:i+b],fmt)); i+=b
    return out[:T]
fl=lambda d: sorted(glob.glob(f'/tmp/rp/{d}/c05-*.bin'))
seq=fl('b')+fl('c')+fl('d')+fl('e')
nb,nc,nd=len(fl('b')),len(fl('c')),len(fl('d'))
snaps={nb-1:'P1',nb+nc+0:'W16',nb+nc+1:'W17',nb+nc+nd+0:'E18',nb+nc+nd+1:'E19',nb+nc+nd+2:'E20',nb+nc+nd+3:'E21'}
photos={'P1':('624fd4e4',(860,700,1265,885)),'W':('f525d902',(680,740,1395,1060)),'E18':('92fd261d',(815,645,1255,835)),
 'E19':('77690303',(785,705,1220,895)),'E20':('57e2166e',(850,735,1290,925)),'E21':('c98c70c5',(815,815,1270,1000)),'X':('904583f1',(945,715,1385,905))}
wm=ImageStat.Stat(Image.open('/mnt/user-data/uploads/f525d902-image.jpg').crop((700,780,900,1000))).mean; gain=[255/x for x in wm]
def load(k,b):
    im=Image.open(f'/mnt/user-data/uploads/{k}-image.jpg').crop(b).resize((50,24)).convert('RGB')
    return [(min(255,int(r*gain[0])),min(255,int(g*gain[1])),min(255,int(bb*gain[2]))) for r,g,bb in im.getdata()]
def feat(px):
    h=[0.0]*13
    for r,g,b in px:
        hh,ll,ss=colorsys.rgb_to_hls(r/255,g/255,b/255)
        if ll<0.15: h[12]+=1
        elif ss<0.25: h[11]+=1
        else: h[int(hh*11)%11]+=1
    t=sum(h); return [x/t for x in h]
def hatch(px):  # adjacent-row difference / adjacent-column difference
    rows=[px[y*50:(y+1)*50] for y in range(24)]
    dr=sum(sum(abs(a[i]-b[i]) for a,b in zip(rows[y][x],rows[y+1][x]) for i in range(1)) for y in range(23) for x in range(50))
    dc=sum(abs(rows[y][x][0]-rows[y][x+1][0]) for y in range(24) for x in range(49))
    return dr/(dc+1)
PH={k:load(*v) for k,v in photos.items()}
def score(fmt):
    canvas=[(0,0,0)]*(W*H); S={}
    for idx,f in enumerate(seq):
        for j,(r,g,b,a) in enumerate(dec(open(f,'rb').read()[10:],fmt)):
            if a: canvas[j]=(r,g,b)
        if idx in snaps:
            im=Image.new('RGB',(W,H)); im.putdata(canvas); S[snaps[idx]]=list(im.resize((50,24)).getdata())
    pairs=[('P1','P1'),('W16','W'),('E18','E18'),('E19','E19'),('E20','E20'),('E21','E21')]
    res={}
    for s,p in pairs:
        a,b=feat(S[s]),feat(PH[p]); res[s]=sum(abs(x-y) for x,y in zip(a,b))
    # white photo: either 16 or 17
    res['W']=min(res.pop('W16'), sum(abs(x-y) for x,y in zip(feat(S['W17']),feat(PH['W']))))
    return res
allr={}
for fmt in BPP:
    r=score(fmt); allr[fmt]=r
    print('%-7s'%fmt, ' '.join('%s=%.2f'%(k,v) for k,v in r.items()), ' TOTAL=%.2f'%sum(r.values()), flush=True)
