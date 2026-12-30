class_name Lang
extends Translation
## Dil sistemi: data/localization/<dil>/<konu>_l_<dil>.yml. Kodda yazı değil ANAHTAR durur:
##   "$menus_settings$"                                       -> düz yazı (sabit tablolarda da kullanılır)
##   Lang.f("news_x_joined_y", {"who": Lang.who(p), "n": 3})  -> değişkenli cümle
## Anahtar ekrana çıkarken seçili dile çözülür (Label / Button / RichTextLabel kendiliğinden; çizilen yazılar için Lang.t).
## Kayıtlara da anahtar yazılır: dil değişince eski haberler de yeni dilde okunur.
## Şablonda: {n}  {n|d} {x|.1f}  {who|gen} (Türkçe ek: acc dat gen loc abl)  {who?he|she|they}  {n#day|days}
## Eski kayıtlardaki hazır Türkçe cümleler (anahtarsız) İngilizcede kaynak yazıdan geri bulunur (_legacy).

const DIR := "res://data/localization/"
const FOLDER := {"tr": "turkish", "en": "english"}
const NAMES := {"tr": "Türkçe", "en": "English"}
const CODES := ["tr", "en"]
const A := "\uE000"   # değişkenli cümle: A anahtar (B ad=değer)* C
const B := "\uE001"
const C := "\uE002"
const G := "\uE003"   # kişi değeri: ad G cinsiyet
const CASES := ["acc", "dat", "gen", "loc", "abl"]

static var inst: Lang = null
static var _files := {}      # dil -> {anahtar: yazı}
static var _parsed := {}     # yazı -> çözümlenmiş parçalar
static var _tok_rx: RegEx = null
static var _tr_rx: RegEx = null
static var _ph_rx: RegEx = null
static var _raw := {}        # kodda / veride Türkçe duran değerler ("öldü", "kaçak"...): kaynak yazı -> anahtar
static var _raw_low := {}   # aynı değerler küçük harfle ("annemi")
static var _src := {}        # kaynak yazı -> anahtar (hepsi)
static var _src_low := {}
static var _old: Array = []  # eski kayıt cümle kalıpları
var _cache := {}


## Dili uygula (açılışta ve Ayarlar'dan)
static func apply(code: String) -> void:
	code = code if code in CODES else "tr"
	if inst != null:
		TranslationServer.remove_translation(inst)
	inst = Lang.new()
	inst.locale = code
	table(code)
	TranslationServer.add_translation(inst)
	TranslationServer.set_locale(code)
	var ml = Engine.get_main_loop()
	var pg = ml.root.get_node_or_null("Progress") if ml is SceneTree else null
	var gm = ml.root.get_node_or_null("Game") if ml is SceneTree else null
	if pg and gm and not gm.profile.is_empty():
		pg.refresh_story()   # hikâye hedef yazıları
		var hud = ml.root.get_node_or_null("Hud")
		if hud and hud.has_method("objective_changed"):
			hud.objective_changed()


## Oyun kapanırken: çeviri sunucusu betikli çeviriyi kapanışta tutmasın (çökme)
static func shutdown() -> void:
	if inst != null:
		TranslationServer.remove_translation(inst)
	inst = null


static func code() -> String:
	return inst.locale if inst != null else "tr"


static func is_en() -> bool:
	return code() == "en"


## Tuş ataması değişince: çözülmüş yazılar yeniden kurulsun
static func flush() -> void:
	if inst != null:
		inst._cache.clear()


# ---------------------------------------------------------------------- dosyalar
static func table(lang_code: String) -> Dictionary:
	if _files.has(lang_code):
		return _files[lang_code]
	var out := {}
	var dir: String = DIR + String(FOLDER[lang_code]) + "/"
	var names := Array(DirAccess.get_files_at(dir))
	names.sort()
	for fn in names:
		if String(fn).ends_with(".yml"):
			_read(dir + String(fn), out)
	if out.is_empty():
		push_error("Lang: yazı dosyası bulunamadı: " + dir)
	_files[lang_code] = out
	return out


