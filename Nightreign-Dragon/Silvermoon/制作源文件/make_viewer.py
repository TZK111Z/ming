"""Assemble the offline viewer. Python stdlib only. No server and no network dependencies."""
import json,base64,hashlib
from pathlib import Path
src=Path(__file__).resolve().parent
root=src.parent
def encode(filepath):
    return base64.b64encode(filepath.read_bytes()).decode('ascii')
def main():
    opt=root/'工作预览'/'draft'/'0000.png'
    if not opt.exists():opt=root/'预览'/'01-全貌.png'
    refs={'master':root/'GLB'/'Silvermoon-00-Master.glb','lite':root/'GLB'/'Silvermoon-03-Lite.glb','poster':opt}
    template=(src/'viewer.html.in').read_text(encoding='utf-8')
    for k,f in refs.items():
        payload=encode(f)
        assert base64.b64decode(payload)==f.read_bytes()
        template=template.replace('%%'+k+'%%',payload)
    assert '%%' not in template
    html=root/'白龙弦月-交互预览.html'
    html.write_text(template,encoding='utf-8')
    print(html.name,html.stat().st_size,hashlib.sha256(html.read_bytes()).hexdigest())
if __name__=='__main__':main()
