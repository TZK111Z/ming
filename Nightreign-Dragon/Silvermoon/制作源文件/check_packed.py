"""Confirm that packed media survive reopening before any relink or save takes place."""
import sys,json,hashlib,bpy
from pathlib import Path
sys.dont_write_bytecode=True
src=Path(__file__).resolve().parent
root=src.parent
out={}
for lod,name in [(0,'白龙弦月.blend'),(3,'白龙弦月-轻量.blend')]:
    bpy.ops.wm.open_mainfile(filepath=str(root/name),load_ui=False,use_scripts=False)
    ref=json.loads((root/'校验'/('Mesh-%02d.json'%lod)).read_text(encoding='utf-8'))
    loaded=[i for i in bpy.data.images if i.type=='IMAGE' and i.users>0]
    assert sorted(i.name for i in loaded)==sorted(ref['textures'])
    for im in loaded:
        assert im.packed_file and len(im.packed_files)>0,im.name
        assert hashlib.sha256(im.packed_file.data).hexdigest()==ref['textures'][im.name]['sha256'],im.name
    links=bpy.utils.blend_paths(absolute=False,packed=False)
    assert not links,links
    out[name]={'images_embedded_on_open':len(loaded),'external_dependencies':links}
    print('PACKED BEFORE ANY CHANGES',name,len(loaded),'EXTERNAL',links,flush=True)
(root/'校验'/'Packed.json').write_text(json.dumps(out,ensure_ascii=False,indent=2),encoding='utf-8')
