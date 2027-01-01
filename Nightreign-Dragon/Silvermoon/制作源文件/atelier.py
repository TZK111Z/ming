"""Silvermoon | material, light and camera library for Blender 5.x."""
import bpy,math,os,sys
from pathlib import Path
from mathutils import Vector,Matrix
from looms import *
def rgb(hexcode):
    if isinstance(hexcode,(tuple,list)):return tuple(hexcode)
    def one(x):
        a=int(x,16)/255
        return a/12.92 if a<=.04045 else ((a+.055)/1.055)**2.4
    return tuple(one(hexcode[i:i+2]) for i in (0,2,4))
def rgba(s):return (*rgb(s),1.)
# sRGB, metallic, roughness, coat, emission
PIGMENTS={
'Pearl':('F4E7E1',.255,.295,.235,0.),
'Silk':('D3B9AF',.56,.29,.21,0.),
'Deep':('310A5E',.31,.22,.32,.135),
'Ivory':('D2C2C1',.415,.344,.18,0.),
'Silver':('BBAEBB',.76,.285,.22,0.),
'Gold':('EAD1B0',.76,.29,.2,0.),
'Champagne':('C5ABA1',.74,.305,.23,0.),
'Petal':('FFF3EC',.18,.325,.24,.015),
'Blush':('EFD1D0',.17,.34,.27,.012),
'Obsidian':('261935',.56,.31,.4,0.),
'Onyx':('21182C',.62,.305,.28,0.),
'Plum':('42294F',.58,.255,.38,0.),
'Indigo':('473666',.53,.28,.38,0.),
'Scale':('654373',.4,.32,.28,0.),
'ScaleRim':('99819C',.67,.29,.28,0.),
'Amethyst':('500F86',.29,.235,.32,.16),
'Gem':('7021AE',.26,.204,.32,.21),
'Iris':('9953DF',.275,.19,.29,.26),
'Quartz':('C093EF',.25,.208,.34,.26),
'Glow':('8D3CDF',.23,.18,.41,.32),
'GemEdge':('CC9EFF',.36,.18,.35,.36)}
JEWELS=set(('Deep','Gem','Amethyst','Iris','Glow','GemEdge','Quartz'))
def shader(name,polished=True,charge=0.,label=''):
    code,metal,rough,coat,power=PIGMENTS[name]
    mat=bpy.data.materials.new(name+label)
    if not mat.node_tree:mat.use_nodes=True
    tree=mat.node_tree;nodes=tree.nodes;link=tree.links.new
    p=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    p.location=(220,80);p.label=name
    next(n for n in nodes if n.type=='OUTPUT_MATERIAL').location=(580,80)
    mat.diffuse_color=rgba(code);mat.metallic=metal;mat.roughness=rough
    mat['silvermoon_surface']=name
    def put(k,v):
        if k in p.inputs:p.inputs[k].default_value=v
    put('Base Color',rgba(code));put('Metallic',metal);put('Roughness',rough)
    put('IOR',1.61 if name in JEWELS else 1.49)
    put('Coat Weight',coat);put('Coat Roughness',rough*.7)
    if power:
        put('Emission Color',rgba(code));put('Emission Strength',power+charge)
    if not polished:return mat
    if name in JEWELS:
        put('Transmission Weight',.195 if name!='GemEdge' else .06)
        put('Specular IOR Level',.24)
        put('Coat IOR',1.53)
        crystal_tone(tree,p,name,code,True if label else False)
        return mat
    if name in ('Ivory','Pearl','Blush','Petal'):
        put('Sheen Weight',.15)
        put('Sheen Tint',rgba('E8DBFF'))
        put('Coat Tint',rgba('F6F2FF'))
        put('Subsurface Weight',.035 if name in ('Ivory','Pearl') else .08)
        put('Subsurface Scale',.00058)
    if name in ('Plum','Indigo','Scale','Obsidian'):
        put('Coat Tint',rgba('C6BAFF'))
        put('Thin Film Thickness',200.)
        put('Thin Film IOR',1.25)
    def node(typ,title,pos):
        n=nodes.new(typ);n.location=pos;n.label=title;return n
    tc=node('ShaderNodeTexCoord','Local metres',(-1010,-60))
    tex=node('ShaderNodeTexNoise','Subtle frost',(-785,-95))
    tex.inputs['Scale'].default_value=335 if metal<.7 else 478
    tex.inputs['Detail'].default_value=2.26;tex.inputs['Roughness'].default_value=.54
    link(tc.outputs['Object'],tex.inputs['Vector'])
    ramp=node('ShaderNodeMapRange','Hand finish',(-520,-90))
    ramp.inputs['To Min'].default_value=rough-.072
    ramp.inputs['To Max'].default_value=rough+.072
    link(tex.outputs['Fac'],ramp.inputs['Value']);link(ramp.outputs[0],p.inputs['Roughness'])
    bump=node('ShaderNodeBump','Silken grain',(-270,-180))
    bump.inputs['Strength'].default_value=.091
    bump.inputs['Distance'].default_value=.000057
    link(tex.outputs['Fac'],bump.inputs['Height']);link(bump.outputs['Normal'],p.inputs['Normal'])
    if name in ('Ivory','Pearl','Petal','Blush','Silver','Plum','Indigo','Scale','Obsidian'):
        wave=node('ShaderNodeTexNoise','Clouded nacre',(-785,260))
        wave.inputs['Scale'].default_value=14.1
        wave.inputs['Detail'].default_value=3.3
        wave.inputs['Roughness'].default_value=.68
        link(tc.outputs['Object'],wave.inputs['Vector'])
        ramp=node('ShaderNodeValToRGB','Nacre depth',(-491,294))
        a,b=ramp.color_ramp.elements;a.position=.19;b.position=.82
        a.color=rgba(tuple(v*m for v,m in zip(rgb(code),(.68,.62,.78))))
        b.color=rgba(tuple(min(1.,v*1.11) for v in rgb(code)))
        link(wave.outputs[0],ramp.inputs[0]);link(ramp.outputs[0],p.inputs['Base Color'])
    return mat
