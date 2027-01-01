"""Yerelleştirme denetimi (oyunu açmaz, birkaç saniye).
  python tools/loc_check.py          -> hatalar; hata yoksa 0, varsa 1 döner
  python tools/loc_check.py -v       -> kodda kalan çıplak Türkçe yazıları ve kullanılmayan anahtarları da listeler
Bakılanlar: her anahtar iki dilde de var mı, kodun kullandığı her anahtar tanımlı mı, şablondaki değişkenler çağrıda
veriliyor mu, iki dil aynı değişkenleri mi kullanıyor, satır biçimi bozuk mu, eski biçim (%s, %d) kalmış mı,
kodda Türkçe harfi olmayan Türkçe yazı ("Klan") duruyor mu (yml'de hiç geçmeyen sözcüğü tanıyamaz),
veri dosyalarında (jutsu, eşya, klan, beceri, tarih olayları, yer adları) İngilizcesi bulunamayan Türkçe yazı kalmış mı."""
import json
import os
import re
import sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")   # Windows konsolu (cp1252) Türkçe harfte çöküyordu
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOC = os.path.join(ROOT, "godot", "data", "localization")
SCR = os.path.join(ROOT, "godot", "scripts")
LANGS = ["turkish", "english"]
CASES = {"acc", "dat", "gen", "loc", "abl", "up", "low", "cap", "ord"}
LINE = re.compile(r'^ ([a-z0-9_]+): "((?:[^"\\]|\\["\\nt])*)"$')
VAR = re.compile(r"\{([^{}|?#]+)([|?#]?)([^{}]*)\}")
err, warn = [], []


def load(lang):
    out, seen = {}, {}
    d = os.path.join(LOC, lang)
    for fn in sorted(os.listdir(d)):
        if not fn.endswith("_l_%s.yml" % lang):
            err.append("%s/%s: dosya adı <konu>_l_%s.yml olmalı" % (lang, fn, lang))
        lines = open(os.path.join(d, fn), encoding="utf-8-sig").read().split("\n")
        if lines[0] != "l_%s:" % lang:
            err.append("%s/%s: ilk satır l_%s: olmalı" % (lang, fn, lang))
        for i, l in enumerate(lines[1:], 2):
            if not l.strip() or l.lstrip().startswith("#"):
                continue
            m = LINE.match(l)
            if not m:
                err.append("%s/%s:%d biçim bozuk: %s" % (lang, fn, i, l[:90]))
                continue
            k = m.group(1)
            if k in out:
                err.append("%s/%s:%d aynı anahtar ikinci kez (%s): %s" % (lang, fn, i, seen[k], k))
            out[k] = m.group(2)
            seen[k] = fn.split("_l_")[0]
    return out, seen


T = {}
W = {}
for lang in LANGS:
    T[lang], W[lang] = load(lang)
tr, en = T["turkish"], T["english"]
for a, b, n in ((tr, en, "İngilizcesi"), (en, tr, "Türkçesi")):
    for k in a:
        if k not in b:
            err.append("%s yok: %s" % (n, k))
for k in tr:
    if k in en and W["turkish"][k] != W["english"][k]:
        err.append("iki dilde ayrı dosyada: %s (%s / %s)" % (k, W["turkish"][k], W["english"][k]))


# öbür diller: eksik anahtar serbest (İngilizcesi görünür), bilinmeyen anahtar / değişken hata
def names(v):
    return {m.group(1) for m in VAR.finditer(v)} - {"me"}   # {me?his|her|their}: günlüğün sahibi, her günlük cümlesinde verilir


for lang in LANGS:
    for k, v in T[lang].items():
        if not v.strip() and tr.get(k, "").strip():
            err.append("%s boş: %s" % (lang, k))
        if re.search(r"%(?:[+\-0]?\d*(?:\.\d+)?[sdf]|%)(?![A-Za-zçğıöşü])", v) and not re.search(r"%\d+", v):
            err.append("%s eski biçim kalmış: %s = %s" % (lang, k, v[:90]))
        if v.count("{") != v.count("}"):
            err.append("%s süslü ayraç eşleşmiyor: %s = %s" % (lang, k, v[:90]))
        if "$" in v:
            err.append("%s yazının içinde anahtar işareti: %s = %s" % (lang, k, v[:90]))
        for m in VAR.finditer(v):
            if m.group(2) == "|" and m.group(3) not in CASES and not re.fullmatch(r"[+-]?0?\d*(\.\d+)?[dfs]?", m.group(3)):
                err.append("%s bilinmeyen biçim {%s|%s}: %s" % (lang, m.group(1), m.group(3), k))
            if m.group(2) == "?" and m.group(3).count("|") not in (1, 2):
                err.append("%s {%s?..} iki ya da üç seçenek ister: %s" % (lang, m.group(1), k))
            if m.group(2) == "#" and m.group(3).count("|") != 1:
                err.append("%s {%s#..} tekil|çoğul ister: %s" % (lang, m.group(1), k))
