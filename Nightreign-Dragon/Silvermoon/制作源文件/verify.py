"""Reopen and independently inspect all six deliverables including binary glTF buffers."""
from pathlib import Path
import sys,struct,json,hashlib
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from release import *
def datafile(i):
    return json.loads((TESTS/('Mesh-%02d.json'%i)).read_text(encoding='utf-8'))
def scene_stats(report):
    bpy.context.view_layer.update()
    objects=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
    assert len(objects)==report['mesh_objects'],len(objects)
    assert {ob.name for ob in objects}==set(report['groups'])
    tri=0;coords=[];smallest=1e6;invalid_normals=0
    for ob in objects:
        me=ob.data;me.calc_loop_triangles()
        assert len(me.uv_layers)>0 and len(me.uv_layers.active.data)==len(me.loops)
        uv=np.empty(len(me.loops)*2,dtype='f')
        me.uv_layers.active.data.foreach_get('uv',uv)
        assert np.isfinite(uv).all()
        assert len(me.loop_triangles)==report['groups'][ob.name]['triangles'],ob.name
        tri+=len(me.loop_triangles)
        verts=np.empty(len(me.vertices)*3,'f')
        me.vertices.foreach_get('co',verts)
        p=verts.reshape((-1,3)).astype('f8')
        assert np.isfinite(p).all()
        M=np.array(ob.matrix_world);coords.append(p@M[:3,:3].T+M[:3,3])
        indices=np.empty(len(me.loop_triangles)*3,dtype='i')
        me.loop_triangles.foreach_get('vertices',indices)
        t=p[indices.reshape((-1,3))]
        a=.5*np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1)
        smallest=min(smallest,float(a.min()))
        assert np.all(a>0),(ob.name,np.count_nonzero(a==0))
        assert len(me.materials)>0
    P=np.vstack(coords)
    error=float(np.max(np.abs(np.ptp(P,axis=0)-np.array(report['span_m']))))
    assert tri==report['triangles'] and error<.000005,(tri,error)
    assert len([o for o in objects if 'Moonlight' in o.name])==3
    return dict(objects=len(objects),triangles=tri,smallest_triangle_m2=smallest,span_error_m=error,valid_uv=True)
def check_blend(i):
    r=datafile(i);assert sha(BLEND[i])==r['blend_sha256']
    bpy.ops.wm.open_mainfile(filepath=str(BLEND[i]),load_ui=False,use_scripts=False)
    sc=bpy.context.scene
    result=scene_stats(r)
    st=images()
    assert len(st)==len(r['textures'])
    for name in st:
        assert st[name]['sha256']==r['textures'][name]['sha256'],name
    result['packed_images']=len(st)
    group=next(o for o in sc.objects if o.get('asset_id')=='Silvermoon_A01')
    assert group.get('moon_charge')==0
    assert not bpy.data.libraries
    assert len([x for x in sc.objects if x.type=='CAMERA'])==6
    states=[]
    for layer in range(4):
        group['moon_charge']=layer;group.update_tag()
        bpy.context.view_layer.update();sc.frame_set(1)
        levels=[]
        for j in (3,2,1):
            m=bpy.data.materials['Crystal %02d  |  Moonlight'%j]
            v=next(a for a in m.node_tree.nodes if a.type=='BSDF_PRINCIPLED').inputs['Emission Strength'].default_value
            levels.append(round(v,2))
        assert levels==[3.03]*layer+[.28]*(3-layer),(i,layer,levels)
        states.append(levels)
    result['charge_states_0_to_3']=states
    print('PASS BLEND',i,result,flush=True)
    return result
def glb_inspect(i):
    r=datafile(i);assert sha(GLB[i])==r['glb_sha256']
    buf=GLB[i].read_bytes()
    magic,ver,total,n,key=struct.unpack_from('<4sIII4s',buf,0)
    assert magic==b'glTF' and ver==2 and total==len(buf) and key==b'JSON'
    doc=json.loads(buf[20:20+n].decode('utf-8'))
    size,bkey=struct.unpack_from('<I4s',buf,20+n)
    assert bkey==b'BIN\0' and size+n+28==total
    binbytes=memoryview(buf)[28+n:]
    assert 'cameras' not in doc and 'animations' not in doc
    assert all('uri' not in x for x in doc['buffers']+doc['images'])
    assert len(doc['images'])==len(r['textures']),(i,len(doc['images']),len(r['textures']))
    assert len(doc['meshes'])==r['mesh_objects']
    def view(k):
        b=doc['bufferViews'][k];start=b.get('byteOffset',0);end=start+b['byteLength']
        assert start>=0 and end<=size
        return binbytes[start:end],b
    def acc(k):
        a=doc['accessors'][k];data,b=view(a['bufferView'])
        dtype=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
        n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
        step=b.get('byteStride',dtype.itemsize*n)
        v=np.ndarray((a['count'],n),dtype,buffer=data,offset=a.get('byteOffset',0),strides=(step,dtype.itemsize))
        assert np.isfinite(v).all()
        return v
    for image in doc['images']:
        t,_=view(image['bufferView'])
        assert image['mimeType']=='image/png' and bytes(t[:8])==b'\x89PNG\r\n\x1a\n'
    tri=0;prims=0;tn=0;nml=0
    for ob in doc['meshes']:
        for p in ob['primitives']:
            assert p.get('mode',4)==4 and 'material' in p
            a=p['attributes']
            assert 'POSITION' in a and 'TEXCOORD_0' in a and 'NORMAL' in a
            coords=acc(a['POSITION']);normals=acc(a['NORMAL']);uv=acc(a['TEXCOORD_0'])
            indices=acc(p['indices'])
            assert indices.max()<len(coords) and len(coords)==len(normals)==len(uv)
            assert len(indices)%3==0
            nml+=int((np.linalg.norm(normals,axis=1)<.98).sum())
            if 'TANGENT' in a:
                assert len(acc(a['TANGENT']))==len(coords)
                tn+=1
            tri+=len(indices)//3;prims+=1
    assert tri==r['triangles'] and nml==0,(i,tri,nml)
    sc=clear()
    state=bpy.ops.import_scene.gltf(filepath=str(GLB[i]),merge_vertices=False,import_pack_images=True)
    assert 'FINISHED' in state
    result=scene_stats(r)
    result.update(embedded_textures=len(doc['images']),primitive_count=prims,tangent_primitive_count=tn,invalid_normals=nml,
                  materials=len(doc['materials']),file_bytes=total,external_files=0)
    print('PASS GLB',i,result,flush=True)
    if i in (0,3):
        cams=display(sc);picture(sc,cams['head'],TMP/('import-%d.png'%i),.46,12)
    return result
if __name__=='__main__':
    prepare()
    checks={'blender':bpy.app.version_string,'blends':{},'glbs':{}}
    for i in BLEND:checks['blends'][BLEND[i].name]=check_blend(i)
    for i in [0,3,1,2]:checks['glbs'][GLB[i].name]=glb_inspect(i)
    checks['all_passed']=True
    write_json(TESTS/'Reopen.json',checks)
    print('ALL FILES VERIFIED',flush=True)

