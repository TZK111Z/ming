"""White Dragon Crescent | build the authoring scene and exchange models.
Blender 5.3, run in background. All generated resources stay under this project.
"""
import sys,os,struct,json,hashlib
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from studio import *
from shellcheck import shell_audit
VIEW=ROOT/'预览'
EXCHANGE=ROOT/'GLB'
TESTS=ROOT/'校验'
TMP=ROOT/'工作预览'
TEX=ROOT/'贴图'
BLEND={0:ROOT/'白龙弦月.blend',3:ROOT/'白龙弦月-轻量.blend'}
GLB=[EXCHANGE/('Silvermoon-%02d-%s.glb'%(i,s)) for i,s in enumerate(['Master','Detail','Standard','Lite'])]
def prepare():
    for path in [VIEW,EXCHANGE,TESTS,TMP,TEX]:path.mkdir(exist_ok=True,parents=True)
def write_json(path,data):
    path.write_text(json.dumps(data,indent=2,ensure_ascii=False),encoding='utf-8')
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()
def images(saveto=None):
    record={}
    for im in bpy.data.images:
        if im.type!='IMAGE' or im.users<1:continue
        if not im.packed_file:
            assert im.has_data,im.name
            im.pack()
        data=im.packed_file.data
        assert data.startswith(b'\x89PNG\r\n\x1a\n'),im.name
        record[im.name]=dict(size=list(im.size),sha256=hashlib.sha256(data).hexdigest(),colorspace=im.colorspace_settings.name)
        if saveto:
            pf=saveto/im.name
            if pf.exists() and pf.read_bytes()!=data:raise RuntimeError('texture name conflict '+str(pf))
            if not pf.exists():pf.write_bytes(data)
            im.filepath_raw='//贴图/'+im.name
            for packed in im.packed_files:packed.filepath=im.filepath_raw
    return record
def config(sc,group,objs,report):
    cams=display(sc)
    choose(sc,cams['front'],1.,48)
    sc.cycles.adaptive_threshold=.019
    sc.render.filepath='//预览/自选视角.png'
    sc.render.use_persistent_data=False
    sc.render.fps=24
    sc['model']='白龙弦月 | A01';sc['triangles']=report['triangles']
    sc['usage']='在根物体自定义属性里把 moon_charge 设为 0 至 3，切换至材质预览或渲染视图查看。'
    sc.view_layers[0].name='Silvermoon'
    notes=bpy.data.texts.new('01 • 阅读说明')
    notes.write('白龙弦月     /     SILVERMOON      A01\n\n')
    notes.write('这是可编辑模型，包含分开的月弧、龙心、白角、花冠和长柄。所有贴图均内嵌。\n')
    notes.write('根物体为白龙弦月  |  Grip pivot。它的自定义属性 moon_charge 可设为 0、1、2、3。\n')
    notes.write('在材质预览或渲染模式下，紫晶由龙心向弧尖逐段点亮。默认实体预览只显示分区色。\n')
    notes.write('F12 渲染全貌。其他相机在 91 | Cameras。所有相机和灯光只服务于展示。\n')
    notes.write('贴图坐标 RibbonUV 沿每个装饰独立展开，重复装饰会共享 UV 空间。\n')
    notes.write('角色与游戏运行资源不在场景内。此处没有装备参数、游戏动作或实际技能逻辑。\n')
    notes.write('\n独立网格件 %d    三角面 %d\n'%(len(objs),report['triangles']))
    for ob in bpy.context.selected_objects:ob.select_set(False)
    group.select_set(True);bpy.context.view_layer.objects.active=group
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                sp=area.spaces.active
                sp.region_3d.view_distance=2.58
                sp.shading.show_object_outline=False
                sp.shading.show_cavity=True
                sp.shading.cavity_type='BOTH'
                sp.shading.curvature_ridge_factor=1.25
                sp.shading.curvature_valley_factor=1.09
            if area.type=='PROPERTIES':
                try:area.spaces.active.context='OBJECT'
                except:pass
    bpy.context.view_layer.update()
    return cams
def quality(report):
    assert report['non_manifold']==0 and report['degenerate']==0 and report['modified']==0,report
def portable(objs):
    # Replace procedural highlights with glTF metallic/roughness values.
    # Keep UV textures, three separate moon strips, the pivot and all editable part names.
    replacements={}
    for ob in objs:
        for slot in ob.material_slots:
            ma=slot.material
            if ma in replacements:
                slot.material=replacements[ma];continue
            tag=ma['silvermoon_surface']
            if tag in ('Dragonheart','Moonlight','Scales'):
                tr=ma.node_tree
                tr.animation_data_clear()
                p=next(n for n in tr.nodes if n.type=='BSDF_PRINCIPLED')
                p.inputs['Transmission Weight'].default_value=0.
                if tag=='Moonlight':p.inputs['Emission Strength'].default_value=.28
                replacements[ma]=ma
                continue
            if tag=='Pearl' and ' | ' in ma.name:
                tex=next(n for n in ma.node_tree.nodes if n.type=='TEX_IMAGE')
                m=shader('Pearl',False,label=ma.name[5:]+' glTF')
                from enamel import texture
                t=texture(m.node_tree,tex.image,(-470,160))
                p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
                m.node_tree.links.new(t.outputs[0],p.inputs['Base Color'])
            else:m=shader(tag,False,label=' glTF')
            replacements[ma]=m
            slot.material=m
def glb(sc,group,objs,lod,full):
    if full:portable(objs)
    for ob in list(bpy.context.selected_objects):ob.select_set(False)
    for ob in [group,*objs]:ob.select_set(True)
    bpy.context.view_layer.objects.active=group
    bpy.context.view_layer.update()
    result=bpy.ops.export_scene.gltf(filepath=str(GLB[lod]),export_format='GLB',use_selection=True,
        export_materials='EXPORT',export_texcoords=True,export_normals=True,export_tangents=True,
        export_image_format='AUTO',export_animations=False,export_skins=False,export_cameras=False,
        export_lights=False,export_extras=True,export_yup=True,export_apply=False,export_loglevel=-1)
    assert 'FINISHED' in result, result
    print('WROTE',GLB[lod].name,GLB[lod].stat().st_size,flush=True)
def ship(index):
    full=index in BLEND
    sc=clear();group,objs,mats,report=build(sc,index,full)
    quality(report)
    report['lod']=index;report['mesh_objects']=len(objs)
    report['textures']=images(TEX)
    report['shell_audit']=shell_audit(index)
    assert not report['shell_audit']['islands'] and not report['shell_audit']['self_intersections']
    if full:
        config(sc,group,objs,report)
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(BLEND[index]),compress=True,relative_remap=False,check_existing=False)
        report['blend_sha256']=sha(BLEND[index])
        print('WROTE',BLEND[index].name,flush=True)
    glb(sc,group,objs,index,full)
    report['glb_sha256']=sha(GLB[index])
    write_json(TESTS/('Mesh-%02d.json'%index),report)
if __name__=='__main__':
    prepare()
    for i in (sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []) or ['0','3','1','2']:
        ship(int(i))

