"""Silvermoon. Hand-authored procedural sculpture in the coordinates of the user's A painting.
No reference image is used as a mesh, colour map, depth map, or render backdrop.
"""
import math,sys,os,json
from pathlib import Path
from math import pi,sin,cos,sqrt,atan2
import numpy as np
from collections import defaultdict,Counter
A=np.array
def unit(x):
    q=np.asarray(x,dtype='f8')
    return q/np.maximum(np.linalg.norm(q,axis=-1,keepdims=True),1e-10)
def L(x):return np.linalg.norm(x,axis=-1)
def smooth(x):
    x=np.clip(x,0.,1.)
    return x*x*(3-2*x)
def cr(knots,t):
    # Continuous cubic interpolation with linear extrapolation at the ends.
    k=np.asarray(knots,dtype=float)
    a=np.concatenate(([2*k[0]-k[1]],k,[2*k[-1]-k[-2]]))
    s=np.clip(np.asarray(t,dtype=float),0.,1.)*(len(k)-1)
    i=np.minimum(s.astype(int),len(k)-2)
    u=(s-i)[...,None]
    p,q,r,b=[a[i+j] for j in range(4)]
    return q+.5*u*((r-p)+u*((2*p-5*q+4*r-b)+u*(3*(q-r)+b-p)))
def point(x,y,z=0):return np.array([x,y,z],float)
def ell(a):return np.array([cos(a),sin(a),0.])
U,V=.974818,.223003
U=math.sqrt(1.-V*V)
S=.001548
AX=A([U,V,0.]);UP=A([V,-U,0.]);E=A([0.,0.,1.])
CENTER=point(636.60,1095.)
P=np.array([[U,0,V],[V,0,-U],[0,-1,0]],float)
def world(p):return (np.asarray(p)-CENTER)@P*S
def pole(h,r=0.,phi=0.):return CENTER+h*UP+r*(cos(phi)*AX+sin(phi)*E)
def area2d(v):
    return np.sum(v[:,0]*np.roll(v[:,1],-1)-v[:,1]*np.roll(v[:,0],-1))*.5
def grid(n):return np.linspace(0.,1.,n+1)
class Group:
    def __init__(self,title):
        self.name=title;self.v=[];self.f=[];self.uv=[];self.mat=[];self.smooth=[];self.count=0
    def add(self,p,f,uv,mat,shade):
        off=len(self.v)
        self.v.extend(p)
        self.f.extend([tuple(i+off for i in face) for face in f])
        self.uv.extend(uv);self.mat.extend(mat);self.smooth.extend(shade);self.count+=1