def crystal_tone(tree,bsdf,name,code,segment):
    nodes=tree.nodes;ln=tree.links.new
    def add(typ,x,y):
        n=nodes.new(typ);n.location=x,y;return n
    tex=add('ShaderNodeTexCoord',-1470,110)
    vec=add('ShaderNodeSeparateXYZ',-1270,120)
    ln(tex.outputs['UV'],vec.inputs[0])
    def mathnode(x,op,out,v):
        n=add('ShaderNodeMath',x,250);n.operation=op;ln(out,n.inputs[0]);n.inputs[1].default_value=v;return n.outputs[0]
    tone=add('ShaderNodeValToRGB',-682,188)
    def stops(points):
        vals=tone.color_ramp.elements
        vals[0].position=points[0][0];vals[0].color=rgba(points[0][1])
        vals[1].position=points[-1][0];vals[1].color=rgba(points[-1][1])
        for d,c in points[1:-1]:
            e=vals.new(d);e.color=rgba(c)
    if segment:
        out=mathnode(-1090,'SUBTRACT',vec.outputs[0],.46428)
        out=mathnode(-906,'ABSOLUTE',out,.0)
        stops([(0.,'F3D8FF'),(.071,'C48DF6'),(.145,'9857D6'),(.224,'7D41BD'),(.305,'643396'),(.397,'452269'),(.466,'B884EB')])
        fac=.41 if name!='Quartz' else .32
    else:
        out=vec.outputs[1]
        stops([(0.,'BA81EC'),(.16,'541986'),(.36,'632297'),(.48,'B56CEE'),(.55,'8E46E1'),(.73,'591386'),(.9,'8021C8'),(1.,'EEBDFF')])
        fac=.7
    ln(out,tone.inputs[0])
    m=add('ShaderNodeMixRGB',-335,192);m.blend_type='MIX';m.inputs[0].default_value=fac
    m.inputs[2].default_value=rgba(code)
    ln(tone.outputs[0],m.inputs[1]);ln(m.outputs[0],bsdf.inputs['Base Color'])
    ln(m.outputs[0],bsdf.inputs['Emission Color'])
def device(sc):
    sc.render.engine='CYCLES'
    sc.cycles.device='CPU'
    try:
        prefs=bpy.context.preferences.addons['cycles'].preferences
        for mode in ('OPTIX','CUDA','HIP','METAL'):
            try:
                prefs.compute_device_type=mode;prefs.refresh_devices()
                if not any(d.type==mode for d in prefs.devices):continue
                for d in prefs.devices:d.use=d.type==mode
                sc.cycles.device='GPU';print('DEVICE',mode,flush=True);break
            except Exception:continue
    except Exception as e:print('Device selection:',e)
    sc.cycles.max_bounces=6
    sc.cycles.diffuse_bounces=2;sc.cycles.glossy_bounces=3
    sc.cycles.transparent_max_bounces=5;sc.cycles.transmission_bounces=3
    sc.cycles.sample_clamp_indirect=3.5
    sc.cycles.use_denoising=True
    sc.cycles.use_adaptive_sampling=True
    sc.cycles.adaptive_threshold=.035
    sc.cycles.samples=24
    sc.render.image_settings.file_format='PNG'
    sc.render.image_settings.color_mode='RGB';sc.render.image_settings.color_depth='8'
    sc.render.film_transparent=False
    sc.render.resolution_percentage=100
    sc.render.use_file_extension=True
    sc.render.use_persistent_data=True
    sc.render.filepath='//Preview.png'
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.view_settings.exposure=-.13
    sc.unit_settings.system='METRIC'
    sc.unit_settings.length_unit='METERS'
