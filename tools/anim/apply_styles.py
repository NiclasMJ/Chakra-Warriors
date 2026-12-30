# tai_styles.json -> fighting_styles.gd (menzil yakın, durma 1.6, açıklama) + yml yazıları (combat_*). python apply_styles.py [tarzlar]
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))).replace("\\", "/")
sys.path.insert(0, R + "/tools")
import loc
data = json.load(open(R + "/godot/data/anim/tai_styles.json", encoding="utf-8"))
only = sys.argv[1].split(",") if len(sys.argv) > 1 and sys.argv[1] else None
p = R + "/godot/scripts/combat/fighting_styles.gd"
b = open(p, "rb").read(); crlf = b"\r\n" in b
s = b.decode("utf-8").replace("\r\n", "\n")
for key, e in data.items():
	st = key[6:]
	if only and st not in only:
		continue
	m = re.search(r'\n\t"\w+": \{"name": "[^"]+", "key": "%s", "src": "[^"]+", "range": "([^"]+)", "stop": ([0-9.]+),\n\t\t"desc": "((?:[^"\\]|\\.)*)"' % re.escape(key), s)
	if not m:
		print("YOK", key); continue
	blk = m.group(0)
	nb = blk.replace('"range": "%s", "stop": %s,' % (m.group(1), m.group(2)), '"range": "yakın", "stop": 1.6,')
	tok = loc.TOK.search(m.group(3))
	if tok:
		loc.change(tok.group(1), e["desc"], e["desc_en"])
	else:
		nb = nb.replace('"desc": "%s"' % m.group(3), '"desc": "%s"' % loc.put("combat", "combat_style_%s_desc" % st, e["desc"], e["desc_en"]))
	s = s.replace(blk, nb)
out = s.replace("\n", "\r\n") if crlf else s
open(p, "wb").write(out.encode("utf-8"))