## Satır biçimi:  anahtar: "yazı"   (\n satır sonu, \" tırnak, \\ ters bölü; # ile başlayan satır açıklama)
static func _read(path: String, out: Dictionary) -> void:
	for line in FileAccess.get_file_as_string(path).split("\n", false):
		var q := line.find(": \"")
		if q <= 0 or line.strip_edges(true, false).begins_with("#"):
			continue
		var e := line.rfind("\"")
		if e <= q + 2:
			continue
		var v := line.substr(q + 3, e - q - 3)
		if v.contains("\\"):
			v = v.replace("\\\\", "\uE00F").replace("\\n", "\n").replace("\\t", "\t").replace("\\\"", "\"").replace("\uE00F", "\\")
		out[line.substr(0, q).strip_edges()] = v


static func _text(key: String, lang_code: String) -> String:
	var tb := table(lang_code)
	if tb.has(key):
		return tb[key]
	return String(table("tr").get(key, table("en").get(key, key)))


# ---------------------------------------------------------------------- kod içinden
## Yazıyı seçili dilde çöz (Label dışı yerler: 3B yazılar, çizilen yazılar)
static func t(s: String) -> String:
	if inst == null:
		return resolve(s, "tr")
	var r = inst._get_message(StringName(s), &"")
	return s if r == &"" else String(r)


## Yazının Türkçe kaynağı (oyun mantığı sözcük ararken; seçili dilden bağımsız)
static func src(s: String) -> String:
	return resolve(s, "tr")


## Değişkenli cümle; ekrana çıkarken çözülür, kayda da böyle yazılır. args: {ad: değer} ya da sırayla [değerler] / tek değer
static func f(key: String, args: Variant = {}) -> String:
	var o := A + _key(key)
	if args is Dictionary:
		for k in args:
			var v = args[k]
			if v is Array and v.size() == 1 and args.size() == 1:
				v = v[0]
			o += B + String(k) + "=" + _val(v)
	elif args is Array:
		for i in args.size():
			o += B + str(i + 1) + "=" + _val(args[i])
	else:
		o += B + "1=" + _val(args)
	return o + C


## Değişkenli cümle, hemen seçili dilde
static func tf(key: String, args: Variant = {}) -> String:
	return t(f(key, args))


## `kalıp % değerler` yerine: kalıp anahtar da olabilir ("$x$"), düz yazı da; sayı ise olağan kalan işlemi
static func fmt(tmpl: Variant, args: Variant) -> Variant:
	if tmpl is String or tmpl is StringName:
		var s := String(tmpl)
		if s.length() > 2 and s.begins_with("$") and s.ends_with("$"):
			return f(s, args)
		if _ph_rx == null:
			_ph_rx = RegEx.create_from_string("%(?!%)[-+0 ]*\\d*(?:\\.\\d+)?[sdf]")
		var n := _ph_rx.search_all(s).size()
		if n == 0:
			return s
		return s % (args.slice(0, n) if args is Array else args)
	return tmpl % args


## Yazının ayraçtan önceki bölümü ("Shukaku — Tek Kuyruk" -> "Shukaku"); anahtarsa ekrana çıkarken bölünür
static func head(s: Variant, sep: String) -> String:
	var x := str(s)
	return f("@head", {"x": x, "sep": sep}) if has_token(x) else x.split(sep)[0]


## Ayraçtan sonraki son bölüm ("Katon: Gōkakyū" -> "Gōkakyū")
static func tail(s: Variant, sep: String) -> String:
	var x := str(s)
	return f("@tail", {"x": x, "sep": sep}) if has_token(x) else x.split(sep)[-1]


## Sonda noktalama yoksa nokta koyar
static func dot(s: String) -> String:
	return f("@dot", {"x": s}) if has_token(s) else _dot(s)


