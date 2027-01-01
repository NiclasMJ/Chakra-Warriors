"""Completes a game built from the repository: terrain, world models, effects and baked outfits are not in git, so a plain build
crashes while loading the world. Takes them from the official release of the same version and puts the own build on top.

    python build.py test
    python tools/add_world.py              # Test/ShinobiYolu_TEST.pck
    python tools/add_world.py Oyun         # the build of "build.py main"
    python tools/add_world.py Test DIR     # DIR: folder of an installed game (default: Downloads), its blocks are not downloaded again

The official package is kept in _tmp/resmi/ (6 GB). Own files win for code, texts and project data; everything else is official."""
import glob, gzip, hashlib, os, shutil, struct, sys, time, urllib.request, zlib
from concurrent.futures import ThreadPoolExecutor
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEPO = os.path.join(ROOT, '_tmp', 'resmi')
PART = 1024 * 1048576
URL = 'https://github.com/Sokucushindo/Chakra-Warriors/releases/download/{0}/ChakraWarriors_{0}'
# own build wins here; the official copies of these folders are dropped completely (removed scripts / old texts must not stay)
OWN_DIRS = ('scripts/', 'shaders/', 'data/localization/', 'data/howto/', 'data/i18n/')
OWN_FILES = ('project.binary', '.godot/global_script_class_cache.cfg', '.godot/extension_list.cfg', 'cw_native.gdextension')


def get(url, a=None, b=None):
    for t in range(5):
        try:
            r = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
            if a is not None:
                r.add_header('Range', 'bytes=%d-%d' % (a, b - 1))
            d = urllib.request.urlopen(r, timeout=60).read()
            if a is not None and len(d) != b - a:
                raise IOError('download cut off')
            return d
        except Exception:
            if t == 4:
                raise
            time.sleep(2)


def blocks(raw):
    """Index of a release (make_pack.py): the blocks of the .pck"""
    L, cur = {}, None
    for l in gzip.decompress(raw).decode('utf-8').split('\n')[1:]:
        p = l.split(' ')
        if p[0] == 'f':
            cur = L[' '.join(p[3:])] = (int(p[1]), p[2], [])
        elif p[0] == 'b':
            cur[2].append((p[1], int(p[2]), int(p[3]), int(p[4])))
    return L['ChakraWarriors.pck']


def official(ver, inst):
    out = os.path.join(DEPO, ver + '.pck')
    if os.path.exists(out):
        return out
    os.makedirs(DEPO, exist_ok=True)
    url = URL.format(ver)
    size, sha, bl = blocks(get(url + '.cwm'))
    have, old = {}, os.path.join(inst, 'ChakraWarriors.pck')
    if os.path.exists(old) and os.path.exists(os.path.join(inst, 'version_blocks.dat')):
        o = 0
        for s, n, _, _ in blocks(open(os.path.join(inst, 'version_blocks.dat'), 'rb').read())[2]:
            have[s] = (o, n)
            o += n
    pos, o = {}, 0
    for s, n, c, y in bl:
        pos.setdefault(s, ([], n, c, y))[0].append(o)
        o += n
    tmp = out + '.tmp'
    with open(tmp, 'wb') as f:
        f.truncate(size)

    def put(s):
        at, n, c, y = pos[s]
        d = b''
        if s in have:
            with open(old, 'rb') as f:
                f.seek(have[s][0])
                d = f.read(n)
        if hashlib.sha256(d).hexdigest() != s:
            z, x = b'', y
            while x < y + c:
                e = min(y + c, (x // PART + 1) * PART)
                z += get('%s.cwp.%03d' % (url, x // PART + 1), x % PART, x % PART + e - x)
                x = e
            d = z if c == n else zlib.decompress(z, -15)
            assert hashlib.sha256(d).hexdigest() == s, 'damaged block'
        with open(tmp, 'r+b') as f:
            for p in at:
                f.seek(p)
                f.write(d)
    print('Official %s: %d MB to download...' % (ver, sum(v[2] for s, v in pos.items() if s not in have) >> 20), flush=True)
    with ThreadPoolExecutor(6) as ex:
        list(ex.map(put, pos))
    h = hashlib.sha256()
    with open(tmp, 'rb') as f:
        while x := f.read(1 << 24):
            h.update(x)
    assert h.hexdigest() == sha, 'the official package does not match its checksum'
    os.replace(tmp, out)
    return out


def index(f):
    """name -> (offset in file, size, md5, flags)"""
    f.seek(0)
    h = f.read(40)
    assert h[:4] == b'GDPC' and struct.unpack('<I', h[4:8])[0] == 4, 'unknown .pck format'
    base, at = struct.unpack('<2Q', h[24:40])
    f.seek(at)
    d = f.read()
    n, p, L = struct.unpack('<I', d[:4])[0], 4, {}
    for _ in range(n):
        k = struct.unpack('<I', d[p:p + 4])[0]
        name = d[p + 4:p + 4 + k].rstrip(b'\0').decode('utf-8')
        off, size = struct.unpack('<2Q', d[p + 4 + k:p + 20 + k])
        L[name] = (off + base, size, d[p + 20 + k:p + 36 + k], struct.unpack('<I', d[p + 36 + k:p + 40 + k])[0])
        p += 40 + k
    return L, base


def own(name, res):
    if name.startswith(OWN_DIRS) or name in OWN_FILES:
        return True
    return name.startswith('data/') and name.count('/') == 1 and name.endswith('.json') or name not in res


def merge(mine, off):
    out = mine + '.tmp'
    with open(mine, 'rb') as m:
        B, _ = index(m)
    if 'data/world_from.txt' in B:
        return None
    shutil.copyfile(off, out)
    with open(mine, 'rb') as m, open(out, 'r+b') as f:
        A, base = index(f)
        L = {k: v for k, v in A.items() if not k.startswith(OWN_DIRS)}
        f.seek(0, 2)
        n = 0
        for k, v in B.items():
            if not own(k, A) or k in L and L[k][2] == v[2]:
                continue
            f.write(b'\0' * (-f.tell() % 32))
            at = f.tell()
            m.seek(v[0])
            f.write(m.read(v[1]))
            L[k] = (at,) + v[1:]
            n += 1
        t = os.path.basename(off).encode()   # mark: this package is already complete
        L['data/world_from.txt'] = (f.tell(), len(t), hashlib.md5(t).digest(), 0)
        f.write(t)
        f.write(b'\0' * (-f.tell() % 32))
        at = f.tell()
        f.write(struct.pack('<I', len(L)))
        for k in sorted(L):
            b = k.encode('utf-8')
            b += b'\0' * (-len(b) % 4)
            f.write(struct.pack('<I', len(b)) + b + struct.pack('<2Q', L[k][0] - base, L[k][1]) + L[k][2] + struct.pack('<I', L[k][3]))
        f.seek(32)
        f.write(struct.pack('<Q', at))
    os.replace(out, mine)
    return n, len(L)


if __name__ == '__main__':
    d = os.path.join(ROOT, sys.argv[1] if len(sys.argv) > 1 else 'Test')
    inst = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.expanduser('~'), 'Downloads')
    ver = 'v' + open(os.path.join(ROOT, 'VERSION')).read().strip()
    pcks = glob.glob(os.path.join(d, '*.pck'))
    assert len(pcks) == 1, 'no built game in ' + d
    r = merge(pcks[0], official(ver, inst))
    print('Already complete.' if r is None else 'OK -> %s (%d own files on official %s, %d files in total)' % (pcks[0], r[0], ver, r[1]))
