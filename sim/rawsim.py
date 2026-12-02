import itertools
from PIL import Image
W,H=250,116
def col16(v,fmt):
    if fmt=='565': return ((v>>11)*255//31,(v>>5&63)*255//63,(v&31)*255//31)
    if fmt=='1555': return ((v>>10&31)*255//31,(v>>5&31)*255//31,(v&31)*255//31)
    if fmt=='4444': return ((v>>8&15)*17,(v>>4&15)*17,(v&15)*17)
    if fmt=='bgr565': return ((v&31)*255//31,(v>>5&63)*255//63,(v>>11)*255//31)
    if fmt=='bgr1555': return ((v&31)*255//31,(v>>5&31)*255//31,(v>>10&31)*255//31)
def dec(data,fmt,le,plus,skip,rle=True,bpp=2):
    d=data[skip:]; out=[]; i=0; T=W*H
    g=(lambda i:d[i]|d[i+1]<<8) if le else (lambda i:d[i]<<8|d[i+1])
    if not rle:
        while len(out)<T and i+1<len(d): out.append(g(i)); i+=2
    else:
        while len(out)<T and i<len(d):
            c=d[i]; i+=1; n=(c&0x7F)+plus
            if c&0x80:
                if i+2>len(d): break
                v=g(i); i+=2; out.extend([v]*n)
            else:
                for _ in range(n):
                    if i+2>len(d): break
                    out.append(g(i)); i+=2
    out=out[:T]+[0]*(T-len(out[:T]))
    im=Image.new('RGB',(W,H)); im.putdata([col16(v,fmt) for v in out]); return im
def prof(im):
    # per row: green-ness minus blue-ness
    px=list(im.convert('RGB').getdata()); p=[]
    for y in range(H):
        row=px[y*W:(y+1)*W]; gsum=sum(1 for r,g,b in row if g>b+30 and g>r); bsum=sum(1 for r,g,b in row if b>g+20)
        p.append((gsum-bsum)/W)
    return p
def corr(a,b):
    import math
    ma=sum(a)/len(a); mb=sum(b)/len(b)
    va=math.sqrt(sum((x-ma)**2 for x in a)); vb=math.sqrt(sum((x-mb)**2 for x in b))
    if va<1e-6 or vb<1e-6: return 0
    return sum((x-ma)*(y-mb) for x,y in zip(a,b))/(va*vb)
