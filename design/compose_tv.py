from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter, ImageStat
import glob
FB='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
names=['P SPORT','ECO PRO','3 ô sáng','7 ô sáng','đỏ hết: sang số','số 3, SPORT+']
fs=sorted(glob.glob('/tmp/tv/tv*.png'))
def rle(im):
    px=[tuple(p) for p in im.convert('RGB').getdata()]; px=[(0,0,0,0) if p==(0,0,0) else p+(255,) for p in px]
    out=0;i=0;n=len(px)
    while i<n:
        r=1
        while i+r<n and r<127 and px[i+r]==px[i]: r+=1
        if r>=2: out+=5;i+=r
        else:
            l=0
            while i+l<n and l<127 and not (i+l+1<n and px[i+l+1]==px[i+l]): l+=1
            l=max(l,1); out+=1+4*l; i+=l
    return out+8
base=Image.open('/tmp/warn.png').convert('RGB')
reg=(920,215,1215,395)
patch=base.crop((reg[0],400,reg[2],400+reg[3]-reg[1])).transpose(Image.FLIP_TOP_BOTTOM)
ring=ImageStat.Stat(base.crop((reg[0]-40,reg[1]-40,reg[0],reg[3]))).mean; pm=ImageStat.Stat(patch).mean
patch=Image.merge('RGB',[patch.getchannel(i).point(lambda v,r=ring[i]/max(1,pm[i]):min(255,int(v*r))) for i in range(3)])
m=Image.new('L',patch.size,0); ImageDraw.Draw(m).rounded_rectangle([6,6,patch.width-6,patch.height-6],25,fill=255); m=m.filter(ImageFilter.GaussianBlur(10))
base.paste(patch,reg[:2],m)
k=2.3; tiles=[]
for f,n in zip(fs,names):
    im=Image.open(f); b=base.copy(); big=im.resize((int(184*k),int(89*k)),Image.BICUBIC).filter(ImageFilter.GaussianBlur(0.7))
    x,y=700,150; b.paste(ImageChops.lighter(b.crop((x,y,x+big.width,y+big.height)),big),(x,y))
    t=b.crop((250,60,1450,580)); ImageDraw.Draw(t).text((16,10),f'{n}   ({rle(im)/1000:.1f} KB)',font=ImageFont.truetype(FB,36),fill=(255,220,120))
    tiles.append(t.resize((600,260),Image.LANCZOS))
board=Image.new('RGB',(1210,3*265+5),(20,22,24))
for i,t in enumerate(tiles): board.paste(t,(5+(i%2)*605,5+(i//2)*265))
board.save('/home/claude/hud-sport-tv-style.png')
