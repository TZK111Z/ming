from looms import *
def embellish(g,blade,sections):
    # Raised contour ornaments are modelled on both faces, not painted decals.
    # Interpolate the actual relief of the sculpted shell for every inlay.
    B=cr(blade,grid(1230));D=B[:,2:4]-B[:,:2]
    F=np.array(sections[:len(sections)//2])
    d2=(D*D).sum(1)
    def surf(x,y):
        j=np.clip(np.sum((A([x,y])-B[:,:2])*D,axis=1)/np.maximum(1e-5,d2),0,1)
        dif=B[:,:2]+j[:,None]*D-A([x,y])
        i=np.argmin((dif*dif).sum(1))
        return B[i,4]*np.interp(j[i],F[:,0],F[:,1])
    def follow(name,data,metal,steps,flat=.78,layer=.08):
        pts=[]
        for x,y,rad in cr(data,grid(steps)):
            d=surf(x,y)
            pts.append([x,y,d+rad*layer,max(.064,rad)])
        g.outline(name,pts,metal,None,height=flat,n=steps)
    # A broad, swept inlay follows the upper arc, tapering towards the throat.
    def at(s,v,depth,sign):
        raw=cr(blade,(10.18+9.26*s)/(len(blade)-1))
        t=.043+.363*s**5+v*(.04+.409*(max(0,sin(pi*s))**.73))
        p=(1-t)*raw[:2]+t*raw[2:4]
        dep=raw[4]*np.interp(t,F[:,0],F[:,1])
        return point(*p,(dep+depth)*sign)
    for sign in (-1,1):
        r=[]
        for s in grid(g.res(35,17,12)):
            r.append([at(s,t,d,sign) for t,d in [(0,0),(.12,1.65),(.48,1.69),(.8,1.84),(1.,.48),(.83,-2),(.41,-2),(.12,-2)]])
        g.loft('05 | Inlaid mantle',r,'Onyx',True)
        if g.lod<2:
            layers=5 if g.lod==0 else 4
            N=g.res(14,9,6)
            for row in range(layers):
                for col in range(N):
                    start=(col+.39*(row%2))/(N+.76)
                    mid=(row+.52)/layers
                    if (col in (0,N-1) and row in [0,layers-1]) or (row==layers-1 and col==1):continue
                    def form(x,y,h):
                        s=.016+.962*(start+(1.31*y+.15*x)/(N+.76))
                        yy=mid+x*(.556/layers)+y*.032
                        return at(s,yy,1.82+h*1.94+1.35*y,sign)
                    scute(g,'05 | Plum scales',form,['Plum','Indigo','Obsidian','Plum','Scale'],row+2*col)
        for j in (0,1):
            pts=[]
            for s in grid(g.res(27,14,8)):
                p=at(s,j,1.66,sign)
                pts.append([*p,.31+1.28*sin(pi*s)**.63])
            g.tube('05 | Mantle setting',pts,'Silver',len(pts)-1,g.res(9,5,4),flat=1.2)
    # Silver acanthus curls follow the motion of the ivory web.
    swirls=[
        [(482,136,.12),(526,138,1.15),(558,142,1.5),(583,149,1.35),(613,158,2.15),(638,162,2.6),(652,151,1.82),(646,141,1.3),(638,146,.4)],
        [(642,165,.25),(645,152,1.85),(665,139,2.35),(695,142,2.05),(721,153,1.32),(753,181,1.78),(773,207,1.9),(791,237,.22)],
        [(748,176,.18),(729,164,1.4),(704,155,1.76),(685,155,1.62),(679,164,1.63),(685,171,1.1),(690,166,.22)],
        [(610,158,1.22),(593,145,1.72),(588,136,2.14),(594,126,1.64),(605,130,.21)],
        [(580,148,.5),(569,134,1.64),(557,128,1.72),(550,134,1.),(557,141,.12)],
        [(684,142,.12),(701,149,1.5),(716,164,2.15),(719,176,1.5),(733,191,.12)],
        [(682,193,.23),(706,184,1.84),(724,184,2.1),(749,196,1.4),(764,215,.28)],
        [(520,139,.41),(509,132,1.3),(498,128,.13)],
        [(789,219,.21),(782,203,1.5),(773,195,1.6),(767,197,.9),(770,203,.25)],
        [(708,185,.22),(700,177,1.1),(692,177,.17)]]
    if g.lod==2:swirls=[]
    if g.lod==1:swirls=swirls[:4]
    for index,r in enumerate(swirls):
        follow('06 | Frost scrolls',r,'Silver' if index%3 else 'Champagne',g.res(6*len(r),3*len(r),len(r)),.81,.18)
    tracery=[
        [(651,204,.18),(679,196,2.15),(706,195,2.8),(740,203,2.15),(765,219,1.86),(783,243,.32)],
        [(816,222,.24),(807,246,2.16),(802,271,2.48),(802,300,2.88),(799,315,2.05),(787,331,.36)],
        [(823,227,.28),(815,244,1.6),(811,271,1.9),(814,296,2.37),(821,315,2.65),(831,332,.16)],
        [(818,319,.33),(810,313,2.48),(805,319,2.76),(808,327,1.45),(813,324,.15)],
        [(788,326,.16),(799,318,1.74),(803,300,2.),(802,270,1.52),(796,249,1.18),(788,235,.18)]]
    for i,r in enumerate(tracery[:5 if not g.lod else 3]):
        follow('03 | Throat inlay',r,'Silver' if i%2 else 'Champagne',g.res(33,13,8),.83,.155)
    # Ivory leaf-like forks around the rose and narrow metal ribs on the framework.
    if g.lod<2:
        g.outline('03 | Vine',[(818,343,13,.3),(831,317,9.8,2.),(855,304,6.7,1.41),(879,292,6.6,1.15),(897,274,6.3,1.6),(904,253,6.1,.2)],'Pearl',None,n=g.res(37,15))
        g.outline('03 | Vine',[(845,311,5,.18),(868,299,8.1,2.),(882,293,7.2,.68),(907,269,4.62,2.15),(916,253,0,.16)],'Silver',None,n=g.res(29,12))
        g.outline('03 | Vine',[(819,229,13,.2),(836,209,14.7,2.5),(857,203,12.8,1.89),(881,214,8.2,1.94),(899,236,4,.12)],'Silver',None,n=g.res(31,14))
    # Rose housing and bent leaves at the trailing open teardrop.
    for sg in (1,-1):
        for x0,y0,x1,y1,rad in [(850,297,828,279,6.5),(859,297,877,284,5.4),(850,300,838,307,4.)]:
            def leaf(u,v,h):
                a=point(x0,y0)+v*point(x1-x0,y1-y0)
                a+=u*rad*unit(point(y1-y0,x0-x1))
                a[2]=sg*(8.+3.7*h+4*sin(pi*v))
                return a
            scute(g,'06 | Rose sepals',leaf,['Silver','Gold'],int(x1))
    g.bead('06 | Rose heart',point(856,292,0),(13,11,12),'Gold')
    for sg in [1,-1]:
        rose(g,point(856,289,0),sg)
def rose(g,origin,sign):
    # A petal is a double-surface cupped shell with a turned lip, independent on both sides.
    n0=g.res(15,8,6)
    support=[[origin+ell(ph)*r+E*sign*z for ph in np.arange(n0)*2*pi/n0]
             for z,r in [(5.,6.1),(10.,5.1),(14.,3.72),(18.,2.92),(22.,1.86),(24.,.85)]]
    g.loft('06 | Rose heart',support,'Blush')
    a=.0
    for layer,(n,rad,h0,h1,sw,phase) in enumerate([(7,19.2,5.6,14.,.74,.25),(6,15.1,9.,19.,.86,.69),(5,10.4,14.,23.,.98,.1),(4,6.1,16.,25.,1.28,.83)]):
        if g.lod==2 and layer==1:continue
        for i in range(n):
            a=i*2*pi/n+phase+.055*sin(i*7.1)
            steps=g.res(6,3,2);spans=g.res(9,4,3)
            R=[]
            for t in grid(steps):
                a0=a+(.41+.18*layer)*t
                half=sw*(.42+.58*sin(pi*.68*t))
                row=[]
                for f in range(spans+1):
                    b=-1+2*f/spans;theta=a0+half*b
                    d=rad*(.205+.79*t+.08*sin(2*pi*t))*(1-.21*b*b+.09*b)+.022*(layer+1)
                    z=h0+(h1-h0)*(.96*sin(1.73*t)+.07*t)+(.52+1.76*t)*(-b*b+.42*b+.1*sin(2*a+3*b))
                    if g.lod:
                        theta=a+sw*.90*b
                        d=rad*(.235+.765*t)*(1-.14*b*b+.058*b)
                    row.append(origin+ell(theta)*d+E*sign*z)
                R.append(row)
            base=np.asarray(R)
            # Form both walls along the surface normal, including the curled petal lip.
            perp=unit(np.cross(np.gradient(base,axis=0),np.gradient(base,axis=1)))
            if g.lod:perp=np.broadcast_to(E*sign,base.shape)
            tau=.168-.012*layer if not g.lod else .36
            R=np.concatenate((base+perp*tau,(base-perp*tau)[:,::-1]),axis=1)
            g.loft('06 | Porcelain rose',R,'Petal' if layer<2 or i%2==0 else 'Blush',True,ends='petal')
    g.bead('06 | Rose heart',origin+E*sign*23.7,(2.4,2.4,2.7),'Gold',g.res(10,7,5))
def handle(g):
    # The grip origin lies on the central axis. All longitudinal bands are independent closed meshes.
    g.ringed('07 | Core', [(-346,8.),(-330,10.6),(-300,11.8),(-220,11.2),(-110,10.7),(0,10.8),(114,11.1),(250,11.6),(405,12.3),(526,12.27),(661,13.4),(733,14.6),(774,15.6)],'Onyx',g.res(47,18,12),g.res(28,14,9),flutes=6,amp=.027,tw=.96)
    # Swept windows are bounded by the same diagonal profile on scales, rings and bone.
    seam={-326:(8.,.4),-239:(27.,.12),-3:(25.,-.31),85:(26.,.26),
          336:(23.,-.24),423:(30.,.14),675:(25.,-.19),752:(12.,.25)}
    def boundary(x,p):
        amp,phase=seam[x]
        return x+amp*cos(p-phase)
    def cord(x,r,mat,w,offset=0.):
        N=g.res(44,20,12);sides=g.res(8,5,4)
        R=[]
        def rail(p):return pole(boundary(x,p)+offset,r,p)
        for k in range(N):
            ph=2*pi*k/N
            q=rail(ph);out=cos(ph)*AX+sin(ph)*E
            side=unit(np.cross(unit(rail(ph+.01)-rail(ph-.01)),out))
            R.append([q+w*(side*cos(a)+out*sin(a)*.68) for a in np.arange(sides)*2*pi/sides])
        g.loft('07 | Silver thread',R,mat,True,closed=True)
    windows=[(-326,-239),(-3,85),(336,423),(675,752)]
    for nb,(x0,x1) in enumerate(windows):
        rad=[11.55,11.05,12.39,14.32][nb]
        if g.lod==2:
            R=[]
            for f in (0,.12,.52,.88,1.):
                R.append([pole((1-f)*boundary(x0,p)+f*boundary(x1,p),rad+.61+.93*sin(pi*f),p) for p in np.arange(9)*2*pi/9])
            g.loft('07 | Plum windows',R,'Plum',True)
        else:
            sides=g.res(8,6);rows=g.res(7,5)
            for j in range(rows):
                for k in range(sides):
                    def form(u,v,h):
                        phi=(k+.49*(j%2)+.562*u)*2*pi/sides+.119*j
                        a=phi+.058*v
                        f=(j+1.22*v)/rows
                        x=boundary(x1,a)*(1-f)+boundary(x0,a)*f
                        fade=.29+.71*smooth(min(f,1-f)*19.)
                        q=pole(x,rad-.23+fade*(1.36*h+.69*v+.42),a)
                        return q
                    scute(g,'07 | Scale courses',form,['Plum','Obsidian','Scale','Indigo','Plum'],k*3+j+nb)
        for j,h in enumerate([x0,x1]):
            cord(h,rad+1.18,'Champagne',1.47)
            if g.lod==0:cord(h,rad+1.32,'Silver',.66,(-3.25 if j==0 else 3.25))
    # The light bone runs in three long organic flutes. No uniformly repeating spring.
    for j,(x0,x1,r0,r1) in enumerate([(-239,-3,11.6,11.25),(85,336,11.25,12.65),(423,675,12.45,14.35)]):
        # A mantle opens into a pointed twist at each end of a darker inlay.
        shift=[.31,.06,-.18][j]
        N=g.res(89,38,20);n=g.res(24,14,8)
        R=[]
        for t in grid(N):
            angle=shift+2*pi*(1.23*t+.046*sin(2*pi*t))
            r=r0+(r1-r0)*t
            row=[]
            for i in range(n):
                p=i*2*pi/n
                rad=(r+1.1)*(1.+.061*cos(3*(p-angle))*(.12+.88*sin(pi*t)**.72))
                x=x0+(x1-x0)*t+(boundary(x0,p)-x0)*(1-t)**3+(boundary(x1,p)-x1)*t**3
                row.append(pole(x,rad,p))
            R.append(row)
        g.loft('07 | Ivory lacings',R,'Ivory')
        for side in (0,1):
            shift2=shift+side*pi+.15
            g.spiral('07 | Spiral relief',x0-16,x1+17,r0+1.58,r1+1.83,shift2,1.39,4.82,2.31,'Pearl',g.res(70,30,15),g.res(9,6,4),show=lambda t:.035+.965*(.66+.34*cos(2*pi*t))*sin(pi*t)**.39)
            g.spiral('07 | Spiral relief',x0-15,x1+17,r0+1.79,r1+1.88,shift2-.261,1.39,1.14,.76,'Gold',g.res(63,24,12),g.res(7,5,4))
        if g.lod==0:
            for x,ph in [(x0+24,1.15),(x1-38,1.02)]:
                for sign in (-1,1):
                    pts=[]
                    for k in grid(9):
                        phi=ph+sign*.29*sin(pi*k)+.33*k
                        pt=pole(x+35*k,r0+(r1-r0)*(x-x0)/(x1-x0)+1.7,phi)
                        pts.append([*pt,.1+.66*sin(pi*k)**.65])
                    g.tube('07 | Filigree',pts,'Silver',12,6)
    # Cap and socket have petalled rather than rotationally identical silhouettes.
    g.ringed('08 | Crown',[(724,13),(734,13.8),(746,16),(756,20.2),(766,27.2),(772,29.4),(778,26.),(788,20.65),(799,16.52),(810,12.8),(823,6.1),(835,.28)],'Silver',g.res(41,19,12),g.res(36,20,12),flutes=6,amp=.094,tw=.34)
    for h,r in [(734,15),(756,21.5),(770,30.7),(774,30.1),(781,26.6)]:
        g.ringed('08 | Crown bands',[(h-2,r-1),(h,r+.55),(h+2,r-1)],'Champagne' if h!=774 else 'Gold',g.res(6,3,2),g.res(30,16,10),flutes=6,amp=.062)
    for j in range(g.res(8,6,4)):
        phi=j*2*pi/g.res(8,6,4)
        pts=[]
        for h,r,w in [(712,15,.18),(735,15.8,1.3),(753,20,3.4),(765,27.5,4.2),(774,28.6,3.5),(785,23.,2.5),(798,16.5,1.86),(821,5.1,.13)]:
            pts.append([*pole(h,r,phi+.25*(h-752)/47),w])
        g.tube('08 | Fluted crown',pts,'Pearl',g.res(28,10,7),g.res(9,6,4),flat=.71)
    # Tail and small rhombus echo the main crystal.
    g.ringed('09 | Petal finial',[(-358,4),(-349,11.6),(-344,16),(-337,18),(-331,14),(-320,12),(-307,11.2),(-297,10.4)],'Silver',g.res(22,12,8),g.res(28,14,9),flutes=5,amp=.14,tw=.58)
    for j in range(g.res(6,4,3)):
        ph=j*2*pi/g.res(6,4,3)+.28
        g.tube('09 | Petal finial',[[*pole(h,r,ph+.26*(h+342)/22),w] for h,r,w in [(-355,17.5,.24),(-349,18.3,3),(-339,14.2,4.4),(-326,12.7,2.5),(-303,12.9,.2)]],'Pearl',g.res(17,9,5),g.res(9,6,4))
    t=pole(-384)
    gemstone(g,'09 | Tail crystal',*t[:2],15.2,36.1,11.1,math.asin(V),True)
    for j in (-1,1):
        knots=[[*pole(h,rad*j,0),r] for h,rad,r in [(-345,4.,3.),(-362,7.5,2.3),(-382,16.1,2.05),(-402,7,1.24),(-420,.12,.16)]]
        g.tube('09 | Gem bezel',knots,'Champagne',g.res(24,12,7),g.res(10,6,5),flat=1.25)
        g.bead('09 | Gem bezel',pole(-382,16.3*j),[2.7]*3,'Gold')
def sculpt(lod):
    from crescent import crescent
    if lod==3:
        from compact import Compact
        g=Compact()
    else:g=Sculpture(lod)
    B,shape=crescent(g)
    embellish(g,B,shape)
    handle(g)
    return g