static func _dot(s: String) -> String:
	s = s.strip_edges()
	return s if s.is_empty() or s[-1] in [".", "!", "?", "…"] else s + "."


## Çözülmüş yazıda sözcük değiştirir ("Hokage" -> "Kazekage")
static func swap(s: String, a: String, b: String) -> String:
	return f("@swap", {"x": s, "a": a, "b": b})


## Anahtarı olmayan iki dilli değer (jutsu adının anlamı gibi)
static func pick(tr_text: String, en_text: String) -> String:
	return f("@pick", {"tr": tr_text, "en": en_text})


## Kalıp bu değişkeni istiyor mu ("{gift}")
static func needs(s: String, arg: String) -> bool:
	return src(s).contains("{" + arg)


static func _key(k: String) -> String:
	return k.substr(1, k.length() - 2) if k.begins_with("$") else k


static func _val(v: Variant) -> String:
	return str(v)


## Kişi (kayıttaki sözlük): adı ve cinsiyeti birlikte taşınır; şablonda {who?he|she|they} çalışır. last: yalnız ön ad
static func who(d: Variant, last := false) -> String:
	if d is Object:
		return str(d.get("name"))
	if not d is Dictionary:
		return str(d)
	var n := str(d.get("name", ""))
	if last:
		n = n.split(" ")[-1]
	var g := String(d.get("gender", ""))
	if g == "" and d.get("look") is Dictionary:
		g = String(d["look"].get("gender", ""))
	return n + G + g if g in ["m", "f"] else n


## Kişinin kendi günlüğüne yazılan cümle: {me?his|her|their} o kişinin cinsiyetiyle çözülür
static func about(text: String, p: Dictionary) -> String:
	if not has_token(text) or text.contains(B + "me="):
		return text
	var w := who(p)
	if not w.contains(G):
		return text
	if text.begins_with(A) and not text.begins_with(A + "@") and _close(text, 0) == text.length() - 1:
		return text.left(-1) + B + "me=" + w + C
	if text.begins_with("$") and text.ends_with("$") and text.count("$") == 2:
		return f(text, {"me": w})
	return text


## Büyük / küçük harf işlemleri de ekrana çıkarken uygulanır (anahtarın kendisi bozulmasın)
static func cap(s: String) -> String:
	return f("@cap", {"x": s})


static func low(s: String) -> String:
	return f("@low", {"x": s})


## Cümle içine giren cümle: yalnız ilk harf küçülür ("Konoha'da elendi" özel adları korunur)
static func decap(s: String) -> String:
	return f("@decap", {"x": s})


static func upper(s: String) -> String:
	return f("@up", {"x": s})


# ---------------------------------------------------------------------- çözme
func _get_message(src_text: StringName, _ctx: StringName) -> StringName:
	var s := String(src_text)
	if s.length() < 2:
		return &""
	if _cache.has(s):
		return _cache[s]
	var r := resolve(s, locale)
	if _cache.size() > 4000:
		_cache.clear()
	_cache[s] = StringName(r) if r != s else &""
	return _cache[s]


static func has_token(s: String) -> bool:
	return s.contains(A) or s.contains("$")


static func resolve(s: String, lc: String) -> String:
	if not has_token(s):
		return s if lc == "tr" else _legacy(s, lc)
	if _tok_rx == null:
		_tok_rx = RegEx.create_from_string("\\$([A-Za-z0-9_]+)\\$")
	# değişkenli cümleler (iç içe olabilir)
	var out := ""
	var pos := 0
	while true:
		var a := s.find(A, pos)
		if a < 0:
			break
		var e := _close(s, a)
		if e < 0:
			break
		out += _plain(s.substr(pos, a - pos), lc)
		out += _render(s.substr(a + 1, e - a - 1), lc)
		pos = e + 1
	return out + _plain(s.substr(pos), lc)


