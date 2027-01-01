"""Render original object directly from the saved scenes. Use -- stills, -- test or -- movie."""
import sys,math,argparse,subprocess,shutil,json
from pathlib import Path
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from release import *
def load_scene(index=0):
    bpy.ops.wm.open_mainfile(filepath=str(BLEND[index]),load_ui=False,use_scripts=False)
    sc=bpy.context.scene;device(sc)
    sc.cycles.adaptive_threshold=.019
    sc.cycles.samples=48
    sc.render.use_persistent_data=True
    sc.render.image_settings.compression=19
    sc.cycles.use_denoising=True
    sc.cycles.seed=37
    sc.render.resolution_percentage=100
    cams={int(o.name[:2]):o for o in sc.objects if o.type=='CAMERA'}
    group=next(o for o in sc.objects if o.get('asset_id')=='Silvermoon_A01')
    return sc,group,cams
def layers(sc,group,k):
    group['moon_charge']=k;group.update_tag();bpy.context.view_layer.update()
def stills():
    sc,g,cams=load_scene()
    def pic(i,path,scale=1.,n=56):
        picture(sc,cams[i],VIEW/(path+'.png'),scale,n)
    layers(sc,g,0)
    pic(1,'01-全貌',1.25,56)
    pic(2,'02-月弧',1.185,60)
    pic(3,'03-龙心与白玫瑰',1.2,64)
    pic(4,'04-斜侧',1.125,56)
    pic(5,'05-背面',1.2,52)
    pic(6,'06-尾晶',1.,48)
    # Uniform framing and identical lights for all four readings.
    stack=VIEW/'逆鳞';stack.mkdir(exist_ok=True)
    for k in range(4):
        layers(sc,g,k)
        picture(sc,cams[2],stack/('Layer-%d.png'%k),.75,40)
    sc,g,cams=load_scene(3)
    pic(1,'07-轻量全貌',1.,40)
    pic(2,'08-轻量月弧',.875,40)
def coords(sc):
    points=[]
    for o in sc.objects:
        if o.type!='MESH':continue
        v=np.empty(3*len(o.data.vertices),'f')
        o.data.vertices.foreach_get('co',v)
        points.append(v.reshape(-1,3))
    return np.vstack(points).astype('d')
def orbit(f,n):
    t=2*math.pi*f/n
    theta=t-.25*math.sin(2*t)
    # Nearly frontal on each side. At the two edge passes the crescent reveals its depth.
    tilt=math.radians(13.5)*math.sin(theta)
    roll=math.asin(V)*math.cos(theta)
    mat=Matrix.Rotation(theta,3,'Z') @ Matrix.Rotation(tilt,3,'X')
    eye=mat@Vector((0,-1,0));r=mat@Vector((1,0,0));up=mat@Vector((0,0,1))
    return Matrix((r*math.cos(roll)+up*math.sin(roll),up*math.cos(roll)-r*math.sin(roll),eye)).transposed()
def turntable(draft=False,start=0,end=None):
    sc,g,cams=load_scene()
    cam=cams[1];sc.camera=cam
    sc.render.resolution_x,sc.render.resolution_y=(528,792) if draft else (896,1344)
    sc.cycles.samples=8 if draft else 16
    sc.cycles.use_adaptive_sampling=False
    sc.cycles.max_bounces=4
    sc.cycles.diffuse_bounces=1;sc.cycles.glossy_bounces=2;sc.cycles.transmission_bounces=2
    sc.render.image_settings.compression=12
    sc.render.use_persistent_data=True
    frames=192
    pts=coords(sc)
    rng=[]
    for f in range(frames):
        rot=orbit(f,frames);p=pts@np.array(rot)
        lo=p.min(0);hi=p.max(0);rng.append([(hi+lo)*.5,hi-lo])
    rng=np.asarray(rng)
    centers=rng[:,0,:]
    for i in range(12):centers=(np.roll(centers,1,axis=0)+2*centers+np.roll(centers,-1,axis=0))*.25
    need=rng[:,1,:]+np.abs(centers-rng[:,0,:])*2
    span=max(np.max(need[:,0])*1.5,.0+np.max(need[:,1]))*1.108
    cam.data.ortho_scale=span
    print('PROJECTED SPAN',span,flush=True)
    folder=TMP/('draft' if draft else 'orbit')
    folder.mkdir(parents=True,exist_ok=True)
    seq=[0,31,48,72,96,144,174] if draft else range(start,min(end if end is not None else frames,frames))
    for f in seq:
        dest=folder/('%04d.png'%f)
        if not draft and dest.exists() and dest.stat().st_size>40000 and dest.read_bytes()[-8:-4]==b'IEND':continue
        rot=orbit(f,frames)
        position=rot@Vector(centers[f])+rot@Vector((0.,0.,4.65))
        cam.matrix_world=Matrix.Translation(position)@rot.to_4x4()
        sc.frame_set(f+1)
        sc.render.filepath=str(dest)
        bpy.ops.render.render(write_still=True)
        if f%12==0:print('ORBIT',f,'of',frames,flush=True)
    if not draft and all((folder/('%04d.png'%k)).is_file() for k in range(frames)):
        ff=shutil.which('ffmpeg')
        assert ff,'ffmpeg not found in PATH'
        dest=VIEW/'09-白龙弦月-环绕.mp4'
        subprocess.run([ff,'-v','error','-nostdin','-y','-framerate','24','-start_number','0','-i',str(folder/'%04d.png'),'-frames:v',str(frames),
           '-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p','-c:v','libx264','-preset','slow','-crf','15','-movflags','+faststart',
           '-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-an',str(dest)],check=True)
        print('WROTE',dest,flush=True)
if __name__=='__main__':
    prepare()
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else ['stills']
    if 'stills' in args:stills()
    if 'test' in args:turntable(True)
    if 'movie' in args:turntable(False,*[int(i) for i in args[args.index('movie')+1:]])

