"""Yerelleştirme dosyalarına erişim (üretici betikler için): godot/data/localization/<dil>/<konu>_l_<dil>.yml
  T = loc.load("english")              -> {anahtar: yazı}
  loc.text("$menus_quit$", "english")  -> yazının o dildeki hâli
  loc.put("clans", "clans_topic_x", "Türkçe", "English")  -> yoksa iki dile de ekler, "$anahtar$" döner
  loc.keep(yeni, eski, "jutsu", ["desc"])  -> üretilen veride yazı yerine eski anahtarı korur, yeni kayda anahtar açar
Yazının kendisi yml'de durur ve orada düzeltilir; üretici betik var olan anahtarın yazısını DEĞİŞTİRMEZ."""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "godot", "data", "localization")
LINE = re.compile(r'^ ([a-z0-9_]+): "(.*)"$')
TOK = re.compile(r"\$([A-Za-z0-9_]+)\$")
_cache = {}


def path(lang, domain):
    return os.path.join(DIR, lang, "%s_l_%s.yml" % (domain, lang))


def unesc(s):
    return re.sub(r'\\(["\\nt])', lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), s)


def esc(s):
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t")


def load(lang):
    if lang not in _cache:
        out = {}
        for fn in sorted(os.listdir(os.path.join(DIR, lang))):
            if fn.endswith(".yml"):
                for l in open(os.path.join(DIR, lang, fn), encoding="utf-8-sig"):
                    m = LINE.match(l.rstrip("\n"))
                    if m:
                        out[m.group(1)] = unesc(m.group(2))
        _cache[lang] = out
    return _cache[lang]


def text(s, lang="english"):
    t = load(lang)
    return TOK.sub(lambda m: t.get(m.group(1).lower(), m.group(0)), str(s or ""))


def template(s):
    """%s / %d biçimli yazı -> {1} {2} biçimli şablon"""
    n = [0]

    def one(m):
        if m.group(0) == "%%":
            return "%"
        n[0] += 1
        return "{%d%s}" % (n[0], "" if m.group(0) == "%s" else "|" + m.group(0)[1:])
    return re.sub(r"%%|%[+\-0]?\d*(?:\.\d+)?[sdf]", one, s)


def put(domain, key, tr, en=None):
    for lang, v in (("turkish", tr), ("english", en)):
        if v is not None and key not in load(lang):
            with open(path(lang, domain), "a", encoding="utf-8", newline="\n") as f:
                f.write(' %s: "%s"\n' % (key, esc(v)))
            load(lang)[key] = v
    return "$%s$" % key


def change(key, tr=None, en=None):
    """Var olan anahtarın yazısını değiştirir"""
    for lang, v in (("turkish", tr), ("english", en)):
        for fn in os.listdir(os.path.join(DIR, lang)) if v is not None else []:
            p = os.path.join(DIR, lang, fn)
            s = open(p, encoding="utf-8", newline="").read()
            n = re.sub(r'(?m)^ %s: ".*"' % re.escape(key), lambda m: ' %s: "%s"' % (key, esc(v)), s)
            if n != s:
                open(p, "w", encoding="utf-8", newline="").write(n)
                load(lang)[key] = v


def keep(new, old, domain, fields):
    added = 0
    for k, e in new.items():
        if not isinstance(e, dict):
            continue
        o = old.get(k, {}) if isinstance(old.get(k), dict) else {}
        for f in fields:
            v = e.get(f)
            if not isinstance(v, str) or not v.strip() or TOK.search(v):
                continue
            if TOK.search(str(o.get(f, ""))):
                e[f] = o[f]
            elif o.get(f) != v:   # yeni yazı: Türkçesi eklenir; İngilizcesi elle yazılana dek loc_check hata verir
                e[f] = put(domain, "%s_%s_%s" % (domain, re.sub(r"[^a-z0-9_]", "", k.lower()), f), v)
                added += 1
    return added
