"""Writes src/mhud_data.h (v2, smooth): the BMW-M-style rev band and fonts as 8-bit coverage (anti-aliased on black:
the HUD shows black as nothing, so edge pixels are drawn darker instead of see-through), and a car seen from above
for the tyre screen. Run: python3 gen_mhud2.py > ../nbtevo-hud-sport/src/mhud_data.h"""
import math, numpy as np
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw
W,H=250,116; SS=4
P0=(18.0,70.0); P1=(52.0,26.0); P2=(236.0,26.0); RAD=10.0; HALF=4.6; RING=1.5
def sub(a,b): return (a[0]-b[0],a[1]-b[1])
def nrm(v): l=math.hypot(*v); return (v[0]/l,v[1]/l)
d1=nrm(sub(P1,P0)); d2=nrm(sub(P2,P1))
ang=math.acos(max(-1,min(1,d1[0]*d2[0]+d1[1]*d2[1]))); cut=RAD*math.tan(ang/2)
A=(P1[0]-d1[0]*cut,P1[1]-d1[1]*cut); B=(P1[0]+d2[0]*cut,P1[1]+d2[1]*cut)
nA=(-d1[1],d1[0]); C=(A[0]+nA[0]*RAD,A[1]+nA[1]*RAD)
if abs(math.hypot(*sub(C,B))-RAD)>0.01: nA=(d1[1],-d1[0]); C=(A[0]+nA[0]*RAD,A[1]+nA[1]*RAD)
pts=[]
def addline(a,b,n):
    for i in range(n): t=i/n; pts.append((a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t))
addline(P0,A,800)
a0=math.atan2(A[1]-C[1],A[0]-C[0]); a1=math.atan2(B[1]-C[1],B[0]-C[0]); da=(a1-a0+math.pi)%(2*math.pi)-math.pi
for i in range(400): t=a0+da*i/400; pts.append((C[0]+RAD*math.cos(t),C[1]+RAD*math.sin(t)))
addline(B,P2,2400); pts.append(P2)
pts=np.array(pts); seg=np.diff(pts,axis=0); cum=np.concatenate([[0],np.cumsum(np.hypot(seg[:,0],seg[:,1]))])
tang=np.vstack([seg,seg[-1:]]); tang/=np.hypot(tang[:,0],tang[:,1])[:,None]
imid=800+200; Lmid=cum[imid]; Lend=cum[-1]
def rpm_of(s): return np.where(s<=Lmid,2000*s/Lmid,2000+6000*(s-Lmid)/(Lend-Lmid))
def s_of(r): return Lmid*r/2000 if r<=2000 else Lmid+(r-2000)/6000*(Lend-Lmid)
tree=cKDTree(pts)
# sub-samples
ys,xs=np.mgrid[0:H*SS,0:W*SS]; sx=(xs+0.5)/SS; sy=(ys+0.5)/SS
q=np.stack([sx.ravel(),sy.ravel()],1)
d,idx=tree.query(q)
t=tang[idx]; off=(q[:,0]-pts[idx,0])*(-t[:,1])+(q[:,1]-pts[idx,1])*t[:,0]
s=cum[idx]; r=rpm_of(s)
inb=(d<=HALF)
inb&=~((idx<3)&(q[:,1]>P0[1]+0.9))          # flat cut at the bottom of the slant
inb&=~((idx>=len(pts)-2)&(q[:,0]>P2[0]))     # square end at 8000
inb&=~(np.abs(r-2000)<25)&True | (d>HALF-RING) # the 2000 cut only through the inside
ring=inb&(d>HALF-RING); inner=inb&~ring; stripe=inner&(np.abs(off)<0.8)
def acc(m): return m.reshape(H,SS,W,SS).sum(axis=(1,3))*255//(SS*SS)
RING_A=acc(ring); IN_A=acc(inner); ST_A=acc(stripe)
# rpm per pixel (its centre, nearest point)
pc=np.stack([(np.arange(W)[None,:]+0.5).repeat(H,0).ravel(),(np.arange(H)[:,None]+0.5).repeat(W,1).ravel()],1)
_,pi=tree.query(pc); RP=np.clip(np.round(rpm_of(cum[pi])/40),0,200).astype(int).reshape(H,W)+1
band=(RING_A+IN_A)>0; RP=np.where(band,RP,0)
# static: ticks (white) and the foot (grey), drawn smooth
st=Image.new('L',(W*SS,H*SS),0); sd=ImageDraw.Draw(st); ft=Image.new('L',(W*SS,H*SS),0); fd=ImageDraw.Draw(ft)
TICKX={}
for rr in (4000,6000,8000):
    ss=s_of(rr); i=int(np.argmin(np.abs(cum-ss))); x=pts[i,0] if rr<8000 else P2[0]
    TICKX[rr]=int(round(x))
    sd.rectangle([ (x-1.0)*SS,(P2[1]-HALF-3)*SS,(x+0.6)*SS,(P2[1]+HALF+3)*SS ],fill=255)