class Sculpture:
    def __init__(self,lod=0):
        self.lod=lod;self.groups={};self.labels=[]
    def res(self,hi,lo,far=None):return [hi,lo,far if far else max(3,lo//2)][self.lod]
    def group(self,n):
        if n not in self.groups:self.groups[n]=Group(n)
        return self.groups[n]
    def loft(self,name,R,material,smooth=True,triangulate=False,cap=True,closed=False,ends=None):
        R=np.asarray(R,float);m,n,c=R.shape
        assert c==3 and m>=2 and n>=3 and np.isfinite(R).all(),name
        p=R.reshape(-1,3);faces=[];uv=[];mats=[];flags=[]
        def poly(ids,q,mat,sm):
            faces.append(ids);uv.append(q);mats.append(mat);flags.append(sm)
        for j in range(m if closed else m-1):
            for i in range(n):
                a=j*n+i;b=j*n+(i+1)%n;d=((j+1)%m)*n+i;c=((j+1)%m)*n+(i+1)%n
                u0=i/n;u1=(i+1)/n
                v0=j/(m if closed else m-1);v1=(j+1)/(m if closed else m-1)
                q=[(u0,v0),(u1,v0),(u1,v1),(u0,v1)]
                # Keep deterministic diagonals for crystal cuts; each strip has authored materials.
                if triangulate:
                    pairs=((0,1,3),(1,2,3)) if (i+j)%2 else ((0,1,2),(0,2,3))
                    for k,order in enumerate(pairs):
                        mat=material(j,i,k) if callable(material) else material
                        sm=smooth(j,i) if callable(smooth) else smooth
                        poly(tuple([a,b,c,d][x] for x in order),[q[x] for x in order],mat,sm)
                else:
                    mat=material(j,i,0) if callable(material) else material
                    sm=smooth(j,i) if callable(smooth) else smooth
                    poly((a,b,c,d),q,mat,sm)
        if cap and not closed:
            for j in (0,m-1):
                order=list(range(n));order=order[::-1] if j==0 else order
                ids=tuple(j*n+i for i in order)
                coords=[(.5+.46*cos(2*pi*i/n),.5+.46*sin(2*pi*i/n)) for i in order]
                mat=material(max(0,j-1),0,0) if callable(material) else material
                if ends in ('petal','shield'):
                    # Bridge the two curved sides of a thin shell without fanning across empty space.
                    if ends=='petal':runs=[(i,i+1,n-2-i,n-1-i) for i in range(n//2-1)]
                    else:
                        runs=[(0,1,n-1)]+[(i,i+1,n-1-i,n-i) for i in range(1,n//2-1)]+[(n//2-1,n//2,n//2+1)]
                    for run in runs:
                        idx=run if j else run[::-1]
                        poly(tuple(j*n+i for i in idx),[(.5+.46*cos(2*pi*i/n),.5+.46*sin(2*pi*i/n)) for i in idx],mat,False)
                elif n<=4:poly(ids,coords,mat,False)
                else:
                    # Fan triangles use a distinct centre to avoid long, ill-conditioned n-gons.
                    mid=len(p);p=np.vstack((p,R[j].mean(0)))
                    for k,ix in enumerate(ids):
                        k1=(k+1)%n
                        poly((ix,ids[k1],mid),[coords[k],coords[k1],(.5,.5)],mat,False)
        group=self.group(name)
        group.add(p.tolist(),faces,uv,mats,flags)
    def tube(self,name,knots,mat,steps=None,sides=None,flat=1.,ribs=0,twist=0.,gain=.1,detail=None,phase=0.,thickness=None):
        # knots contain reference x,y, front depth and radius. Tangents are three-dimensional.
        seg=steps if steps else self.res(max(12,len(knots)*4),max(6,len(knots)*2),max(4,len(knots)))
        N=sides if sides else self.res(12,7,5);t=grid(seg)
        vals=cr(knots,t);p=vals[:,:3];r=np.maximum(vals[:,3],.045)
        tangent=unit(np.gradient(p,axis=0))
        a=unit(np.cross(tangent,E));b=unit(np.cross(a,tangent))
        phi=np.arange(N)*2*pi/N
        th=phi[None,:]
        u=t[:,None]
        rr=r[:,None]*(1.+gain*np.cos(ribs*(th-twist*u*2*pi+phase)) if ribs else 1.)
        if detail:rr=rr*detail(u,th)
        R=p[:,None,:]+a[:,None,:]*(rr*np.cos(th))[:,:,None]+b[:,None,:]*(rr*np.sin(th)*flat)[:,:,None]
        self.loft(name,R,mat,True)
        return R
    def bead(self,name,position,radii,material,samples=None):
        a,b,c=radii;u=grid(self.res(10,5,4))*.976*pi+.012*pi
        angles=np.arange(samples or self.res(14,7,5))*2*pi/(samples or self.res(14,7,5))
        R=np.array([[position+point(a*cos(t)*sin(k),b*sin(t)*sin(k),c*cos(k)) for t in angles] for k in u])
        self.loft(name,R,material)
    def sheet(self,name,B,mat,loops,steps=40,triangulate=False,smooth=True):
        # Each cross section spans a sculpted outer and inner rail, with an independent lens depth.
        a=cr(B,grid(steps))
        R=[]
        for j,row in enumerate(a):
            outer,inner,amplitude=row[:2],row[2:4],max(.07,row[4]);centre=row[5] if len(row)>5 else 0.
            ring=[]
            for frac,h in loops:
                q=outer+(inner-outer)*frac
                ring.append([q[0],q[1],centre+amplitude*h])
            R.append(ring)
        self.loft(name,R,mat,smooth,triangulate)
        return np.array(R)
    def outline(self,name,pts,mat,front,back=.4,width=1.,height=1.,n=None):
        for sign in (1,-1):
            knots=[(a,b,sign*(d if front==None else front),max(.08,r*width)) for a,b,d,r in pts]
            self.tube(name,knots,mat,steps=n,flat=height,sides=self.res(8,5,4))
    def ringed(self,name,hdata,mat,steps=None,sides=None,flutes=0,amp=.1,tw=.0,phase=.0):
        n=sides or self.res(32,16,10);S1=steps or self.res(len(hdata)*3,len(hdata)+1,len(hdata)-1)
        q=cr(hdata,grid(S1));R=[]
        for j,(h,r) in enumerate(q):
            ring=[]
            for i in range(n):
                phi=2*pi*i/n
                ring.append(pole(h,max(.1,r)*(1+amp*cos(flutes*(phi+tw*j/S1)+phase) if flutes else 1),phi))
            R.append(ring)
        self.loft(name,R,mat,True)
    def spiral(self,name,h0,h1,r0,r1,angle,turns,w,thick,mat,steps=0,sides=0,offset=0.,show=None):
        n=steps or self.res(80,32,16);count=sides or self.res(10,6,4)
        def curve(t):
            phi=angle+turns*t*pi*2
            rad=r0+(r1-r0)*t
            return pole(h0+(h1-h0)*t,rad,phi)
        R=[]
        for j,t in enumerate(grid(n)):
            a=angle+turns*t*pi*2
            r=cos(a)*AX+sin(a)*E;tan=unit(curve(t+.0001)-curve(t-.0001));side=unit(np.cross(tan,r))
            q=curve(t)+side*offset
            scale=(.02+.98*sin(pi*t)**.58) if show is None else max(.015,show(t))
            R.append([q+side*w*scale*cos(2*i*pi/count)+r*thick*scale*sin(2*i*pi/count) for i in range(count)])
        self.loft(name,R,mat,True)
def scute(g,name,form,palette,seed=0):
    # A convex, pointed shield. form(u,v,relief) maps onto the curved surface.
    prof=[(-.07,.36,.1),(.16,.87,.48),(.46,1.,1.),(.74,.77,.75),(.93,.33,.3),(1.,.026,.035)]
    if g.lod==1:prof=[prof[i] for i in (0,2,3,5)]
    if g.lod==2:prof=[prof[i] for i in (0,2,5)]
    section=[(-1,0),(-.77,.42),(0,1),(.77,.42),(1,0),(.77,-.36),(0,-.55),(-.77,-.36)]
    if g.lod:section=[(-1,0),(0,1),(1,0),(0,-.46)]
    R=[]
    for v,r,h in prof:
        R.append([form(x*r,v,h*z) for x,z in section])
    mat=palette[seed%len(palette)]
    g.loft(name,R,lambda j,i,k:('ScaleRim' if j==len(prof)-2 and i in (0,1,2,3) and g.lod==0 else mat),True,ends='shield')
def gemstone(g,name,cx,cy,rx,ry,thick,angle=0.,tiny=False):
    # Distinct crown and pavilion cuts; a very narrow girdle catches the rim light.
    ux=point(cos(angle),sin(angle));uy=point(-sin(angle),cos(angle))
    heights=[(-.996,.018),(-.57,.355),(-.16,.805),(-.009,1),(.015,1.),(.115,.884),(.58,.364),(.996,.018)]
    if tiny or g.lod==2:heights=[(-1,.045),(-.024,1),(.024,1),(1,.045)]
    R=[]
    for j,(v,rad) in enumerate(heights):
        ring=[]
        for a in range(8):
            vec=cos(a*pi/4)*rx*ux+sin(a*pi/4)*thick*E
            ring.append(point(cx,cy)+ry*v*uy+rad*vec)
        R.append(ring)
    def mat(j,i,k):
        if j==len(heights)//2-1:return 'Iris' if i%2 else 'Gem'
        cuts=['Deep','Gem','Amethyst','Glow','Iris','Amethyst','Gem','Deep']
        return cuts[(j*3+i*5+(k if j%2 else -k))%8]
    g.loft(name,R,mat,False,True)
    if not tiny and g.lod<2:
        # A bright cut on the front and reverse, part of the solid geometry.
        for sign in (1,-1):
            pts=[point(cx,cy)+uy*ry*v+E*thick*rad*sign for v,rad in heights]
            g.tube(name,[(p[0],p[1],p[2],.25+sin(i*pi/(len(pts)-1))*.35) for i,p in enumerate(pts)],'GemEdge',len(pts)*2,5)

