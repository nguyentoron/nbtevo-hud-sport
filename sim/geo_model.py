from PIL import Image
W,H=250,116
def c555(v): return ((v>>10&31)*255//31,(v>>5&31)*255//31,(v&31)*255//31)
def c565(v): return ((v>>11)*255//31,(v>>5&63)*255//63,(v&31)*255//31)
def m_byte(d,plus=1,le=False):
    out=[];i=0
    g=(lambda i:d[i]|d[i+1]<<8) if le else (lambda i:d[i]<<8|d[i+1])
    while len(out)<W*H and i<len(d):
        c=d[i];i+=1;n=(c&0x7F)+plus
        if c&0x80:
            if i+2>len(d):break
            v=g(i);i+=2;out+=[v]*n
        else:
            for _ in range(n):
                if i+2>len(d):break
                out.append(g(i));i+=2
    return out
def m_word(d,plus=1,off=0,lit=False):
    out=[];i=off
    while len(out)<W*H and i+1<len(d):
        w=d[i]<<8|d[i+1];i+=2
        if w&0x8000:
            n=(w&0x7FFF)+plus
            if lit:
                for _ in range(n):
                    if i+1>=len(d):break
                    out.append(d[i]<<8|d[i+1]);i+=2
            else:
                if i+1>=len(d):break
                v=d[i]<<8|d[i+1];i+=2;out+=[v]*min(n,W*H)
        else: out.append(w)
    return out
def show(px,flip=False,xs=1,cf=c555,stride=W):
    px=(px+[0]*(W*H*2))[:stride*H*2]
    im=Image.new('RGB',(W,H))
    data=[]
    for y in range(H):
        sy=(H-1-y) if flip else y
        for x in range(W):
            data.append(cf(px[sy*stride+x//xs]))
    im.putdata(data); return im
def rowprof(im):
    im=im.convert('RGB').resize((10,58)); return [c for p in im.getdata() for c in p]
def dist(a,b): return sum(abs(x-y) for x,y in zip(a,b))/len(a)
