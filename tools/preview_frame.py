# python copy of tennis_draw3d and banner_text, draws frames without the board
# run make_3d.py first (it makes court3d.npy), then: python preview_frame.py
# writes docs/screens.png
import re, numpy as np
from PIL import Image
lut={}
for m in re.finditer(r"9'd(\d+): begin sy = 8'd(\d+); s = 10'd(\d+);", open('../rtl/persp_lut.sv').read()):
    lut[int(m.group(1))]=(int(m.group(2)),int(m.group(3)))
bg=np.load('court3d.npy')
def scl(u,s): return (u*s)>>8   # python >> on negatives = arithmetic, like >>> in verilog
def col_of(cy,s): return 160+scl(cy-130,s)
# banner font from banner_text.v
src=open('../banner_text.v').read()
lens={int(a):int(b) for a,b in re.findall(r"4'd(\d+): len = 4'd(\d+);",src)}
chars={(int(a),int(b)):int(c) for a,b,c in re.findall(r"\{4'd(\d+), 4'd(\d+)\}: ch = 5'd(\d+);",src)}
bits={(int(a),int(b)):int(c,2) for a,b,c in re.findall(r"\{5'd(\d+), 3'd(\d+)\}: bits = 5'b([01]+);",src)}
def banner(x,y,msg):
    if msg==0: return None
    L=lens[msg]; x0=160-L*8; TOP=116
    rx=(x-x0)&511; ry=(y-TOP)&255
    in_text = x>=x0 and rx<L*16 and y>=TOP and ry<21
    box = x+8>=x0 and x<x0+L*16+8 and y>=TOP-8 and y<TOP+29
    if not box: return None
    if in_text:
        idx=rx>>4; cx=rx&15; col=min(cx//3,4); row=min(ry//3,6)
        ch=chars.get((msg,idx),0); b=bits.get((ch,row),0)
        if cx<15 and (b>>(4-col))&1: return (7,7,7)
    return (0,0,2)
def player(X,Y,px,py,s,phase,mirror,shirt,hair,old,left=1):
    c=old
    if px-scl(5,s)<=X<=px+scl(5,s) and py-scl(13,s)<=Y<=py: c=(1,1,3)
    if px-scl(8,s)<=X<=px+scl(8,s) and py-scl(30,s)<=Y<py-scl(13,s): c=shirt
    if px-scl(5,s)<=X<=px+scl(5,s) and py-scl(41,s)<=Y<py-scl(30,s):
        c = hair if (not mirror or Y<py-scl(38,s)) else (7,5,4)
    a0,a1,b0,b1={0:(11,21,-32,-19),1:(16,26,-40,-27),2:(11,21,-27,-14),3:(-21,-11,-46,-34)}[phase]
    t0,t1=((-scl(a1,s),-scl(a0,s)) if left else (scl(a0,s),scl(a1,s)))
    rx0,rx1,ry0,ry1=px+t0,px+t1,py+scl(b0,s),py+scl(b1,s)
    if rx0<=X<=rx1 and ry0<=Y<=ry1: c=(7,7,7) if X in(rx0,rx1) or Y in(ry0,ry1) else (5,5,5)
    return c
def frame(ball_x,ball_y,ball_z,py_near,py_far,lp,rp,msg):
    out=np.zeros((240,320,3),int)
    bs_row,bs=lut[ball_x]; nrow,ns=lut[80]; frow,fs=lut[240]
    bx=col_of(ball_y,bs); gy=bs_row; by=gy-scl(ball_z,bs); br=1+(bs>>7)
    nx=col_of(py_near+16,ns); fx=col_of(py_far+16,fs)
    for Y in range(240):
        for X in range(320):
            c=tuple(bg[Y,X]); dx=X-bx; dy=Y-by; dyb=Y-gy
            if abs(dx)<=br and -(br>>1)<=dyb<=(br>>1) and Y>=25: c=(1,2,0)
            c=player(X,Y,fx,frow,fs,rp,1,(1,3,7),(2,1,0),c)
            c=player(X,Y,nx,nrow,ns,lp,0,(7,6,0),(3,2,0),c)
            if abs(dx)<=br and abs(dy)<=br and dx*dx+dy*dy<=br*br+br and Y>=25: c=(6,7,0)
            b=banner(X,Y,msg)
            if b: c=b
            out[Y,X]=c
    return out

#rally, opponent hitting, and the game banner
shots=[frame(150,105,16,120,108,3,0,0), frame(226,150,6,140,140,0,2,0), frame(140,95,0,130,110,0,0,6)]
ims=[Image.fromarray((f[25:]*255//7).astype('uint8')).resize((960,645),Image.NEAREST) for f in shots]
out=Image.new('RGB',(3*960+40,645),'white')
for i,im in enumerate(ims): out.paste(im,(i*980,0))
out.save('../docs/screens.png')
