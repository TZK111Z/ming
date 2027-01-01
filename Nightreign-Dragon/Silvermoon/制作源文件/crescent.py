from looms import *
def crescent(g):
    # Top and underside profiles are controlled independently to retain the A silhouette.
    lens=[[18,505.7,18.6,506,.14],[42,440,48,443,1.5],[74,378,84,386,3.4],
          [116,321,130,330,5.3],[159,273,178,288,6.9],[218,232,234,253,8.8],
          [285,197,303,225,10.4],[354,170,366,205,11.9],[425,153,435,191,12.4],
          [496,145,500,183,13.1],[551,145,547,181,13.4],[603,151,600,183,12.4],
          [635,161,629,190,10.2],[654,170,648,207,6.9],[664,184,656,209,3.4]]
    loops=[(0,.05),(.045,.53),(.197,.89),(.39,1.),(.78,.6),(.955,.26),(1,0.035),
           (1,-.035),(.955,-.26),(.78,-.6),(.39,-1),(.197,-.89),(.045,-.53),(0,-.05)]
    if g.lod:loops=[(0,.08),(.13,.84),(.38,1.),(.88,.36),(1,0.),(.88,-.36),(.38,-1.),(.13,-.84),(0,-.08)]
    rng=np.random.default_rng(51)
    for index,(start,end) in enumerate([(0,.342),(.342,.655),(.655,1.)]):
        nn=g.res(14,9,6);ns=len(loops)
        R=[]
        for j,t in enumerate(grid(nn)):
            ring=[]
            for i,(frac,depth) in enumerate(loops):
                f=min(i,ns-1-i)
                dt=0. if j==0 or j==nn or f==0 else (.27*cos(j*2.1+f*.84)+.085*sin(j+f*.41))
                u=start+(end-start)*(j+dt)/nn
                b=cr(lens,u)
                # Overlap cross sections by a tiny amount at the colour boundaries to avoid light leaks.
                p=(1-frac)*b[:2]+frac*b[2:4]
                ring.append([p[0],p[1],depth*b[4]])
            R.append(ring)
        def tint(j,i,k):
            row=min(i,ns-1-i-1)
            if row<0:return 'Amethyst'
            if row==0:return 'Amethyst'
            if row>=len(loops)//2-2:return 'Quartz'
            choices=['Gem','Gem','Iris','Gem','Amethyst','Iris','Gem','Gem','Gem','Iris','Iris']
            return choices[((j//2)*5+row+index*2+(k if j%2 else 0))%len(choices)]
        g.loft('01 | Moonlight %02d'%(index+1),R,tint,False,True)
    # Sheer polished line flush with the inner edge of the crystal.
    inner=cr(lens,grid(g.res(38,22,15)))
    g.tube('01 | Luminous rim',[(a[2],a[3],0,.12+.74*sin(pi*i/(len(inner)-1))) for i,a in enumerate(inner)],'GemEdge',len(inner),g.res(7,5,4),flat=1.36)
    stock=[[43,437,46,439,.41],[78,365,84,370,1.82],[119,308,131,310,3.81],[181,248,194,253,6.2],
           [244,201,258,214,8.8],[303,164,314,184,11.6],[372,139,385,164,14.9],
           [440,113,453,150,16.9],[518,95,520,148,19.8],[581,88,576,151,21.2],
           [644,94,622,163,23.6],[697,104,645,182,25.4],[733,112,653,206,25.8],
           [766,124,696,201,26.4],[794,138,735,207,27.4],[813,157,761,220,27.],
           [824,178,777,235,25.],[831,198,787,251,22.],[831,211,793,268,20.],
           [826,225,796,284,18.],[819,248,796,299,16.],[819,270,795,310,16.],
           [823,296,789,320,18.],[833,324,781,332,21.3],[840,348,789,337,23.6],
           [832,354,793,345,19.2]]
    loops2=[(0,.08),(.028,.42),(.095,.72),(.23,.92),(.52,1),(.82,.87),(.927,.78),(.965,.55),(1,.12),(1,-.12),(.965,-.55),(.927,-.78),(.82,-.87),(.52,-1),(.23,-.92),(.095,-.72),(.028,-.42),(0,-.08)]
    if g.lod:loops2=[(0,.07),(.12,.82),(.5,1),(.87,.8),(1,.14),(1,-.14),(.87,-.8),(.5,-1),(.12,-.82),(0,-.07)]
    R=g.sheet('02 | Carved pearl',stock,lambda j,i,k:'Silver' if i in (0,len(loops2)-2,len(loops2)//2-1) else 'Ivory',loops2,g.res(137,61,39))
    # Interlaced horn winds tightly around the dorsal arc.
    spine=[(76,368,0,.16),(119,307,0,3),(164,257,0,5.9),(222,210,0,9.1),(287,171,0,11.6),
           (358,139,0,15),(427,114,0,17.5),(502,96,0,20.8),(568,91,0,22.7),(623,95,0,20.2),
           (686,103,0,15.2),(736,111,0,10.8),(778,112,0,5.5),(810,94,0,.24)]
    def helix(knots,name,spins,depth=.14,number=3,mat='Pearl',offset=0,profile=1.):
        count=g.res(round(spins*45)+18,round(spins*16)+12,round(spins*8)+8)
        # Assemble one continuous, lobed spiral with distinct ridge threads.
        N=g.res(39,15,10);a=grid(count);samples=cr(knots,a)
        centers=samples[:,:3];r=np.maximum(samples[:,3],.075);T=unit(np.gradient(centers,axis=0))
        B=unit(np.cross(T,E));Nrm=unit(np.cross(B,T))
        R=[];ridge=[[] for _ in range(number)]
        for j,t in enumerate(a):
            twist=-spins*t*2*pi+offset
            def pt(ph,s):
                return centers[j]+r[j]*s*(cos(ph)*B[j]+profile*sin(ph)*Nrm[j])
            ring=[]
            for i in range(N):
                ph=2*pi*i/N
                wave=number*(ph-twist)
                amp=1.+depth*(.91*cos(wave)-.148*cos(2*wave)+.185*sin(wave)+.06*sin(3*wave))
                ring.append(pt(ph,amp))
            R.append(ring)
            for h in range(number):
                v=pt(twist+2*pi*h/number+.18,1+depth*.86)
                ridge[h].append([*v,max(.065,r[j]*.036)])
        g.loft(name,R,mat,True)
        if g.lod==0:
            for h,rib in enumerate(ridge):
                # Rotate a tiny rib with the surface; custom section avoids a tangent singularity.
                strand=[]
                for j,k in enumerate(rib):
                    center=A(k[:3]);n=unit(center-centers[j]);q=unit(np.cross(n,T[j]))
                    strand.append([center+k[3]*(cos(phi)*n+sin(phi)*q) for phi in np.arange(5)*2*pi/5])
                g.loft(name+' • ridges',strand,'Silk',True)
    helix(spine,'02 | Spiral horn',4.36,.216,3,offset=.45,profile=1.075)
    # Delicate cast silver beading along the crystal setting on both faces.
    rim=[(75,378,1.7,.18),(119,320,4.1,.76),(168,267,6.9,1.25),(221,231,9.3,1.6),(285,195,11.3,1.7),(357,168,12.7,1.74),(425,151,13.9,1.8),(499,143,16.,1.96),(551,143,17.5,2.2),(601,151,19.7,2.1),(632,164,21,1.65),(648,177,19,.24)]
    g.outline('02 | Silver marginalia',rim,'Silver',None,n=g.res(68,32,19))
    if g.lod==0:
        g.outline('02 | Silver marginalia',[(x,y-3.5,d+.6,r*.36) for x,y,d,r in rim[2:]],'Gold',None,n=48)
    # Peak at the inside heel and the rib descending into the throat.
    g.tube('02 | Inner spur',[(718,175,0,18),(684,186,0,18),(665,199,0,11),(647,217,0,4.2),(634,227,0,.13)],'Ivory',g.res(19,10,6),g.res(16,8,6),flat=1.04,ribs=4,twist=.12,gain=.08)
    # Framing the rose with a pierced, continuous, sinuous drop.
    g.tube('03 | Lower scroll',[(810,345,0,8.),(816,335,0,12.6),(831,321,0,10.2),(858,304,0,6.5),(885,289,0,5.9),(900,267,0,5.7),(903,240,0,5.1),(898,218,0,3.3),(881,204,0,.3)],'Silver',g.res(42,22,14),g.res(12,8,6),flat=1.34,ribs=3,twist=.25,gain=.1)
    g.tube('03 | Inner scroll',[(806,263,0,5.2),(816,233,0,12.2),(836,212,0,13.8),(861,205,0,10.2),(881,218,0,6.9),(899,238,0,4.2),(905,263,0,.3)],'Champagne',g.res(32,17,10),g.res(12,8,5),flat=1.29,ribs=3,twist=.11,gain=.14)
    # Twinned bone horns hold a separate amethyst in open negative space.
    left=[(903,235,0,2.),(884,213,0,8.6),(851,189,0,14.5),(835,160,0,19.9),(838,129,0,19.4),(855,104,0,15.6),(886,84,0,10.7),(909,62,0,6.8),(918,39,0,3.8),(910,18,0,.16)]
    right=[(901,246,0,1.4),(915,219,0,6.9),(944,197,0,11.7),(961,171,0,15.1),(957,139,0,13.3),(944,113,0,8.3),(944,90,0,4.8),(953,71,0,.12)]
    helix(left,'03 | Northern tine',2.25,.182,3,profile=1)
    helix(right,'03 | Eastern tine',1.65,.182,3,profile=1.)
    for k,pts in enumerate([[(855,187,0,5.8),(825,164,0,8.6),(810,132,0,4.9),(814,107,0,.14)],
                    [(834,146,0,7),(843,107,0,8),(859,87,0,5),(866,69,0,.21)],
                    [(929,210,0,5.1),(953,197,0,7.5),(973,184,0,5.8),(981,160,0,.2)],
                    [(935,207,0,5.),(963,204,0,4.8),(978,197,0,2.7),(984,187,0,.12)]]):
        g.tube('03 | Bud horns',pts,'Pearl',g.res(19,10,6),g.res(10,6,5),flat=.92,ribs=3,twist=.4,gain=.12)
    g.tube('03 | Cradle',[(902,251,0,2.4),(906,234,0,6.5),(904,221,0,4.4),(903,211,0,.5)],'Gold',g.res(13,7,4),g.res(10,6,5),flat=1.32)
    gemstone(g,'04 | Dragon heart',904,168,31.8,56.7,19.8)
    for side in (-1,1):
        g.tube('04 | Heart prongs',[(904+side*1.4,231,0,2.4),(904+side*9,215.5,0,2.2),(904+side*14.6,199,0,.21)],'Champagne',g.res(12,6,4),g.res(9,6,4),flat=1.3)
    return stock,loops2