static func _close(s: String, a: int) -> int:
	var depth := 0
	var i := a
	while i < s.length():
		var ch := s[i]
		if ch == A:
			depth += 1
		elif ch == C:
			depth -= 1
			if depth == 0:
				return i
		i += 1
	return -1


## "$anahtar$" geçen düz yazı; anahtarlar arasında kalan Türkçe değerler de çevrilir
static var _me_rx: RegEx


static func _plain(s: String, lc: String) -> String:
	if s == "":
		return s
	var out := ""
	var pos := 0
	if s.contains("$"):
		for m in _tok_rx.search_all(s):
			var k := m.get_string(1)
			var lk := k.to_lower()
			if not table("tr").has(lk) and not table("en").has(lk):
				continue
			out += _between(s.substr(pos, m.get_start() - pos), lc)
			var v := _text(lk, lc)
			if v.contains("{me?"):   # kişisi verilmemiş yaşam olayı: cinsiyetsiz söylenir
				if _me_rx == null:
					_me_rx = RegEx.create_from_string("\\{me\\?(?:[^{}|]*\\|)*([^{}|]*)\\}")
				v = _me_rx.sub(v, "$1", true)
			out += _up(v, lc) if k != lk else v
			pos = m.get_end()
	return out + _between(s.substr(pos), lc)


static func _between(s: String, lc: String) -> String:
	if lc == "tr" or s == "":
		return s
	var c := s.strip_edges()
	if c == "" or not _is_tr(c):
		return s
	var r := _legacy(c, lc)
	return s.replace(c, r) if r != c else s


static func _is_tr(s: String) -> bool:
	if _tr_rx == null:
		_tr_rx = RegEx.create_from_string("[çğıöşüÇĞİÖŞÜ]")
	return _tr_rx.search(s) != null


static func _up(s: String, lc: String) -> String:
	return s.to_upper() if lc != "tr" else s.replace("i", "İ").to_upper()


static func _lo(s: String, lc: String) -> String:
	return s.to_lower() if lc != "tr" else s.replace("I", "ı").replace("İ", "i").to_lower()


static func _render(body: String, lc: String) -> String:
	# üst düzeydeki B ayraçlarına böl
	var parts: PackedStringArray = []
	var depth := 0
	var last := 0
	for i in body.length():
		var ch := body[i]
		if ch == A:
			depth += 1
		elif ch == C:
			depth -= 1
		elif ch == B and depth == 0:
			parts.append(body.substr(last, i - last))
			last = i + 1
	parts.append(body.substr(last))
	var raw_key := String(parts[0])
	var key := raw_key.to_lower()
	var args := {}
	for i in range(1, parts.size()):
		var eq := parts[i].find("=")
		if eq > 0:
			args[parts[i].substr(0, eq).to_lower()] = parts[i].substr(eq + 1)
	if key.begins_with("@"):
		var x := resolve(String(args.get("x", "")), lc)
		match key:
			"@cap": return x.substr(0, 1).to_upper() + x.substr(1) if lc != "tr" else _up(x.substr(0, 1), lc) + x.substr(1)
			"@low": return _lo(x, lc)
			"@decap": return _lo(x.substr(0, 1), lc) + x.substr(1) if x.length() > 1 and x[1] == x[1].to_lower() else x
			"@up": return _up(x, lc)
			"@head": return x.split(String(args.get("sep", " (")))[0]
			"@tail": return x.split(String(args.get("sep", ": ")))[-1]
			"@dot": return _dot(x)
			"@swap": return x.replace(resolve(String(args.get("a", "")), lc), resolve(String(args.get("b", "")), lc))
			"@pick": return String(args.get(lc, args.get("en", "")))
		return x
	var out := ""
	var pos_i := 0
	var ord := args.values()
	for p in _parts(_text(key, lc)):
		if p is String:
			out += p
			continue
		var nm: String = p[0]
		var v := ""
		if args.has(nm):
			v = args[nm]
		elif nm.is_valid_int() and int(nm) <= ord.size():
			v = ord[int(nm) - 1]
		elif args.has(str(int(p[3]) + 1)):   # sıralı değerlerle çağrılan adlı şablon
			v = args[str(int(p[3]) + 1)]
		out += _apply(v, p, lc)
		pos_i += 1
	return _up(out, lc) if raw_key != key else out


