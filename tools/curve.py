#!/usr/bin/env python3
"""Prints sporthud.c's k_px / k_py / k_cr: the large layout's rev line (0.1 px of the 126 x 77 buffer). A slant from A to
B, a quadratic corner (control Q) to C, flat to D; four edges offset at right angles (mitred): 0, CW, CBH - CW, CBH."""
import math
A=(160,370); B=(215,220); C=(300,100); D=(960,100); Q=(259,100); BH, W = 70, 18
pts=[A,B]+[((1-t)**2*B[0]+2*(1-t)*t*Q[0]+t*t*C[0], (1-t)**2*B[1]+2*(1-t)*t*Q[1]+t*t*C[1]) for t in [i/6 for i in range(1,7)]]+[D]
L=[0]
for i in range(1,len(pts)): L.append(L[-1]+math.dist(pts[i-1],pts[i]))
rp=[round(2000*L[i]/L[7]) for i in range(8)]+[7000]
ns=[]
for i in range(len(pts)):
    ds=([(pts[i][0]-pts[i-1][0],pts[i][1]-pts[i-1][1])] if i else [])+([(pts[i+1][0]-pts[i][0],pts[i+1][1]-pts[i][1])] if i<len(pts)-1 else [])
    nx=sum(dy/math.hypot(dx,dy) for dx,dy in ds); ny=sum(-dx/math.hypot(dx,dy) for dx,dy in ds); l=math.hypot(nx,ny); nx/=l; ny/=l
    if len(ds)==2:
        dx,dy=ds[0]; l=math.hypot(dx,dy); m=nx*dy/l-ny*dx/l; nx/=m; ny/=m
    ns.append((nx,ny))
for d in (0,W,BH-W,BH): print([(round(p[0]+n[0]*d),round(p[1]+n[1]*d)) for p,n in zip(pts,ns)])
print(rp)
