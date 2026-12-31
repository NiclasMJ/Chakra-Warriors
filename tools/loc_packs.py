"""Oyunla gelen öbür dillerin durumu: python tools/loc_packs.py
Her dil localization/<klasör>/ altında, konu dosyaları İngilizceyle aynı anahtarları taşır; eksik anahtar oyunda İngilizce görünür.
  python tools/loc_packs.py            -> dil başına kapsam
  python tools/loc_packs.py german     -> o dilde eksik anahtarlar (İngilizcesiyle)
  python tools/loc_packs.py --prune    -> İngilizcede artık olmayan anahtarları dil dosyalarından siler"""
import os
import re
import sys

import loc

EN = loc.load("english")
langs = sorted(d for d in os.listdir(loc.DIR) if d not in ("english", "turkish") and os.path.isdir(os.path.join(loc.DIR, d)))
arg = sys.argv[1] if len(sys.argv) > 1 else ""
need = {k for k in EN if not k.startswith("legacy_")}
if arg == "--prune":
    for lang in langs:
        n = 0
        for fn in os.listdir(os.path.join(loc.DIR, lang)):
            p = os.path.join(loc.DIR, lang, fn)
            ls = open(p, encoding="utf-8").read().split("\n")
            keep = [l for l in ls if not (m := re.match(r" ([a-z0-9_]+): ", l)) or m.group(1) in EN]
            if len(keep) != len(ls):
                n += len(ls) - len(keep)
                open(p, "w", encoding="utf-8", newline="\n").write("\n".join(keep))
        print("%-22s %d silindi" % (lang, n))
elif arg:
    t = loc.load(arg)
    for k in sorted(need - set(t)):
        print("%s: %s" % (k, EN[k].replace("\n", "\\n")))
else:
    for lang in langs:
        t = loc.load(lang)
        print("%-22s %5d / %d  (%%%.0f)" % (lang, len(need & set(t)), len(need), 100.0 * len(need & set(t)) / len(need)))
