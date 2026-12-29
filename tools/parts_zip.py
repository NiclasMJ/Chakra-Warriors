"""Parçalı zip: normal zip gibi açılır, ama içindeki her parça tek başına da indirilip açılabilir.

Oyuncu güncellerken paketin tamamını değil yalnız değişen parçaları indirir (launcher, HTTP Range ile aynı zip'in içinden).
Her dosya parçalara bölünür (oyun exe'sinde sınırlar paketteki dosyaların başlangıcıdır, büyükler 64 KB'lık dilimler);
her parça ayrı sıkıştırılıp uç uca eklenir (tam boşaltmalı deflate: geçerli tek akış). Parça listesi (gzip metin):
    CWP1 <zip adı>
    F|<boy>|<zip içindeki veri başlangıcı>|<dosya>
    <sha256'nın ilk 32 hanesi> <ham boy> <sıkışık boy>      (sırayla, uç uca)
"""
import gzip, hashlib, os, struct, time, zlib
from concurrent.futures import ThreadPoolExecutor

DILIM = 65536
PARTS = 'parts.dat'          # zip'te ve oyun klasöründe kurulu sürümün parça listesi
PREFIX = 'ChakraWarriors/'
GITHUB_MAX = 2 ** 31         # GitHub sürüm dosyası sınırı 2 GB


def pck_cuts(f, size):
    """Exe'ye gömülü Godot paketindeki dosyaların mutlak başlangıçları; paket yoksa boş."""
    f.seek(size - 12)
    n, mg = struct.unpack('<Q4s', f.read(12))
    if mg != b'GDPC':
        return []
    st = size - 12 - n
    f.seek(st)
    mg, fmt, _a, _b, _c, flags, base = struct.unpack('<4s5IQ', f.read(32))
    if mg != b'GDPC' or fmt < 3:
        return []
    dir_off = st + struct.unpack('<Q', f.read(8))[0]
    base += st if flags & 2 else 0
    f.seek(dir_off)
    cuts = {st, dir_off}
    for _ in range(struct.unpack('<I', f.read(4))[0]):
        f.seek(struct.unpack('<I', f.read(4))[0], 1)
        cuts.add(base + struct.unpack('<Q', f.read(8))[0])
        f.seek(8 + 16 + 4, 1)
    return sorted(c for c in cuts if 0 < c < size)


def _pack(b):
    c = zlib.compressobj(6, zlib.DEFLATED, -15)
    return hashlib.sha256(b).hexdigest()[:32], len(b), c.compress(b) + c.flush(zlib.Z_FULL_FLUSH), b


def _chunks(path):
    size = os.path.getsize(path)
    with open(path, 'rb') as f:
        cuts = pck_cuts(f, size) if path.endswith('.exe') and size > 12 else []
        f.seek(0)
        p = 0
        for e in cuts + [size]:
            while p < e:
                b = f.read(min(DILIM, e - p))
                p += len(b)
                yield b


def write(out, files):
    """files: [(zip içi ad, yol ya da bytes)]. out yazılır; parça listesini (bytes) döndürür."""
    t = time.localtime()
    dt = ((t.tm_year - 1980) << 9 | t.tm_mon << 5 | t.tm_mday, t.tm_hour << 11 | t.tm_min << 5 | t.tm_sec // 2)
    lines = ['CWP1 ' + os.path.basename(out)]
    central = []
    with open(out, 'wb') as z, ThreadPoolExecutor(max(2, (os.cpu_count() or 4) - 2)) as ex:
        def add(name, src, listed):
            nb = (PREFIX + name).encode()
            head = z.tell()
            z.write(b'\0' * (30 + len(nb)))
            data, crc, raw, rows = z.tell(), 0, 0, []
            it = _chunks(src) if isinstance(src, str) else (src[i:i + DILIM] for i in range(0, len(src), DILIM))
            while True:
                batch = [b for _, b in zip(range(512), it)]
                if not batch:
                    break
                for h, n, c, b in ex.map(_pack, batch):
                    z.write(c)
                    crc = zlib.crc32(b, crc)
                    raw += n
                    rows.append('%s %d %d' % (h, n, len(c)))
            z.write(b'\x03\x00')   # boş son blok: akış biter
            end = z.tell()
            if raw >= 2 ** 32 - 1 or end >= GITHUB_MAX:
                raise SystemExit('ZIP YAPILMADI: paket sınırı aştı (GitHub dosya başına 2 GB) - paketi küçült')
            common = struct.pack('<HHHHHIIIHH', 20, 0x800, 8, dt[1], dt[0], crc, end - data, raw, len(nb), 0)
            z.seek(head)
            z.write(b'PK\3\4' + common + nb)
            z.seek(end)
            central.append(b'PK\1\2' + struct.pack('<H', 20) + common + struct.pack('<HHHII', 0, 0, 0, 0, head) + nb)
            if listed:
                lines.append('F|%d|%d|%s' % (raw, data, name))
                lines.extend(rows)
        for name, src in files:
            add(name, src, True)
        parts = gzip.compress(('\n'.join(lines) + '\n').encode(), 9, mtime=0)
        add(PARTS, parts, False)
        cd = z.tell()
        z.write(b''.join(central))
        n = z.tell() - cd
        z.write(b'PK\5\6' + struct.pack('<HHHHIIH', 0, 0, len(central), len(central), n, cd, 0))
        if z.tell() >= GITHUB_MAX:
            raise SystemExit('ZIP YAPILMADI: paket sınırı aştı (GitHub dosya başına 2 GB) - paketi küçült')
    return parts