## Şablonu parçala: düz yazı (String) ya da [ad, işlem, veri, sıra]
static func _parts(tmpl: String) -> Array:
	if _parsed.has(tmpl):
		return _parsed[tmpl]
	var out: Array = []
	var order: Array = []
	var pos := 0
	while true:
		var a := tmpl.find("{", pos)
		if a < 0:
			break
		var e := tmpl.find("}", a)
		if e < 0:
			break
		if a > pos:
			out.append(tmpl.substr(pos, a - pos))
		var body := tmpl.substr(a + 1, e - a - 1)
		var op := ""
		var nm := body
		var data: Variant = null
		for c in body.length():
			if body[c] in "|?#":
				op = body[c]
				nm = body.substr(0, c)
				data = body.substr(c + 1)
				break
		nm = nm.to_lower()
		if not nm in order:
			order.append(nm)
		if op == "?" or op == "#":
			data = Array(String(data).split("|"))
		out.append([nm, op, data, order.find(nm)])
		pos = e + 1
	if pos < tmpl.length():
		out.append(tmpl.substr(pos))
	_parsed[tmpl] = out
	return out


static func _apply(v: String, p: Array, lc: String) -> String:
	var g := ""
	var gi := v.find(G) if not v.contains(A) else -1   # iç cümlenin kişisi bu değerin cinsiyeti değildir
	var person := gi >= 0
	if person:
		g = v.substr(gi + 1, 1).to_lower()
		v = v.substr(0, gi)
	match String(p[1]):
		"?":
			var o: Array = p[2]
			var i := 0 if g == "m" else (1 if g == "f" else o.size() - 1)
			return String(o[mini(i, o.size() - 1)])
		"#":
			var o2: Array = p[2]
			return String(o2[0] if absf(resolve(v, lc).to_float()) == 1.0 else o2[o2.size() - 1])
		"|":
			var spec := String(p[2])
			if spec in CASES:
				return sfx(v if person else _value(v, lc), spec)
			if spec == "cap":
				var cv := _value(v, lc)
				return (cv.substr(0, 1).to_upper() if lc != "tr" else _up(cv.substr(0, 1), lc)) + cv.substr(1)
			if spec == "ord":
				return ordinal(int(v.to_float()), lc)
			if spec == "up":
				return _up(_value(v, lc), lc)
			if spec == "low":
				return _lo(_value(v, lc), lc)
			if spec.ends_with("d"):
				return ("%" + spec) % int(v.to_float())
			if spec.ends_with("f"):
				return ("%" + spec) % v.to_float()
			return ("%" + spec) % _value(v, lc)
	return v if person else _value(v, lc)


## Cümleye giren değer: anahtarsa çözülür; kodda Türkçe duran bilinen değerse çevrilir; özel ad olduğu gibi kalır
static func _value(v: String, lc: String) -> String:
	if v == "" or v.is_valid_float():
		return v
	if has_token(v):
		return resolve(v, lc)
	if lc == "tr":
		return v
	_index()
	return _legacy(v, lc) if _raw.has(v) or _raw_low.has(v) or _is_tr(v) else v


## Rakamla biten değerin okunuşu (ek ona göre gelir: 3'te, 6'da, 40'ta)
static func _spoken(s: String) -> String:
	if s == "" or not s[-1].is_valid_int():
		return s
	if s[-1] != "0":
		return ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"][int(s[-1])]
	var d := s.right(2)
	if d == "00":
		return "bin" if s.ends_with("000") else "yüz"
	return {"10": "on", "20": "yirmi", "30": "otuz", "40": "kırk", "50": "elli", "60": "altmış", "70": "yetmiş", "80": "seksen", "90": "doksan"}.get(d, "sıfır")


