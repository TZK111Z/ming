"""Verify this local package. Standard library only. Does not open game or user data."""
import hashlib
import json
import re
import struct
import sys
from pathlib import Path

BASE = Path(__file__).resolve().parents[1]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def member(relative):
    target = BASE / relative
    require(not Path(relative).is_absolute() and '..' not in Path(relative).parts, relative)
    require(target.is_file() and target.resolve().is_relative_to(BASE), relative)
    return target


def read_data(relative):
    return json.loads(member(relative).read_text(encoding='utf-8-sig'))


def digest(target):
    h = hashlib.sha256()
    with target.open('rb') as f:
        for part in iter(lambda: f.read(1048576), b''):
            h.update(part)
    return h.hexdigest()


def check():
    entries = set()
    lines = member('SHA256SUMS.txt').read_text(encoding='utf-8').splitlines()
    require(len(lines) > 0, 'empty file list')
    for line in lines:
        require(re.fullmatch(r'[0-9a-f]{64}  .+', line), 'bad manifest row')
        relative = line[66:]
        require(relative.casefold() not in entries, 'duplicate ' + relative)
        entries.add(relative.casefold())
        require(digest(member(relative)) == line[:64], 'SHA-256 mismatch: ' + relative)
    looks = read_data('Gallery/outfits.json')
    require(len(looks) == len({o['id'] for o in looks}) == 6, 'wardrobe')
    for look in looks:
        for side in ('front', 'back', 'detail', 'tail'):
            member(f"Gallery/{look['id']}-{side}.png")
    book = read_data('Story/book.json')
    for lang in ('engus', 'zhocn'):
        require(len(book[lang]['titles']) == len(book[lang]['pages']) == 4, lang)
    for i in range(1, 5):
        member(f'Story/folio/stroke-{i}.png')
    for i, level in enumerate(('Master', 'Detail', 'Standard', 'Lite')):
        path = member(f'Silvermoon/GLB/Silvermoon-{i:02d}-{level}.glb')
        with path.open('rb') as fp:
            magic, version, size, n, tag = struct.unpack('<4sIII4s', fp.read(20))
            require(magic == b'glTF' and version == 2 and tag == b'JSON', level)
            require(size == path.stat().st_size and 0 < n < size, level)
            obj = json.loads(fp.read(n))
            length, tag = struct.unpack('<I4s', fp.read(8))
            require(tag == b'BIN\0' and length + n + 28 == size, 'GLB envelope')
        require(all('uri' not in x for x in obj['images'] + obj['buffers']), 'external asset')
        primitives = [p for mesh in obj['meshes'] for p in mesh['primitives']]
        require(all(p.get('mode', 4) == 4 for p in primitives), 'non-triangular geometry')
        tri = sum(obj['accessors'][p['indices']]['count'] for p in primitives) // 3
        rec = read_data(f'Silvermoon/校验/Mesh-{i:02d}.json')
        require(tri == rec['triangles'] and rec['glb_sha256'] == digest(path), level)
        print(f'{level:9} {tri:>7} triangles, {len(obj["images"])} packed images')
    print(f'PASS: {len(lines)} listed files, 24 outfit views, 4 bilingual chapters, 4 GLBs.')


if __name__ == '__main__':
    try:
        check()
    except (ValueError, KeyError, OSError, struct.error, IndexError) as error:
        print('CHECK FAILED:', error, file=sys.stderr)
        sys.exit(1)