for k in tr:
    if k in en and names(en[k]) != names(tr[k]):
        (err if names(en[k]) - names(tr[k]) else warn).append("değişkenler farklı: %s  tr=%s en=%s" % (k, sorted(names(tr[k])), sorted(names(en[k]))))

OTHER = sorted(d for d in os.listdir(LOC) if d not in LANGS and os.path.isdir(os.path.join(LOC, d)))
for lang in OTHER:
    t, _ = load(lang)
    for k, v in t.items():
        if k not in en:
            err.append("%s: İngilizcede olmayan anahtar: %s (python tools/loc_packs.py --prune)" % (lang, k))
        elif names(v) - names(en[k]):
            err.append("%s: %s İngilizcede olmayan değişken: %s" % (lang, k, sorted(names(v) - names(en[k]))))

# --- kod ve veri
used = set()
TOK = re.compile(r"\$([A-Za-z0-9_]+)\$")
CALL = re.compile(r'\b(?:Lang|L|Lg)\.(?:f|tf)\(')
KEY = re.compile(r'^\s*"\$?([a-z0-9_]+)\$?"(?:\s+if\b.*\belse\s*"\$?([a-z0-9_]+)\$?")?[\s\\]*$', re.S)


def first_arg(s, i):
    """çağrının ilk değeri ve ardından gelen virgülün yeri (yoksa -1)"""
    depth, j, q = 0, i, ""
    while j < len(s):
        c = s[j]
        if q:
            if c == "\\":
                j += 1
            elif c == q:
                q = ""
        elif c in "\"'":
            q = c
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            if depth == 0:
                return s[i:j], -1
            depth -= 1
        elif c == "," and depth == 0:
            return s[i:j], j
        j += 1
    return s[i:], -1


def args_of(s, i):
    """i: çağrıdaki ilk virgülden sonrası -> verilen değişken adları (sözlükse) ya da sayı (dizi / tek değer), yoksa None"""
    while i < len(s) and s[i] in " \t\r\n":
        i += 1
    if i >= len(s) or s[i] not in "{[":
        return None   # değişken ya da tek değer: sayısı buradan bilinmez
    op, depth, j, q, keys, n, top = s[i], 0, i, "", [], 1, i + 1
    while j < len(s):
        c = s[j]
        if q:
            if c == "\\":
                j += 1
            elif c == q:
                q = ""
        elif c in "\"'":
            q = c
            if depth == 1 and op == "{":
                m = re.compile(r'"([^"]*)"\s*:').match(s, j)
                if m and s[top:j].strip() == "":
                    keys.append(m.group(1))
        elif c in "([{":
            depth += 1
        elif c in ")]}":
            depth -= 1
            if depth == 0:
                break
        elif c == "," and depth == 1:
            n += 1
            top = j + 1
        j += 1
    return set(keys) if op == "{" else n


bare = []
raw = ""
# Türkçe harfi olmayan Türkçe yazı ("Klan", "Can", "Cinsiyet"): oyun bunu tanıyamaz, İngilizcede de Türkçe kalır.
# Aranan: yml'deki bir Türkçe yazının birebir aynısı ya da yalnız Türkçede geçen bir sözcük taşıyan yazı.
WORD = re.compile("[a-zçğıöşüâāēīōū]{3,}")
wset = lambda t: set(WORD.findall(" ".join(VAR.sub(" ", v) for v in t.values()).lower()))
ROMAJI = set("uchi ura omote kame shippo shodai doku garuda okarina kazan gudōdama kanon emi hōseki kozō pāka jaketto kunoichi chunin jonin hyuga".split())   # Japonca adlar
TR_ONLY = wset(tr) - wset(en) - ROMAJI
SURNAMES = {"Omote Renge", "Ura Renge", "Hai Pāka", "Hai Jaketto", "Hai Kunoichi", "Baba", "Hata", "Oda", "Seki", "Kazan", "Kin", "Emi", "Kanon", "Alt", "Doku", "Garuda", "Okarina"}   # ad / tuş, yazı değil
# oyuncuya gösterilmeyen aranan sözcükler: "dosya sonu": sözcükler
SEARCHED = {"core/missions.gd": {"han sahibi", "eski kale"}, "core/mission_work.gd": {"kahraman suyu"}, "ui/notify_log.gd": {"av listesi", "silah ver"},
    "core/world_people.gd": {"haritadan sildi", "yerle bir", "kuyruklu canavar", "feda etti"}, "combat/limbs.gd": {"sol kolunu"},
    "world/city_landscape.gd": {"Peyzaj", "Patika"},
    "core/main.gd": {"SAYIM dugum %d | nesne %d | kaynak %d | yetim %d | bellek %d MB"}}