## Sıra sayısı: 5. / 5th
static func ordinal(n: int, lc: String) -> String:
	if lc != "en":
		return "%d." % n
	return "%d%s" % [n, "th" if (n / 10) % 10 == 1 else ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]]


const OWNED := ["ülkesi", "köyü", "vadisi", "ormanı", "dağı", "kalesi", "tapınağı", "gölü", "nehri", "akademisi", "hastanesi", "takımı", "çetesi", "klanı"]


## Türkçe hâl eki (büyük / küçük ünlü uyumu, kaynaştırma, sert ünsüz): "Reika" gen -> "Reika'nın"
static func sfx(name: String, kind: String) -> String:
	var lw := _spoken(_lo(name, "tr"))
	var last := ""
	for i in range(lw.length() - 1, -1, -1):
		if lw[i] in "aıoueiöüāīūēōâîû":
			last = lw[i]
			break
	if last == "":
		last = "e"
	var back := last in "aıouāūōâû"
	var rounded := last in "ouöüūōû"
	var v := ("u" if rounded else "ı") if back else ("ü" if rounded else "i")
	var w := "a" if back else "e"
	var end := lw.right(1)
	var ev := end in "aıoueiöüāīūēōâîû"
	var d := "t" if end in "fstkçşhp" else "d"
	if lw.get_slice_count(" ") > 1 and lw.split(" ")[-1] in OWNED:   # tamlama: "Ateş Ülkesi'nde", "Ülkesi'ni"
		match kind:
			"acc": return "%s'n%s" % [name, v]
			"dat": return "%s'n%s" % [name, w]
			"loc": return "%s'nd%s" % [name, w]
			"abl": return "%s'nd%sn" % [name, w]
	match kind:
		"acc": return "%s'%s%s" % [name, "y" if ev else "", v]
		"dat": return "%s'%s%s" % [name, "y" if ev else "", w]
		"gen": return "%s'%s%sn" % [name, "n" if ev else "", v]
		"loc": return "%s'%s%s" % [name, d, w]
		"abl": return "%s'%s%sn" % [name, d, w]
	return name


# ---------------------------------------------------------------------- Türkçe kaynak yazıdan geri bulma
static func _index() -> void:
	if not _src.is_empty():
		return
	var tb := table("tr")
	for k in tb:
		var v := String(tb[k])
		if v == "" or v.contains("{"):
			continue
		if not _src.has(v):
			_src[v] = k
		var lw := _fold(v)
		if not _src_low.has(lw):
			_src_low[lw] = k
		if String(k).begins_with("value_"):
			_raw[v] = k
			if v.substr(0, 1) != v.substr(0, 1).to_lower() and not v.contains(" "):
				_raw_low[_lo(v.substr(0, 1), "tr") + v.substr(1)] = k


static func _fold(s: String) -> String:
	return s.to_lower().replace("ı", "i").replace("i̇", "i")


## Anahtarsız yazı: kodda Türkçe duran değerler ve eski kayıtların cümleleri. Türkçe harf taşımayan yazıya (özel ad, zaten
## çevrilmiş İngilizce) yalnız bilinen değerse dokunulur: "Ten" (cilt), "At", "Kazan" gibi sözcükler bir daha çevrilmez.
static func _legacy(s: String, lc: String) -> String:
	_index()
	if _raw.has(s):
		return _text(_raw[s], lc)
	if _raw_low.has(s):   # "annemi" (tabloda "Annemi"): karşılığı da küçük harfle başlar
		var rl := _text(_raw_low[s], lc)
		return rl.substr(0, 1).to_lower() + rl.substr(1)
	if not _is_tr(s):
		return s
	if _src.has(s):
		return _text(_src[s], lc)
	var st := s.strip_edges()
	if st != s:
		return s.replace(st, _legacy(st, lc)) if st != "" else s
	var lw := _fold(s)
	if _src_low.has(lw):
		var v := _text(_src_low[lw], lc)
		return v.to_upper() if s == s.to_upper() else v
	if "\n" in s:
		var ls := s.split("\n")
		for i in ls.size():
			ls[i] = _legacy(ls[i], lc)
		return "\n".join(ls)
	var r := _old_match(s, lc)
	if r != "":
		return r
	var o := ""
	var pos := 0
	for m in _split_rx().search_all(s):
		o += _legacy(s.substr(pos, m.get_start() - pos), lc) + m.get_string()
		pos = m.get_end()
	return o + _legacy(s.substr(pos), lc) if pos > 0 else s


