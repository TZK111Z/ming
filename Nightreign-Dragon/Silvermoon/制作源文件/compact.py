"""Screen-size version. Simplify by named features, retaining the authored silhouettes."""
from looms import *
class Compact(Sculpture):
    def __init__(self):
        super().__init__(2)
        self.calls=Counter()
    def loft(self,name,R,material,smooth=True,triangulate=False,cap=True,closed=False,ends=None):
        self.calls[name]+=1;num=self.calls[name]
        short=name.split(' | ')[-1]
        def add(*a,**kw):return super(Compact,self).loft(*a,**kw)
        if short in ('Luminous rim','Silver marginalia','Mantle setting','Throat inlay','Rose sepals','Heart prongs'):return
        if short=='Porcelain rose':return
        if short=='Rose heart':
            if num>1:return
            c=point(856,289)
            for sign in (1,-1):
                # Folded porcelain whorls on both sides share a deep setting.
                rings=[]
                for j,(r,h) in enumerate([(8.,-.65),(17.9,7.),(16.,13.8),(10.6,15.5),(7.6,20.8),(2.1,23.65)]):
                    row=[]
                    for k in range(12):
                        t=k*pi/6+j*.198
                        rad=r*(1.+.12*cos(6*t+j*.56))
                        row.append(c+ell(t)*rad+E*sign*(h+(1.33*cos(k*pi+.15*j) if j>0 else 0)))
                    rings.append(row)
                add('06 | Rose',rings,lambda j,i,k:['Champagne','Petal','Blush','Petal','Blush'][j],True)
            return
        if short=='Crown bands' and num not in (3,5):return
        if short=='Spiral relief' and material=='Gold':return
        if short=='Spiral relief' and num in (3,7,11):return
        if short=='Fluted crown' and num%2==0:return
        R=np.asarray(R)
        m,n,_=R.shape
        def thin(M,N,ids=None):
            nonlocal R
            ki=np.rint(np.linspace(0,m-1,min(M,m))).astype(int) if not closed else np.floor(np.arange(M)*m/M).astype(int)
            kj=np.rint(np.arange(N)*n/N).astype(int)%n if ids is None else ids
            R=R[ki][:,kj]
        if short=='Carved pearl':
            sections=[0,2,4,5,7,9]
            thin(36,6,sections)
            material=lambda j,i,k:'Silver' if i in (2,5) else 'Ivory'
        elif short=='Spiral horn':thin(42,7)
        elif short in ('Northern tine','Eastern tine'):thin(22 if short=='Northern tine' else 18,7)
        elif short=='Bud horns':thin(6,4)
        elif short=='Lower scroll':thin(13,5)
        elif short=='Inner scroll':thin(10,5)
        elif short=='Inlaid mantle':thin(13,8)
        elif short=='Core':thin(9,7)
        elif short=='Plum windows':thin(4,8)
        elif short=='Ivory lacings':thin(12,8)
        elif short=='Silver thread':thin(9,3)
        elif short=='Spiral relief':thin(12,4)
        elif short=='Crown':thin(10,10)
        elif short=='Crown bands':thin(3,8)
        elif short=='Fluted crown':thin(7,4)
        elif short=='Petal finial':
            if num==1:thin(8,8)
            else:thin(5,4)
        elif short=='Gem bezel':
            if num%2==0:return
            thin(8,4)
        return add(name,R,material,smooth,triangulate,cap,closed,ends)
