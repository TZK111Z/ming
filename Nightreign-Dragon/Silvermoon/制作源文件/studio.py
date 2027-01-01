"""Silvermoon studio | entry point. See the adjacent project notes for instructions."""
import os,sys,bpy,bmesh,math,json,argparse,time
from pathlib import Path
from mathutils import Vector,Matrix,Quaternion
sys.dont_write_bytecode=True
SRC=Path(__file__).resolve().parent
ROOT=SRC.parent
sys.path.insert(0,str(SRC))
from atelier import *
from ornament import sculpt
from enamel import moon_material,plum_material,jewel_material,horn_material
NAMES={'01':'月弧 • Crystal','02':'白龙角 • Horn','03':'镂空骨环 • Openwork','04':'龙心 • Amethyst','05':'龙鳞 • Mantle','06':'白玫瑰 • Rose','07':'杖身 • Shaft','08':'冠饰 • Crown','09':'尾晶 • Finial'}
def collect(name,parent):
    coll=bpy.data.collections.new(name);parent.children.link(coll)
    return coll
def scaled_group(mesh,source,lookup):
    pts=world(np.asarray(source.v))
    mesh.from_pydata(pts.tolist(),[],source.f,shade_flat=False)
    names=list(dict.fromkeys(source.mat))
    for n in names:mesh.materials.append(lookup(n))
    ids={n:i for i,n in enumerate(names)}
    mesh.polygons.foreach_set('material_index',np.asarray([ids[m] for m in source.mat],dtype=np.int32))
    mesh.polygons.foreach_set('use_smooth',np.asarray(source.smooth,dtype=np.bool_))
    uv=mesh.uv_layers.new(name='RibbonUV')
    coords=np.asarray([co for f in source.uv for co in f],dtype='f4').ravel()
    uv.data.foreach_set('uv',coords)
    mesh.update(calc_edges=True)
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.normal_update()
    edges=sum(not e.is_manifold for e in bm.edges)
    deg=sum(f.calc_area()<=1e-15 for f in bm.faces)
    bm.to_mesh(mesh);bm.free()
    modified=mesh.validate(verbose=False,clean_customdata=False)
    mesh.update();mesh.calc_loop_triangles()
    return dict(vertices=len(mesh.vertices),faces=len(mesh.polygons),triangles=len(mesh.loop_triangles),components=source.count,
            non_manifold=edges,degenerate=deg,modified=modified)