fy=P0[1]+0.9
fd.rectangle([(P0[0]-14)*SS,(fy-1.4)*SS,(P0[0]+2)*SS,fy*SS],fill=255)
TK=np.array(st.resize((W,H),Image.BOX)); FT=np.array(ft.resize((W,H),Image.BOX))
FT=np.where(band,0,FT)
# ---- squared fonts (outer corners round, inner square) as coverage
SEG={'0':'abcdef','1':'1','2':'abged','3':'abcdg','4':'fgbc','5':'afgcd','6':'afedcg','7':'abc','8':'abcdefg','9':'abcdfg',
     'N':'febcN','R':'afebgR','P':'afebg','D':'abcdef','M':'febcM','S':'afgcd','-':'g','C':'afed','O':'abcdef','F':'afeg',
     'E':'afegd','T':'aT','K':'feK','+':'+',' ':'','.':'.'}
def glyph(ch,h,w,t):
    S=8; Wd=w*S; Hd=h*S; T=t*S
    if ch=='1': Wd=int(w*0.62*S)
    if ch==' ': Wd=int(w*0.5*S)
    if ch=='M': Wd=int(w*1.25*S)
    if ch=='.': Wd=T
    im=Image.new('L',(Wd,Hd),0); dr=ImageDraw.Draw(im); segs=SEG[ch]; m=Hd//2
    def rect(x0,y0,x1,y1): dr.rectangle([x0,y0,x1-1,y1-1],fill=255)
    def line(a,b): dr.line([a,b],fill=255,width=int(T*1.05))
    if 'a' in segs: rect(0,0,Wd,T)
    if 'd' in segs: rect(0,Hd-T,Wd,Hd)
    if 'g' in segs: rect(0 if ch!='3' else Wd//4,m-T//2,Wd,m-T//2+T)
    if 'f' in segs: rect(0,0,T,m+T//2)
    if 'e' in segs: rect(0,m-T//2,T,Hd)
    if 'b' in segs: rect(Wd-T,0,Wd,m+T//2)
    if 'c' in segs: rect(Wd-T,m-T//2,Wd,Hd)
    if '1' in segs: rect(Wd-T,0,Wd,Hd); rect(0,0,Wd,T)
    if 'N' in segs: line((T//2,T//2),(Wd-T//2,Hd-T//2))
    if 'R' in segs: dr.rectangle([Wd-T,m+T//2,Wd,Hd],fill=0); line((Wd//2,m),(Wd-T//2,Hd))
    if 'M' in segs: line((T//2,T//2),(Wd//2,m+T)); line((Wd-T//2,T//2),(Wd//2,m+T))
    if 'T' in segs: rect(Wd//2-T//2,0,Wd//2-T//2+T,Hd)
    if 'K' in segs: line((T,m),(Wd-T//2,T//4)); line((T,m),(Wd-T//2,Hd-T//4))
    if '+' in segs: rect(Wd//2-T//2,Hd//6,Wd//2-T//2+T,Hd*5//6); rect(0,m-T//2,Wd,m-T//2+T)
    if '.' in segs: rect(0,Hd-T,T,Hd)
    rad=int(T*0.9)
    if ch not in '1+-T .':
        mask=Image.new('L',(Wd,Hd),0); md=ImageDraw.Draw(mask); md.rounded_rectangle([0,0,Wd-1,Hd-1],radius=rad,fill=255)
        if ch in 'PRNMKEFD': md.rectangle([0,0,rad,Hd-1],fill=255)
        im=Image.composite(im,Image.new('L',(Wd,Hd),0),mask)
    sm=im.resize((max(1,Wd//S),Hd//S),Image.BOX)
    return sm.size[0],sm.size[1],list(sm.tobytes())
# ---- the car from above (tyre screen): body, glass, mirrors; 44 x 100
def car():
    S=8; w,h=44,100; im=Image.new('L',(w*S,h*S),0); d=ImageDraw.Draw(im)
    # body: rounded, a little narrower at the nose and tail
    d.rounded_rectangle([5*S,2*S,39*S,98*S],radius=13*S,fill=150)
    d.polygon([(5*S,30*S),(1*S,34*S),(1*S,40*S),(5*S,40*S)],fill=0)
    # mirrors
    d.rounded_rectangle([1*S,33*S,6*S,38*S],radius=2*S,fill=150); d.rounded_rectangle([38*S,33*S,43*S,38*S],radius=2*S,fill=150)
    # windscreen, roof, rear glass (darker = dimmer on the HUD)
    d.polygon([(10*S,30*S),(34*S,30*S),(31*S,42*S),(13*S,42*S)],fill=45)
    d.rounded_rectangle([12*S,44*S,32*S,70*S],radius=3*S,fill=95)
    d.polygon([(13*S,72*S),(31*S,72*S),(33*S,82*S),(11*S,82*S)],fill=45)
    # bonnet lines
    d.line([(14*S,8*S),(13*S,27*S)],fill=110,width=S); d.line([(30*S,8*S),(31*S,27*S)],fill=110,width=S)
    sm=im.resize((w,h),Image.BOX); return w,h,list(sm.tobytes())
out=['/* generated by design/gen_mhud2.py: the smooth BMW-M-style bitmap HUD (8-bit coverage) */','#ifndef MHUD_DATA_H','#define MHUD_DATA_H']
rows=[y for y in range(H) if band[y].any() or TK[y].any() or FT[y].any()]; Y0,Y1=min(rows),max(rows)+1
out.append('#define MH_Y0 %d\n#define MH_Y1 %d'%(Y0,Y1))
out.append('#define MH_TICK4 %d\n#define MH_TICK6 %d\n#define MH_TICK8 %d\n#define MH_BEND_X %d\n#define MH_BAND_Y %d\n#define MH_FOOT_X %d\n#define MH_FOOT_Y %d'%(TICKX[4000],TICKX[6000],TICKX[8000],int(P1[0]),int(P2[1]),int(P0[0]),int(P0[1])))
def arr(name,a):
    out.append('static const unsigned char %s[%d][%d] = {'%(name,Y1-Y0,W))
    for y in range(Y0,Y1): out.append('{'+','.join(str(int(v)) for v in a[y])+'},')
    out.append('};')
arr('mh_rpm',RP); arr('mh_ring',RING_A); arr('mh_in',IN_A); arr('mh_stripe',ST_A); arr('mh_tick',TK); arr('mh_foot',FT)
out.append('struct mhglyph { char c; unsigned char w, h; const unsigned char *a; };')
def font(name,chars,h,w,t):
    gl=[glyph(c,h,w,t) for c in chars]
    for i,(w2,h2,b) in enumerate(gl): out.append('static const unsigned char %s_%d[] = {%s};'%(name,i,','.join(map(str,b))))
    out.append('static const struct mhglyph %s[] = {'%name)
    for i,c in enumerate(chars): out.append('    {%r, %d, %d, %s_%d},'%(c,gl[i][0],gl[i][1],name,i))
    out.append('};')
font('mh_big','0123456789NRPDMS-',42,27,7)
font('mh_lab','0123456789-C',9,6,2)
font('mh_txt','SPORT+CMFEOKD12 ',11,7,2)
font('mh_mid','0123456789.-',20,12,3)
cw,ch,cb=car(); out.append('#define MH_CAR_W %d\n#define MH_CAR_H %d\nstatic const unsigned char mh_car[] = {%s};'%(cw,ch,','.join(map(str,cb))))
out.append('#endif'); print('\n'.join(out))