static var _sp: RegEx = null
static func _split_rx() -> RegEx:
	if _sp == null:
		_sp = RegEx.create_from_string("(?<=[.!?…])\\s+|\\s*(?:•|—|: |, |\\(|\\)|\\||«|»|\"|→)\\s*")
	return _sp


static func _old_match(s: String, lc: String) -> String:
	if _old.is_empty():
		_build_old()
	for o in _old:
		if not s.begins_with(o[2]) or not s.ends_with(o[3]) or s.find(o[4]) < 0:
			continue
		if o[0] is String:
			var made := RegEx.create_from_string(o[0])
			o[0] = made
		var m: RegExMatch = (o[0] as RegEx).search(s)
		if m == null:
			continue
		var args := A + String(o[1])
		var gi := 1
		for n in o[5]:
			args += B + String(n) + "=" + m.get_string(gi)
			gi += 1
		return resolve(args + C, lc)
	return ""


static func _build_old() -> void:
	var tb := table("tr")
	for k in tb:
		var v := String(tb[k])
		if not v.contains("{"):
			continue
		var pat := "^"
		var names: Array = []
		var head := ""
		var foot := ""
		var longest := ""
		var letters := 0
		var ps := _parts(v)
		for i in ps.size():
			var p = ps[i]
			if p is String:
				pat += _esc(p)
				letters += _count(p)
				if i == 0:
					head = p
				if i == ps.size() - 1:
					foot = p
				if p.length() > longest.length():
					longest = p
				continue
			if p[1] in ["?", "#"]:
				pat += ".*?"
				continue
			names.append(p[0])
			var spec := String(p[2]) if p[1] == "|" else ""
			if spec.ends_with("d"):
				pat += "([-+]?\\d+)"
			elif spec.ends_with("f"):
				pat += "([-+]?[\\d.]+)"
			elif spec in CASES:
				pat += "(.*?)'[a-zıöüşçğ]{1,4}"
			else:
				pat += "(.*?)"
		if letters < 3:
			continue
		_old.append([pat + "$", k, head, foot, longest, names])
	_old.sort_custom(func(a, b): return String(a[4]).length() > String(b[4]).length())


static func _count(s: String) -> int:
	var n := 0
	for ch in s:
		if ch.to_lower() != ch.to_upper():
			n += 1
	return n


static func _esc(s: String) -> String:
	var o := ""
	for ch in s:
		if ch in "\\^$.|?*+()[]{}":
			o += "\\"
		o += ch
	return o


## Eski kayıt: metin tablolarından gelmiş Türkçe yazılar anahtara çevrilir ki bugünkü tablolarla eşleşsin (adlara dokunmaz)
static func migrate(v: Variant, field := "") -> Variant:
	_index()
	if v is Dictionary:
		for k in v.keys():
			v[k] = migrate(v[k], str(k))
	elif v is Array:
		for i in v.size():
			v[i] = migrate(v[i], field)
	elif v is String and field != "name" and v.length() > 2 and _src.has(v) and not _raw.has(v) and _is_tr(v):
		return "$" + String(_src[v]) + "$"
	return v
