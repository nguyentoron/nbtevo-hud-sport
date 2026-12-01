import sys, glob; sys.path.insert(0,'/home/claude/nbtevo-hud-sport/sim')
import decoders
from decoders import colour, W, H
from PIL import Image, ImageDraw

def decode_px(data, bpp, fmt):
    out=[]; i=0; total=W*H
    while len(out)<total and i<len(data):
        c=data[i]; i+=1; n=c&0x7F
        if c&0x80:
            if i+bpp>len(data): break
            p=colour(data[i:i+bpp],fmt); i+=bpp; out.extend([p]*n)
        else:
            for _ in range(n):
                if i+bpp>len(data): break
                out.append(colour(data[i:i+bpp],fmt)); i+=bpp
    return out[:total]

def files(d): return sorted(glob.glob(f'/tmp/rp/{d}/c05-*.bin'))
seq=[('b',f) for f in files('b')]+[('c',f) for f in files('c')]+[('d',f) for f in files('d')]+[('e',f) for f in files('e')]
snap_at={len(files('b'))-1:'P1 rev (muc 20)'}
nb,nc=len(files('b')),len(files('c'))
snap_at[nb+nc+0]='16 trang 32'; snap_at[nb+nc+1]='17 trang 16'
base=nb+nc+len(files('d'))
for k,nm in enumerate(['18 do 32','19 do 16','20 nua 32','21 nua 16']): snap_at[base+k]=nm
hyp=[('RLE32 ABGR',4,'abgr'),('RLE32 RGBA',4,'rgba'),('RLE16 565 BE',2,'rgb565be'),('RLE16 565 LE',2,'rgb565le'),('RLE16 4444 BE',2,'argb4444be'),('RLE16 4444 LE',2,'argb4444le')]
cols=list(snap_at.values())
G=Image.new('RGB',(130+len(cols)*(W+6),40+(len(hyp)+1)*(H+20)),(25,25,25)); d=ImageDraw.Draw(G)
photos={'P1 rev (muc 20)':('624fd4e4',(860,700,1265,885)),'16 trang 32':('f525d902',(680,740,1395,1060)),'17 trang 16':('f525d902',(680,740,1395,1060)),
 '18 do 32':('92fd261d',(815,645,1255,835)),'19 do 16':('77690303',(785,705,1220,895)),'20 nua 32':('57e2166e',(850,735,1290,925)),'21 nua 16':('c98c70c5',(815,815,1270,1000))}
for ci,nm in enumerate(cols):
    d.text((130+ci*(W+6)+2,4),nm,fill=(255,230,120))
    k,b=photos[nm]; G.paste(Image.open(f'/mnt/user-data/uploads/{k}-image.jpg').crop(b).resize((W,H)),(130+ci*(W+6),20))
d.text((4,20+H//2),'ANH THAT',fill=(255,255,255))
for ri,(hn,bpp,fmt) in enumerate(hyp):
    canvas=[(0,0,0)]*(W*H)
    y=20+(ri+1)*(H+20)
    d.text((4,y+H//2),hn,fill=(120,230,255))
    for idx,(grp,f) in enumerate(seq):
        px=decode_px(open(f,'rb').read()[10:],bpp,fmt)
        for j,(r,g,b,a) in enumerate(px):
            if fmt.startswith('rgb565'):
                if r or g or b: canvas[j]=(r,g,b)
            elif a: canvas[j]=(r,g,b)
        if idx in snap_at:
            ci=cols.index(snap_at[idx]); im=Image.new('RGB',(W,H)); im.putdata(canvas); G.paste(im,(130+ci*(W+6),y))
G.save('/home/claude/replay.png'); print('ok',G.size)

# ---- scoring: every photo against every hypothesis' snapshot at the same moment
import colorsys, math
def feat(im):
    im=im.convert('RGB').resize((50,24))
    h=[0.0]*13
    for r,g,b in im.getdata():
        hh,ll,ss=colorsys.rgb_to_hls(r/255,g/255,b/255)
        if ll<0.18: h[12]+=1          # dark / transparent
        elif ss<0.25: h[11]+=1        # white / grey
        else: h[int(hh*11)%11]+=1
    t=sum(h); return [x/t for x in h]
def dist(a,b): return sum(abs(x-y) for x,y in zip(a,b))