def build(sc,lod=0,full=True):
    g=sculpt(lod)
    root=collect(['白龙弦月  |  Master','白龙弦月  |  Reduced','白龙弦月  |  Proxy','白龙弦月  |  Real-time'][lod],sc.collection)
    group=bpy.data.objects.new('白龙弦月  |  Grip pivot',None)
    group.empty_display_type='CIRCLE';group.empty_display_size=.028
    group['asset_id']='Silvermoon_A01';group['lod']=lod
    group['description']='Original crescent design • ivory and amethyst'
    group['moon_charge']=0
    group.id_properties_ui('moon_charge').update(min=0,max=3,default=0,description='逆鳞预览 | 0-3 layers from the heart to the crescent tip')
    root.objects.link(group)
    cols={};mats={};meta={};objs=[]
    for name,source in g.groups.items():
        idx=name[:2]
        if idx not in cols:cols[idx]=collect(idx+'  '+NAMES[idx],root)
        mesh=bpy.data.meshes.new(name)
        ob=bpy.data.objects.new(name,mesh);cols[idx].objects.link(ob)
        ob.parent=group
        ob['section']=idx;ob['shells']=source.count
        segment=int(name[-1]) if 'Moonlight' in name else 0
        if segment:ob['moon_segment']=segment
        if segment:source.mat=['Moon']*len(source.f)
        part=name.split(' | ')[-1]
        if part in ['Dragon heart','Tail crystal']:
            source.mat=[('CrownCrystal' if part=='Dragon heart' and lod<2 else 'PointCrystal') if v in JEWELS and v!='GemEdge' else v for v in source.mat]
        if part in ['Spiral horn','Northern tine','Eastern tine']:
            source.mat=[part]*len(source.f)
        if lod>=2 and name in ('05 | Inlaid mantle','07 | Plum windows'):
            source.mat=[('mantle' if idx=='05' else 'shaft')]*len(source.f)
        def lookup(m):
            key=(m,segment)
            if key not in mats:
                if segment:mats[key]=moon_material(segment,lod,full,group)
                elif m in ('mantle','shaft'):mats[key]=plum_material(m)
                elif m in ('CrownCrystal','PointCrystal'):mats[key]=jewel_material(m=='CrownCrystal',full)
                elif m in ('Spiral horn','Northern tine','Eastern tine'):mats[key]=horn_material(m,full)
                else:mats[key]=shader(m,full)
            return mats[key]
        meta[name]=scaled_group(mesh,source,lookup);objs.append(ob)
    bpy.context.view_layer.update()
    pts=world(np.vstack([d.v for d in g.groups.values()]))
    report={key:sum(v[key] for v in meta.values()) for key in list(meta.values())[0]}
    report['min_m']=pts.min(0).tolist();report['max_m']=pts.max(0).tolist()
    report['span_m']=np.ptp(pts,axis=0).tolist()
    report['groups']=meta
    print('GEOMETRY',lod,{k:v for k,v in report.items() if k!='groups'},flush=True)
    return group,objs,mats,report
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene;sc.name='白龙弦月   |   Silvermoon'
    return sc
def pose(sc,cam):
    sc.camera=cam
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                sp=area.spaces.active
                sp.clip_start=.001;sp.clip_end=100
                sp.shading.type='SOLID';sp.shading.color_type='MATERIAL';sp.shading.light='STUDIO'
                sp.shading.studio_light='paint.sl'
                sp.shading.show_cavity=True;sp.shading.cavity_type='WORLD'
                sp.shading.show_specular_highlight=True
                sp.shading.show_shadows=True;sp.shading.show_object_outline=False
                sp.overlay.show_overlays=False
                sp.region_3d.view_perspective='ORTHO'
                sp.region_3d.view_rotation=cam.matrix_world.to_quaternion()
                sp.region_3d.view_location=cam.matrix_world @ Vector((0,0,-4.65))
                sp.region_3d.view_distance=2.8
    sc.render.filepath='//Preview.png'
    sc.render.use_persistent_data=False
def display(sc):
    device(sc);environment(sc)
    st=collect('90  |  Studio',sc.collection)
    lights(sc,st)
    cams=framing(sc,collect('91  |  Cameras',sc.collection))
    choose(sc,cams['front']);pose(sc,cams['front'])
    return cams
def picture(sc,cam,dest,scale=1.,samples=32):
    choose(sc,cam,scale,samples)
    sc.render.filepath=str(dest)
    print('PICTURE',dest,flush=True)
    bpy.ops.render.render(write_still=True)
def scene_main():
    p=argparse.ArgumentParser()
    p.add_argument('--lod',type=int,default=0)
    p.add_argument('--layers',type=int,default=0)
    p.add_argument('--views',default='front,heart')
    p.add_argument('--prefix',default='check')
    p.add_argument('--scale',type=float,default=.5)
    p.add_argument('--samples',type=int,default=10)
    p.add_argument('--out',default='工作预览')
    args=p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    folder=ROOT/args.out;folder.mkdir(parents=True,exist_ok=True)
    sc=clear()
    group,objs,mats,report=build(sc,args.lod,True)
    group['moon_charge']=args.layers;group.update_tag()
    cams=display(sc)
    (folder/(args.prefix+'-mesh.json')).write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8')
    for name in args.views.split(','):
        if name:picture(sc,cams[name],folder/(args.prefix+'-'+name+'.png'),args.scale,args.samples)
if __name__=='__main__':scene_main()