VALUES = {v for k, v in tr.items() if W["turkish"][k] == "value"}
EXACT = {v for k, v in tr.items() if v != en.get(k) and W["turkish"][k] != "legacy"}
NOT_SHOWN = re.compile(r"(?:[=!]=|\bin|\b(?:print|printerr|prints|push_error|push_warning|begins_with|ends_with|contains|replace|trim_prefix|trim_suffix|split|find|rfind|count|get|has|erase|get_node|get_node_or_null|has_node|get_meta|set_meta|has_meta|g)\()\s*$")


def ascii_turkish(s, i, v):
    t = re.sub(r"%[-+0-9.]*[sdf]|\[[^\]]*\]|\\[nt]", " ", v).strip()
    if not t or "$" in v or "/" in v or "_" in v or v in VALUES or v in SURNAMES or "|%" in v or re.search("[çğıöşüÇĞİÖŞÜ]", v):
        return False
    if t not in EXACT and not set(WORD.findall(t.lower())) & TR_ONLY:
        return False
    if not re.search("[A-Z]", t[:4]) and " " not in t:   # tek küçük sözcük: iç ad
        return False
    a = s.rfind("\n", 0, i) + 1
    before, after = s[a:i - 1], s[i + len(v) + 1:i + len(v) + 40].split("\n")[0]
    return not (NOT_SHOWN.search(before) or re.match(r"\s*(?::|\]\s*(?:=|\.|\)|$)|[=!]=|in\b)", after)
                or re.search(r"\bprint\w*\(|push_(?:error|warning)\(|Lang\.src\(", before))


def strings(s):
    """koddaki yazılar (açıklamalar atlanır; birden çok satıra yayılanlar da) -> (yer, yazı)"""
    i, q, st = 0, "", 0
    while i < len(s):
        c = s[i]
        if not q:
            if c == "#":
                i = s.find("\n", i)
                if i < 0:
                    return
            elif s.startswith('"""', i):
                i = s.find('"""', i + 3) + 2
                if i < 2:
                    return
            elif c in "\"'":
                q, st = c, i + 1
        elif c == "\\":
            i += 1
        elif c == q:
            yield st, s[st:i]
            q = ""
        i += 1


for d, _, fs in os.walk(SCR):
    for fn in fs:
        if not fn.endswith(".gd"):
            continue
        p = os.path.join(d, fn)
        rel = os.path.relpath(p, ROOT).replace(os.sep, "/")
        s = open(p, encoding="utf-8").read()
        raw += s
        if rel.endswith("core/lang.gd"):
            continue
        ln = lambda i: s.count("\n", 0, i) + 1
        for m in TOK.finditer(s):
            k = m.group(1).lower()
            used.add(k)
            if k not in tr:
                err.append("%s:%d tanımsız anahtar: %s" % (rel, ln(m.start()), k))
        for m in CALL.finditer(s):
            first, comma = first_arg(s, m.end())
            km = KEY.match(first)
            if not km:
                continue
            got = args_of(s, comma + 1) if comma >= 0 else set()
            for k in filter(None, km.groups()):
                used.add(k)
                if k not in tr:
                    err.append("%s:%d tanımsız anahtar: %s" % (rel, ln(m.start()), k))
                    continue
                for lang in LANGS:
                    need = names(T[lang].get(k, ""))
                    if isinstance(got, set):
                        pos = {x for x in need if x.isdigit() and int(x) <= len(got)}
                        if need - got - pos:
                            err.append("%s:%d %s (%s) eksik değişken: %s, verilen %s" % (rel, ln(m.start()), k, lang, sorted(need - got), sorted(got)))
                    elif got is not None and len(need) > got:
                        err.append("%s:%d %s (%s) %d değişken ister, %d verilmiş" % (rel, ln(m.start()), k, lang, len(need), got))
        for i, v in strings(s):
            if re.search("[çğıöşüÇĞİÖŞÜ]", v) and " " in v:
                bare.append("%s:%d %s" % (rel, ln(i), v[:110].replace("\n", "\\n")))
            if ascii_turkish(s, i, v) and not any(rel.endswith(f) and v in w for f, w in SEARCHED.items()):
                warn.append("%s:%d kodda Türkçe yazı, İngilizcede çevrilmez: %s" % (rel, ln(i), v[:90]))