def environment(sc):
    w=bpy.data.worlds.new('Dusk | reflection studio')
    sc.world=w
    if not w.node_tree:w.use_nodes=True
    tree=w.node_tree;nodes=tree.nodes;nodes.clear();link=tree.links.new
    def node(typ,x,y):
        n=nodes.new(typ);n.location=(x,y);return n
    out=node('ShaderNodeOutputWorld',710,110)
    mix=node('ShaderNodeMixShader',484,100)
    link(mix.outputs[0],out.inputs['Surface'])
    path=node('ShaderNodeLightPath',-38,752);link(path.outputs['Is Camera Ray'],mix.inputs[0])
    ambient=node('ShaderNodeBackground',162,347);ambient.inputs[0].default_value=rgba('B8BEDC')
    ambient.inputs[1].default_value=.235;link(ambient.outputs[0],mix.inputs[1])
    bg=node('ShaderNodeBackground',164,-48)
    bg.inputs[1].default_value=.93;link(bg.outputs[0],mix.inputs[2])
    tc=node('ShaderNodeTexCoord',-1220,-120)
    dist=node('ShaderNodeVectorMath',-967,-70);dist.operation='DISTANCE'
    dist.inputs[1].default_value=(.426,.636,0.)
    link(tc.outputs['Window'],dist.inputs[0])
    ramp=node('ShaderNodeValToRGB',-650,-36)
    a,b=ramp.color_ramp.elements
    a.position=.0;a.color=rgba('454761');b.position=.834;b.color=rgba('161725')
    mid=ramp.color_ramp.elements.new(.47);mid.color=rgba('2E3045')
    ramp.color_ramp.interpolation='EASE'
    link(dist.outputs[1],ramp.inputs[0]);link(ramp.outputs[0],bg.inputs[0])
def lights(sc,coll):
    def area(name,p,target,w,s,h,c):
        light=bpy.data.lights.new(name,'AREA');light.energy=w;light.shape='RECTANGLE'
        light.size=s;light.size_y=h;light.color=rgb(c)
        ob=bpy.data.objects.new(name,light);coll.objects.link(ob);ob.location=p
        ob.rotation_euler=(Vector(target)-Vector(p)).to_track_quat('-Z','Y').to_euler()
        return ob
    aim=(-.27,0,.97)
    area('01 • Broad ivory',(-1.48,-1.72,2.66),aim,53,1.86,.72,'FFF1E3')
    area('02 • Window',(.96,-1.27,1.35),aim,24,.33,2.63,'DEE3FF')
    area('03 • Lavender rim',(-.14,1.13,2.11),aim,89,1.9,.32,'DBCBFF')
    area('04 • Lower fill',(-.92,-1.34,-.3),(0,0,-.07),28,.88,1.05,'F6E2FF')
    area('05 • Ribbon',(-1.66,.54,.44),(-.18,0,.55),49,.32,2.2,'B6CFFF')
    area('06 • Back portrait',(.98,1.23,.39),(-.36,0,.78),31,.66,2.,'FFE7CB')
def camera(sc,coll,name,at,w,h,span,angle=0.,roll=0.,lift=0.,reverse=False):
    # Span is the larger of the frame dimensions in metres.
    cam=bpy.data.cameras.new(name)
    ob=bpy.data.objects.new(name,cam);coll.objects.link(ob);cam.type='ORTHO'
    cam.ortho_scale=span;cam.clip_start=.02;cam.clip_end=40.;cam.display_size=.125
    rot=Matrix.Rotation(math.radians(angle),3,'Z') @ Matrix.Rotation(math.radians(lift),3,'X')
    view=rot @ Vector((0,-1,0));right=rot @ Vector((1,0,0));up=rot @ Vector((0,0,1))
    a=math.radians(roll);u=right*math.cos(a)+up*math.sin(a);v=up*math.cos(a)-right*math.sin(a)
    basis=Matrix((u,v,view)).transposed()
    ob.matrix_world=Matrix.Translation(Vector(at)+view*4.65)@basis.to_4x4()
    ob['pixel_width']=int(w);ob['pixel_height']=int(h)
    return ob
def framing(sc,coll):
    ang=math.degrees(math.asin(V))
    def ref(x,y):return world(point(x,y))
    return {
    'front':camera(sc,coll,'01 | Portrait',ref(509,759),1440,2160,2.592,0,ang),
    'head':camera(sc,coll,'02 | Moon close',ref(502,263),2160,1180,1.638,0,ang),
    'heart':camera(sc,coll,'03 | Dragon heart',ref(762,199),1580,1360,.735,17,ang,-7),
    'angle':camera(sc,coll,'04 | Three-quarter',ref(504,206),1920,1200,1.38,46,ang,-21),
    'back':camera(sc,coll,'05 | Reverse',ref(510,763),1200,1800,2.586,180,-ang),
    'tail':camera(sc,coll,'06 | Finial',ref(573,1350),880,1460,.586,-19,ang,-4)}
def choose(sc,cam,scale=1.,samples=32):
    sc.camera=cam
    sc.render.resolution_x=round(cam['pixel_width']*scale);sc.render.resolution_y=round(cam['pixel_height']*scale)
    sc.cycles.samples=samples

