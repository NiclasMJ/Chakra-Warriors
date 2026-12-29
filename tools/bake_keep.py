"""Pişmiş köylerde yalnız gerçekten değişeni yenile (build.py çağırır).

Dünya kodunda tek satır değişince bütün köyler yeniden pişer; dosyanın baytları her pişirmede değişir (kaynak kimlikleri,
sıkıştırma) ama köy aynıysa içerik özeti aynıdır (tests/bake_digest.gd). Özeti son derlemedekiyle aynı olan köyün eski
dosyası kullanılır: paketteki parçalar değişmez, launcher o köyü indirmez.
_tmp/bake_ship/<köy>.scn/.dat = son derlemede pakete giren dosyalar, ozet/ = özet önbelleği (silinirse köyler bir kez yeniden iner).
Köy kurulumu aynı kodla hep aynı sonucu vermeli: genel randf / shuffle / tohumsuz RandomNumberGenerator kullanma (Builder.mix / seeded).
"""
import hashlib, os, shutil, subprocess, sys


def _md5(*ps):
    h = hashlib.md5()
    for p in ps:
        with open(p, 'rb') as f:
            for b in iter(lambda: f.read(1 << 20), b''):
                h.update(b)
    return h.hexdigest()


def pick(root, proj, fresh):
    """fresh: köy -> [scn, dat] (yeni pişen). Dönüş: köy -> pakete konacak [scn, dat]."""
    ship = os.path.join(root, '_tmp', 'bake_ship')
    oz = os.path.join(ship, 'ozet')
    os.makedirs(oz, exist_ok=True)
    tool = os.path.join(proj, 'tests', 'bake_digest.gd')
    old = {v: [os.path.join(ship, '%s.%s' % (v, e)) for e in ('scn', 'dat')] for v in fresh}
    old = {v: c for v, c in old.items() if all(os.path.exists(p) for p in c)}
    tk = _md5(tool)[:8]
    key = {}
    todo = []
    for grp in (fresh, old):
        for v, c in grp.items():
            o = os.path.join(oz, '%s_%s_%s.txt' % (v, tk, _md5(*c)))
            key[c[0]] = o
            if v in old and not os.path.exists(o) and o not in [t[1] for t in todo]:
                todo.append((c[0], o))
    # baytı baytına aynıysa özet gerekmez
    todo = [t for t in todo if not any(key[fresh[v][0]] == key[old[v][0]] and t[1] == key[old[v][0]] for v in old)]
    if todo:
        print('Köyler son derlemedekiyle karşılaştırılıyor (%d dosya, ~%d sn)...' % (len(todo), 10 + 7 * len(todo)), flush=True)
        lst = os.path.join(ship, 'liste.txt')
        with open(lst, 'w', encoding='utf-8', newline='\n') as f:
            f.write('\n'.join('%s|%s' % (a.replace('\\', '/'), b.replace('\\', '/')) for a, b in todo))
        env = dict(os.environ, BD_LIST=lst.replace('\\', '/'))
        env.pop('BD_DETAY', None)
        subprocess.run([sys.executable, os.path.join(root, 'tools', 'hd.py'), '600', os.path.join(root, '_tmp', 'bake_ozet.txt'), '--log-file',
                        os.path.join(root, '_tmp', 'test_godot.log'), '--path', proj, '-s', 'res://tests/bake_digest.gd'], cwd=proj, env=env)
    out, kept, new = {}, [], []

    def rows(p):   # (sahne satırları, kayıt satırları)
        if not os.path.exists(p):
            return None
        r = sorted(open(p, encoding='utf-8').read().split('\n'))
        return [x for x in r if ' dat/' not in x], [x for x in r if ' dat/' in x]
    for v, c in fresh.items():
        a = rows(key[c[0]])
        b = rows(key[old[v][0]]) if v in old else None
        # sahne (büyük .scn) ve kayıt (küçük .dat) ayrı: yalnız ışık / nokta kaydı değişen köyün binaları yeniden inmez
        same = [key[c[0]] == key[old[v][0]] or (a is not None and b is not None and len(a[i]) > 0 and a[i] == b[i]) for i in (0, 1)] if v in old else [False, False]
        out[v] = [old[v][i] if same[i] else c[i] for i in (0, 1)]
        for i, e in enumerate(('scn', 'dat')):
            if not same[i]:
                shutil.copy(c[i], os.path.join(ship, '%s.%s' % (v, e)))
        (kept if same[0] else new).append(v)
    print('Köyler: %d köyün binaları değişmedi (eski dosya korunur), yenilenen: %s' % (len(kept), ', '.join(new) or 'yok'))
    return out
