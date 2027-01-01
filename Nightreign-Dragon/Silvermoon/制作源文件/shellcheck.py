"""Silvermoon | geometry-only inspection. Tests separate authored shells before assembly."""
import sys,os,json
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
from mathutils.bvhtree import BVHTree
def shell_audit(lod=0):
    storage=[];part_counts=Counter()
    old=Group.add
    def inspect(self,p,f,uv,mat,shade):
        part_counts[self.name]+=1
        n=self.name+' #'+str(part_counts[self.name])
        pp=np.asarray(p)
        tree=BVHTree.FromPolygons(p,f,all_triangles=False)
        self_hits=[(x,y) for x,y in tree.overlap(tree) if x<y and not set(f[x]).intersection(set(f[y]))]
        storage.append((n,pp.min(0),pp.max(0),tree,self_hits))
        old(self,p,f,uv,mat,shade)
    Group.add=inspect
    try:g=sculpt(lod)
    finally:Group.add=old
    nn=len(storage)
    parent=list(range(nn))
    def root(j):
        while parent[j]!=j:
            parent[j]=parent[parent[j]];j=parent[j]
        return j
    low=np.array([s[1] for s in storage]);high=np.array([s[2] for s in storage])
    for i,(n,a,b,t,hits) in enumerate(storage):
        q=np.flatnonzero(np.all((high[:i]>=a)&(low[:i]<=b),axis=-1))
        for j in q:
            x=root(i);y=root(j)
            if x!=y and len(t.overlap(storage[j][3])):parent[y]=x
    clusters=defaultdict(list)
    bad={}
    for i,(n,a,b,t,hits) in enumerate(storage):
        clusters[root(i)].append(n)
        if hits:bad[n]={'count':len(hits),'examples':hits[:4]}
    groups=sorted(clusters.values(),key=len,reverse=True)
    print('SHELLS',lod,nn,'CONNECTED',len(groups[0]),'ISLANDS',len(groups)-1,'SELF-OVERLAP',len(bad))
    print('ISOLATED',str(groups[1:])[:2000])
    print('HITS',str(Counter(k.split(' #')[0] for k in bad.keys())))
    return dict(lod=lod,shells=nn,connected=len(groups[0]),islands=groups[1:],self_intersections=bad)
if __name__=='__main__':
    outs=[shell_audit(n) for n in [0,1,2,3]]
    d=ROOT/'工作预览';d.mkdir(exist_ok=True)
    (d/'shells.json').write_text(json.dumps(outs,indent=2,ensure_ascii=False),encoding='utf-8')
    for lod in (0,1,2,3):
        g=sculpt(lod)
        print('STATS',lod,[(n,len(v.v),sum(len(f)-2 for f in v.f)) for n,v in g.groups.items()] if lod==3 else sum(sum(len(f)-2 for f in v.f) for v in g.groups.values()))