for fn in ("jutsu", "items", "clans", "skills", "tarih"):
    s = open(os.path.join(ROOT, "godot", "data", fn + ".json"), encoding="utf-8").read()
    for m in TOK.finditer(s):
        used.add(m.group(1).lower())
        if m.group(1).lower() not in tr:
            err.append("data/%s.json tanımsız anahtar: %s" % (fn, m.group(1)))
    json.loads(s)
    raw += s
# verideki anahtarsız yazı: oyun onu İngilizcede yalnız parçaları yml'deki Türkçesiyle birebir aynıysa bulur (Lang._legacy)
TRCH = re.compile("[çğıöşüÇĞİÖŞÜ]")
SPLIT = re.compile(r'(?<=[.!?…])\s+|\s*(?:•|—|: |, |\(|\)|\||«|»|"|→)\s*')   # lang.gd _split_rx ile aynı
fold = lambda t: t.lower().replace("i\u0307", "i").replace("ı", "i")
PLAIN = {fold(v) for v in tr.values() if v and "{" not in v}


def untranslated(s, sentence):
    if "$" in s or s in VALUES or TRCH.search(s) and fold(s) in PLAIN:
        return False
    for part in SPLIT.split(s):
        if TRCH.search(part):
            if fold(part.strip()) not in PLAIN:
                return True
        elif sentence and part not in VALUES and set(WORD.findall(part.lower())) & TR_ONLY:   # Türkçe harfi yok: oyun tanıyamaz
            return True
    return False


def texts(o, fields):
    if isinstance(o, dict):
        for k, v in o.items():
            if isinstance(v, str):
                if k in fields:
                    yield k, v
            else:
                yield from texts(v, fields)
    elif isinstance(o, list):
        for v in o:
            yield from texts(v, fields)


for fn, fields in (("jutsu", ("name", "desc", "meaning")), ("items", ("name", "desc")), ("clans", ("name", "desc", "kg")), ("skills", ("name", "desc")),
        ("tarih", ("t", "b", "l", "s")), ("world/pois", ("name",)), ("world/world", ("name",))):
    for k, v in texts(json.load(open(os.path.join(ROOT, "godot", "data", fn + ".json"), encoding="utf-8")), fields):
        if untranslated(v, k != "name") or fn == "tarih" and "$" not in v:
            err.append("data/%s.json İngilizcesi yok: %s" % (fn, v[:110]))
# value_*: kodda Türkçe duran sözcük birebir aranır; yml'deki Türkçesi değişirse İngilizcesi bulunamaz
for d in ("", "world"):   # yer adları dünya verisinde
    dd = os.path.join(ROOT, "godot", "data", d)
    raw += "".join(open(os.path.join(dd, f), encoding="utf-8").read() for f in os.listdir(dd) if f.endswith(".json"))
low = raw.lower()
for k, v in tr.items():
    if W["turkish"][k] == "value" and k not in used:
        for part in re.split(r"\{[^}]*\}", v.lower()):
            if part.strip() and part not in low:
                warn.append("%s: Türkçesi kodda bu yazımla yok (yalnız eski kayıtta ise legacy'ye taşı): %s" % (k, v[:70]))
                break

for e in err[:60]:
    print("HATA", e)
for w in warn[:40]:
    print("uyarı", w)
if "-v" in sys.argv:
    print("\n".join("çıplak " + b for b in bare))
    print("\n".join("kullanılmayan " + k for k in tr if k not in used and W["turkish"][k] not in ("legacy", "value")))
print("loc_check: %s, %d hata, %d uyarı; %d anahtar x %d dil, kodda %d anahtar; çıplak Türkçe yazı %d, kullanılmayan %d" % (
    "HATA VAR" if err else "TEMİZ", len(err), len(warn), len(tr), len(LANGS), len(used), len(bare),
    sum(1 for k in tr if k not in used and W["turkish"][k] not in ("legacy", "value"))))
sys.exit(1 if err else 0)
