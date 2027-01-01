extends Node
const SiteFit := preload("res://scripts/world/site_fit.gd")
const WalkRoute := preload("res://scripts/core/walk_route.gd")
const WH = preload("res://scripts/core/weapon_holders.gd")
## Görev sistemi (autoload "Missions"). Rank: D C B A S.
## Görevler çok adımlıdır: her adımın türü (goto, talk, kill, collect, escort, stealth, chase, defend, track, points, babysit, cat, boss),
## kendi hedef işareti (pusula/ışık sütunu/mini harita) ve metni vardır. Konumlar procedural: görev masasının köyü çevresinden seçilir.
## Ayrıca Bingo Kitabı (Aranıyor listesi): ödüllü kaçak ninjalar, saklandıkları bölge, muhbirler.

const REWARD := {"D": [80, 110], "C": [240, 260], "B": [600, 380], "A": [1600, 900], "S": [6000, 2500]}
const RANK_FOR := {0: ["D"], 1: ["D", "C"], 2: ["C", "B"], 3: ["B", "A", "S"], 4: ["A", "S"], 5: ["A", "S"], 6: ["A", "S"]}
const RANK_IDX := {"D": 0, "C": 1, "B": 2, "A": 3, "S": 4}
const REP_GAIN := {"D": 2, "C": 5, "B": 10, "A": 20, "S": 40}
const GEAR_CHANCE := {"D": 0.15, "C": 0.35, "B": 0.6, "A": 0.9, "S": 1.0}

var board: Array = []
var board_village = ""
var pickups: Array = []       # görev boyunca yaşayan düğümler
var step_nodes: Array = []    # yalnız bu adımın düğümleri
var npcs := {}                # görev NPC'leri: id -> QuestNPC
var st := {}                  # adımın çalışma durumu (sayaçlar)
var target_marker = Vector3.ZERO
var has_marker = false
var target_name = ""          # hedef okunun yanında yazan isim
var story_target = false      # hedef görevden değil hikâye adımından geliyor

## Hikâye adımı -> hedef: [etkileşim türü | "village" | "story_camp", "", gösterilen isim]
const STORY_TARGETS := {
	0: ["academy", "", "$missions_ninja_academy$"], 1: ["academy", "", "$missions_academy_courtyard$"], 2: ["academy", "", "$talk_academy_teacher$"],
	3: ["academy", "", "$missions_academy_courtyard$"], 4: ["lookout", "", "$missions_lookout_climb$"], 5: ["training", "", "$friends_training_ground$"],
	6: ["mission_board", "", "$missions_mission_desk_3$"], 7: ["mission_board", "", "$progress_kage_tower$"], 8: ["story_camp", "", "Haydut Kampı"],
	9: ["chunin_exam", "", "$missions_stadium_chunin_exam$"], 10: ["chunin_exam", "", "$missions_chunin_exam$"], 11: ["sage", "", "$missions_hidden_waterfall$"],
	12: ["mission_board", "", "$missions_mission_desk_rank$"], 13: ["anbu", "", "$progress_anbu_headquarters$"],
}
var _story_cache := {}


func active() -> Dictionary:
	return Game.profile.get("active_mission", {})


## KURAL: oyuncu bir işin ortasındayken (görev, yol antrenmanı, sınav, boss) dünya araya kimseyi sokmaz —
## av-ninjaları, Akatsuki çifti, yol olayları, tanıyan köy takımları, köy baskını bekler
func quiet() -> bool:
	if Game.has_meta("arena"):
		return true   # arena deneme sürümü: araya olay / doğuş girmez
	if Game.has_meta("kamui_space"):
		return true   # oyuncu Kamui boyutunda: dünyada olay / doğuş yok
	if Game.has_meta("time_skip"):
		return true   # zaman atlanıyor: dünya yalnız kayıtta işler, sahne / ulak / doğuş yok
	if Game.has_meta("etkinlik_suruyor"):
		return true   # şenlik oyunu / köy müsabakası sürüyor
	if LazyFx.g("Friends").toren():
		return true   # cenaze töreni sürüyor
	if Game.profile.is_empty():
		return false
	if not active().is_empty() or (is_instance_valid(LegendPaths._node) and not LegendPaths._node.drill.is_empty()):
		return true
	if int(ChuninExam.stage) != 0 or Exams.cur != "":
		return true
	if Game.player and Game.player.get("scene_hold") and float(Game.player.input_locked) > 0.0:
		return true   # ara sahne (miras, son nefes, son düello, tören): ulak / olay araya girmez
	_bb_prune()   # ölen / silinen hedefin bayat kaydı sessizliği sonsuza dek açık tutmasın (#78/#79)
	if not _bb_spawned.is_empty():   # Bingo Kitabı hedefi (jinchūriki dahil) sahnede: av sürüyor
		return true
	return Hud.boss != null and is_instance_valid(Hud.boss)


func _vpos(id: String, dx := 0.0, dy := 0.0) -> Vector3:
	var v = Game.village(id)
	return Game.from_map(Vector2(float(v["x"]) + dx, float(v["y"]) + dy))


## [x, y] harita noktası -> dünya
func _w(p) -> Vector3:
	var q: Vector3 = Game.from_map(Vector2(float(p[0]), float(p[1])))
	# Kumo iğne tepelerin üstünde: tepelerin arasına düşen görev noktası bulutun altında kalıyordu (2026-12-31 oyuncular); en yakın tepeye
	if _bulutta(q.x, q.z):
		q = Game.kumo_bl._onto(q)
	return q


## Kumo'nun tepeleri arasındaki boşluk (altı bulut): görev, kişi, eşya konmaz
static func _bulutta(x: float, z: float) -> bool:
	var kb = Game.kumo_bl
	return kb != null and Vector2(x - kb.O.x, z - kb.O.z).length() < 650.0 and is_nan(kb.height_local(x - kb.O.x, z - kb.O.z))


## "Kage'ye rapor ver" adımının yeri: Kage kulesinin gerçek kapısı (Kumo'da merdivenin dibi). Eskiden köyün ortasından ölçülen bir
## noktaydı, yeni köylerde yapının içine düşüp görev bitmiyordu (2026-12-31 tyerwq.png). Eski kayıtlardaki görev de böyle düzelir
var _rapor_c := {}
func _goto_yeri(s: Dictionary) -> Vector3:
	if Lang.src(String(s.get("name", ""))) != "Kage Kulesi":
		return _w(s["at"])
	var vid := String(active().get("village", Progress.home()))
	var c: Array = _rapor_c.get(vid, [])
	if c.is_empty() or Game.now() > float(c[1]) or Game.now() < float(c[1]) - 5.0:
		var dr: Dictionary = LazyFx.g("KageSummit").host_door(vid)
		var p: Vector3 = _w(s["at"]) if dr.is_empty() else (dr["pos"] as Vector3)
		if vid == "kumo" and not dr.is_empty() and Game.kumo_bl != null and Game.kumo_bl._kage_out != Vector3.ZERO:
			p = Game.kumo_bl._kage_out
		c = [p, Game.now() + 1.0]
		_rapor_c[vid] = c
	return c[0]


## Rapor makamda da verilir: kuleye girip Kage'nin karşısına çıkan oyuncu kapıya dönmek zorunda kalmaz
func _makamda(s: Dictionary) -> bool:
	if Lang.src(String(s.get("name", ""))) != "Kage Kulesi" or Interiors.inst == null:
		return false
	var oda := String(Interiors.inst.inside)
	return (oda.begins_with("kage") or oda == "hokage") and Interiors.inst._door_vid() == String(active().get("village", Progress.home()))


static func _hex(c: Color) -> String:
	return c.to_html(false)


# ------------------------------------------------------------------ konum seçimi
## Köyün dışında karada, başka köyün içinde olmayan rastgele bir nokta (harita [x, y])
func _spot(vid: String, dmin: float, dmax: float) -> Array:
	var v = Game.village(vid)
	if v.is_empty():
		v = Game.village("konoha")
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v.get("r", 200))
	var wr: Vector4 = Game.world_rect()
	# en yakın uzaklık: köy sınırının (r * 1.1) ve kayalık surun (Suna, Kiri) dış kenarının ötesi. Suna'da r+10..40 bandının tamamı
	# surun içindeydi: 30 deneme de reddedilip yedek nokta (r + dmin) surun ORTASINA düşüyordu (eskort kaya duvarında başlıyordu)
	var r0: float = r * 1.1 + 6.0
	var cw = Game.CRAG_WALLS.get(String(v.get("id", vid)))
	if cw != null:
		r0 = maxf(r0, r * float(cw[0]) + float(cw[1]) + 15.0)
	if vid == "iwa":   # Iwa'nın dış kaya dağları köy sınırının ötesine taşıyor
		r0 = maxf(r0, r * 1.3)
	for i in 90:
		var a = randf() * TAU
		var q = c + Vector2(cos(a), sin(a)) * maxf(r + randf_range(dmin, dmax), r0 + randf_range(0.0, dmax - dmin))
		if q.x < wr.x + 50 or q.x > wr.x + wr.z - 50 or -q.y < wr.y + 50 or -q.y > wr.y + wr.w - 50:
			continue
		if Game.terrain_height(q.x, -q.y) < 0.8 or Game.in_village_wall(q.x, -q.y):
			continue
		if i < 80 and not _open_ground(q.x, -q.y):
			continue   # dağın / kayanın içi ya da dik yamaç (Iwa'nın dış kaya dağları köy sınırının ötesine taşıyor; görevler dağın içine düşüyordu)
		var bad = false
		for o in Game.world_info["villages"]:
			if q.distance_to(Vector2(o["x"], o["y"])) < float(o["r"]) * 1.1:
				bad = true
		if not bad:
			return [q.x, q.y] if i < 80 else _temiz([q.x, q.y])
	return _temiz([c.x + maxf(r + dmin, r0), c.y])


## Son çare: seçim tutmadıysa verilen yerin çevresinde halka halka ağaçsız / evsiz / kayasız en yakın yer
func _temiz(p: Array) -> Array:
	var PR = load("res://scripts/world/parsel.gd")
	for h in 60:
		for k in 12:
			var q := Vector2(p[0], p[1]) + Vector2.from_angle(k * TAU / 12.0 + h * 0.26) * (h * 6.0)
			if Game.terrain_height(q.x, -q.y) > 0.6 and not Game.in_village_wall(q.x, -q.y) and not Game.islak(q.x, -q.y) and not PR.engel(q.x, -q.y):
				return [q.x, q.y]
			if h == 0:
				break
	return p


## Eskortun başlangıcı: köy dışı bir nokta, ama köyden uzaklaşan yolu açık. Köyü saran kaya dağlarının arasındaki kapalı cepte (Iwa)
## başlayan yolculuk dağın içinden geçiyordu; açık yer bulunamazsa kapının önü (kapıların önünde dağ yok).
func _start_spot(vid: String, dmin: float, dmax: float) -> Array:
	var v = Game.village(vid)
	if v.is_empty():
		return _spot(vid, dmin, dmax)
	var c := Vector2(float(v["x"]), float(v["y"]))
	for i in 6:
		var s := _spot(vid, dmin, dmax)
		var q := Vector2(float(s[0]), float(s[1]))
		if _open_ground(q.x, -q.y) and _way_out(q, (q - c).normalized()):
			return s
	for ga in v.get("gates", []):
		var dir := Vector2(sin(deg_to_rad(float(ga))), cos(deg_to_rad(float(ga))))
		for d in [30.0, 60.0, 100.0]:
			var q: Vector2 = c + dir * (float(v["r"]) * 1.1 + d)
			if Game.terrain_height(q.x, -q.y) > 0.8 and _open_ground(q.x, -q.y) and _way_out(q, dir):
				return [q.x, q.y]
	return _spot(vid, dmin, dmax)


## q'dan dir yönünde 450 m boyunca dağ / sur yok mu
func _way_out(q: Vector2, dir: Vector2) -> bool:
	var p := []
	for i in 16:
		var m := q + dir * 30.0 * i
		p.append(Vector3(m.x, 0, -m.y))
	return not WalkRoute.path_blocked(p)


## Nokta açık zeminde mi: yamaç dik değil (6 m'de 5 m'den az fark) ve üstünde katı yapı / kaya yok (yüklü çarpışmaya yukarıdan ışın)
func _open_ground(x: float, z: float) -> bool:
	var h0: float = Game.terrain_height(x, z)
	var PR = load("res://scripts/world/parsel.gd")
	if h0 < 0.8 or Game.islak(x, z) or _bulutta(x, z) or PR.dolu(x, z) or PR.engel(x, z, 2.0):
		return false
	for k in 8:
		var a := TAU * k / 8.0
		if absf(Game.terrain_height(x + cos(a) * 6.0, z + sin(a) * 6.0) - h0) > 3.2 or Game.islak(x + cos(a) * 6.0, z + sin(a) * 6.0):
			return false
	var pl = Game.player
	if pl == null or not is_instance_valid(pl) or not pl.is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, h0 + 600.0, z), Vector3(x, h0 - 2.0, z), 1)
	var hit: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or float(hit["position"].y) < h0 + 2.5


## Köyün planlı sokaklarının noktaları (köy merkezine göre x, z); planı olmayan köyde boş
var _sokak_c := {}
func _sokaklar(vid: String) -> Array:
	if not _sokak_c.has(vid):
		var l := []
		var yol := "res://data/world/%s_yol.json" % vid
		if FileAccess.file_exists(yol):
			for y in (JSON.parse_string(FileAccess.get_file_as_string(yol)) as Dictionary).get("yol", []):
				for p in y["pts"]:
					l.append(Vector2(float(p[0]), float(p[1])))
		elif vid == "kumo" and Game.kumo_bl != null:   # Kumo iğne tepelerin üstünde: sokak yerine yapıların kapı önleri
			var kb = Game.kumo_bl
			for nm in kb._bld:
				for e in kb._bld[nm]:
					var d: Vector3 = e[0] - (e[1] as Transform3D).origin
					d.y = 0.0
					var q: Vector3 = e[0] + d.normalized() * 2.5 - kb.O
					l.append(Vector2(q.x, q.z))
			if l.is_empty():
				return l   # köy henüz kurulmadı
		_sokak_c[vid] = l
	return _sokak_c[vid]


## Köy içinde (sokakta) bir nokta: önce köyün gerçek sokakları (bina içine / suya düşmez), yoksa açık zemin
func _inside(vid: String, frac_min := 0.25, frac_max := 0.7) -> Array:
	var v = Game.village(vid)
	var c = Vector2(float(v["x"]), float(v["y"]))
	var r = float(v.get("r", 200))
	var uy := []
	for s in _sokaklar(vid):
		var u: float = (s as Vector2).length()
		if u >= r * frac_min and u <= maxf(r * frac_max, 60.0):
			uy.append(s)
	for i in (40 if not uy.is_empty() else 0):
		var s: Vector2 = uy[randi() % uy.size()]
		var q := Vector2(c.x + s.x, c.y - s.y)
		if Game.ground_height(q.x, -q.y) > 0.6 and _open_ground(q.x, -q.y):
			return [q.x, q.y]
	var son := [c.x + r * frac_min, c.y]
	for i in 120:   # dağ köyünde (Kumo) düz yer az: çok denenir
		var a = randf() * TAU
		var d = r * randf_range(frac_min, frac_max)
		var q = [c.x + cos(a) * d, c.y + sin(a) * d]
		if not Game.in_village_wall(q[0], -q[1]):
			son = q
			if _open_ground(q[0], -q[1]):
				return q
	return _temiz(son)


## Dünyada adı belli türden bir yer (hamlet, camp, inn, ruin ...) — yoksa null
const POI_ALIAS := {"hamlet": "hamlet farm paddy town settlement", "dock": "dock harbor port", "checkpoint": "checkpoint border outpost", "inn": "inn"}


## Yer bir köyün içinde ya da kayalık surunda değil (köy dışı görev hedefi köyün kendi içine düşüyordu: Suna eskortu surdan içeri dönüyordu)
func _poi_outside(q: Vector2) -> bool:
	if Game.in_village_wall(q.x, -q.y):
		return false
	for o in Game.world_info["villages"]:
		if q.distance_to(Vector2(o["x"], o["y"])) < float(o["r"]) * 1.05:
			return false
	return true


func _poi(words: Array, near: Array, maxd: float):
	var best = null
	var bd = maxd
	var c = Vector2(near[0], near[1])
	# dünyadaki gerçek yerler (mezra/han/iskele/karakol/harabe...) — eskiden yalnız 14 landmark aranıyordu, çoğu görev rastgele noktaya düşüyordu
	for p in Game.pois:
		var tid = String(POI_ALIAS.get(String(p.get("t", "")), String(p.get("t", ""))))
		if not words.any(func(w): return tid.contains(w)):
			continue
		var d = c.distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < bd and d > 60.0 and _poi_outside(Vector2(float(p["x"]), float(p["y"]))):
			bd = d
			best = [float(p["x"]), float(p["y"])]
	if best != null:   # yerin önündeki açık zemin: yapının içi, su ya da dik yamaç değil
		for i in 60:
			var a := randf() * TAU
			var q := Vector2(best[0] + cos(a) * (16.0 + i * 0.8), best[1] + sin(a) * (16.0 + i * 0.8))
			if _open_ground(q.x, -q.y):
				return [q.x, q.y]
		return best
	for l in Game.world_info.get("landmarks", []):
		var id = String(l.get("id", "")) + " " + String(l.get("type", ""))
		var ok = false
		for w in words:
			if id.contains(w):
				ok = true
		if not ok:
			continue
		var d = c.distance_to(Vector2(l["x"], l["y"]))
		if d < bd:
			bd = d
			best = [float(l["x"]) + randf_range(-10, 10), float(l["y"]) + randf_range(-10, 10)]
	return best


## Görev metnindeki yer: çiftlik görevi çiftlikte (tarlalı mezra), han görevi handa, tapınak/iskele/kaplıca/harabe/karakol
## gerçek POI'de; nehir işi su kenarında, ormandaki iş ağaçlık yerde, dağ/maden işi kayalık yükseklikte.
const PLACE_WORDS := [
	[["çiftçi", "çiftlik", "tarla", "pirinç", "hasat", "kümes", "tavuk", "ambar", "arıcı", "kovan", "mezra", "değirmen"], "hamlet"],
	[["hana ", "handa", "han ", "han sahibi", "yolcu", "kervan durağı"], "inn"],
	[["tapınak", "rahip", "kutsal", "emanet", "sunak"], "shrine"],
	[["liman", "rıhtım", "balıkçı", "gemi", "iskele", "balık ağı"], "dock"],
	[["kaplıca", "onsen"], "onsen"],
	[["harabe", "eski kale", "yıkık", "kalıntı", "savaş alanı"], "ruin"],
	[["sınır kapısı", "karakol", "kontrol noktası", "gümrük"], "checkpoint"],
	[["gözetleme kulesi", "kule"], "tower"],
	[["anıt"], "monument"],
]


func _place_kind(txt: String) -> String:
	txt = Lang.src(txt).to_lower()
	for pw in PLACE_WORDS:
		for w in pw[0]:
			if w in txt:
				return pw[1]
	for w in ["nehir", "dere", "su kenarı", "kıyı", "göl"]:
		if w in txt:
			return "water"
	for w in ["dağ", "maden", "yamaç", "kaya", "uçurum"]:
		if w in txt:
			return "mountain"
	for w in ["orman", "şifalı ot", "mantar", "odun", "bambu", "ağaç"]:
		if w in txt:
			return "forest"
	return ""


## Türüne uygun en yakın gerçek yer (harita [x, y]). Yakında yoksa görev noktasına o yer kurulur
## (_gen_site: çiftlik tarlası, iskele, küçük tapınak, yol hanı, kaplıca, harabe, gözetleme kulesi).
var _gen_site := {}


func _place(kind: String, here: String, maxd := -1.0):
	var v = Game.village(here)
	var c = Vector2(float(v["x"]), float(v["y"]))
	if maxd < 0.0:
		maxd = float(v["r"]) + 1000.0
	match kind:
		"", null:
			return null
		"water", "mountain", "forest":
			var best = null
			var bs = -1e9
			for i in 60:
				var a = randf() * TAU
				var q = c + Vector2(cos(a), sin(a)) * (float(v["r"]) + randf_range(120.0, 700.0))
				if Game.terrain_height(q.x, -q.y) < 0.8 or Game.in_village_wall(q.x, -q.y):
					continue
				var w = Game.from_map(q)
				var sc = 0.0
				match kind:
					"water":
						var wt = Game.wet_at(w.x, w.z)
						sc = -absf(wt - 0.35) * 10.0 if wt > 0.15 and wt < 0.7 else -99.0
					"mountain":
						sc = Game.terrain_height(q.x, -q.y)
					"forest":
						sc = 0.0 if not glade(w.x, w.z) else -5.0
						if Game.road_dist(w.x, w.z) < 40.0:
							sc -= 1.0
				if sc > bs:
					bs = sc
					best = [q.x, q.y]
			return best if bs > -50.0 else null
	var best2 = null
	var bd = maxd
	for p in Game.pois:
		if String(p.get("t", "")) != kind:
			continue
		var d = c.distance_to(Vector2(float(p["x"]), float(p["y"])))
		if d < bd and d > float(v["r"]):
			bd = d
			best2 = [float(p["x"]) + randf_range(-12, 12), float(p["y"]) + randf_range(-12, 12)]
	if best2 == null:
		# yakında yok: köyün dışında uygun bir yere kurulur (iskele su kenarına, çiftlik açıklığa)
		var at = _place("water", here) if kind == "dock" else null
		if at == null:
			for i in 30:
				var q = _spot(here, 150, 500)
				var w = Game.from_map(Vector2(q[0], q[1]))
				if Game.road_dist(w.x, w.z) > 25.0 and (kind != "hamlet" or glade(w.x, w.z)):
					at = q
					break
			if at == null:
				at = _spot(here, 150, 500)
		best2 = at
		_gen_site = {"kind": kind, "at": at}
	return best2


## outside: köy dışında olmalı (eskort hedefi: Suna'nın yanında başlayan eskort köyün içine dönüyordu)
func _near_spot(p: Array, dmin: float, dmax: float, outside := false) -> Array:
	for i in 60:
		var a = randf() * TAU
		var d = randf_range(dmin, dmax)
		var q = [p[0] + cos(a) * d, p[1] + sin(a) * d]
		if Game.terrain_height(q[0], -q[1]) > 0.5 and not Game.in_village_wall(q[0], -q[1]) and (not outside or _poi_outside(Vector2(q[0], q[1]))) and (i > 48 or _open_ground(q[0], -q[1])):
			return q if i <= 48 else _temiz(q)
	return _temiz([p[0] + dmin, p[1]])


# ------------------------------------------------------------------ görev şablonları
func _npc(id: String, name: String, kind := "civ", vid := "") -> Dictionary:
	var tops = [Color(0.6, 0.45, 0.3), Color(0.5, 0.6, 0.45), Color(0.45, 0.4, 0.6), Color(0.7, 0.55, 0.4), Color(0.6, 0.35, 0.35)]
	var t: Color = tops.pick_random()
	var lk = {"gender": ["m", "f"].pick_random(), "top": _hex(t), "top2": _hex(t.darkened(0.15)), "pants": _hex(Color(0.32, 0.28, 0.25)),
		"pants_style": "sivil", "hair_style": ["kısa", "uzun", "kase", "atkuyruğu"].pick_random(),
		"hair": _hex([Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.12), Color(0.6, 0.6, 0.62)].pick_random()), "age": "adult"}
	match kind:
		"merchant":
			lk.merge({"top": _hex(Color(0.55, 0.42, 0.25)), "top_style": "uzun", "beard": true, "gender": "m"}, true)
		"elder":
			lk.merge({"hair": _hex(Color(0.85, 0.85, 0.85)), "face_mark": "kırışık"}, true)
		"kid":
			lk["age"] = "child"
		"ninja":
			lk.merge({"top": _hex(Color(0.18, 0.22, 0.3)), "top2": _hex(Color(0.18, 0.22, 0.3)), "pants": _hex(Color(0.18, 0.22, 0.3)),
				"pants_style": "ninja", "vest": _hex(Color(0.38, 0.48, 0.28)), "band": _hex(Color(0.15, 0.22, 0.55))}, true)
		"vip":
			lk.merge({"top": _hex(Color(0.55, 0.12, 0.15)), "top2": _hex(Color(0.85, 0.7, 0.3)), "top_style": "uzun", "pants": _hex(Color(0.2, 0.15, 0.2))}, true)
		"hostage":
			lk.merge({"top": _hex(Color(0.75, 0.72, 0.65))}, true)
	if kind == "ninja" and vid != "":
		return {"id": id, "name": name, "look": _uniform_hex(lk, vid)}
	# kıyafet seti (tüccar, yaşlı, çocuk, ninja, soylu, sivil)
	lk.merge(LazyFx.g("Outfits").roll_hex({"merchant": "merchant", "elder": "elder", "kid": "kid", "ninja": "chunin", "vip": "noble"}.get(kind, "civ"), Progress.home()), true)
	return {"id": id, "name": name, "look": lk}


## Görev yerindeki köyün ninjası: o köyün gerçek üniforma seti (köy ninjalarını giydiren Outfits.village_set); kimliği (cinsiyet,
## saç, yaş) korunur. Uzushio topraklarında (kendi üniforması yok) Uzumaki'nin Uzushio zırhı. Renkler kayda girsin diye html dizesi.
func _uniform_hex(lk: Dictionary, vid: String) -> Dictionary:
	var L := _uniform(lk, vid)
	for k in L:
		if L[k] is Color:
			L[k] = (L[k] as Color).to_html(false)
	return L


## _uniform_hex'in Color'lı hali (sahneye çıkan düşmanın look'u): korucu dövüşünde gelenler korucuyla aynı üniformayı giyer
func _uniform(lk: Dictionary, vid: String) -> Dictionary:
	var O = LazyFx.g("Outfits")
	var L: Dictionary = lk.duplicate()
	L.merge(O.roll("chunin", vid), true)
	var av := String(O.annexed_by(vid))
	if av == "uzushio":
		L = O.wear_set(L, "set_uzushio")
	else:
		O.village_set(L, av)
	return L


func _templates(rank: String, here: String) -> Array:
	var t: Array = []
	var vn: String = Game.village(here)["name"]
	var kage = Progress.kage_title(here)
	match rank:
		"D":
			t.append(_q_cat(here))
			t.append(_q_weeds(here))
			t.append(_q_fence(here))
			t.append(_q_babysit(here))
			t.append(_q_herbs(here, false))
			t.append(_q_guard(here))
			t.append(_q_fish(here))
			t.append(_q_repair(here))
			t.append(_q_teach(here))
			t.append(_q_sefer(here, "talim"))
		"C":
			t.append(_q_escort(here, "C"))
			t.append(_q_investigate(here))
			t.append(_q_herbs(here, true))
			t.append(_q_track(here, "C"))
			t.append(_q_border(here))
			t.append(_q_hunt(here))
			t.append(_q_relay(here))
			t.append(_q_build(here))
			t.append(_q_sefer(here, "harita"))
			t.append(_q_sefer(here, "iz"))
		"B":
			t.append(_q_stealth(here))
			t.append(_q_chase(here))
			t.append(_q_defend(here, "B"))
			t.append(_q_rescue(here))
			t.append(_q_sabotage(here))
			t.append(_q_sefer(here, "derin"))
		"A":
			t.append(_q_track(here, "A"))
			t.append(_q_escort(here, "A"))
			t.append(_q_defend(here, "A"))
		"S":
			# kanondaki "dev yılan çağıran kaçak Sannin" tipi S-rank tehdit (kanon karakter değil: kendi kaçağımız)
			var snake_spot = _spot(["oto", "kusa", "konoha"].filter(func(x): return not Game.village(x).is_empty()).pick_random(), 600, 1500)
			var mom = _npc("anne", "$missions_sayo_weaver$", "civ")
			mom["look"]["gender"] = "f"
			var boy = _npc("rehine", "$missions_daichi_kidnapped_child$", "kid")
			var mom_at = _inside(here, 0.15, 0.5)
			t.append({"title": "$missions_master_snake_lair$", "giver": kage, "rank": "S", "brief": "$missions_rogue_would_be_sannin_experimenting$",
				"steps": [
					{"kind": "talk", "at": mom_at, "npc": mom, "busy": "fret", "site": "notice", "text": "$missions_talk_sayo_whose_son_was$", "say": "$missions_my_son_daichi_vanished_from$"},
					{"kind": "collect", "at": _near_spot(snake_spot, 70, 110), "item": "ipucu", "n": 3, "spread": 18, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["sandal", "skin", "prints"],
						"finds": [MissionWork.clue_find("sandal"), MissionWork.clue_find("skin"), "$missions_footprints_three_adults_one_stepping$"], "text": "$missions_examine_tracks_leading_lair_3$"},
					{"kind": "kill", "at": snake_spot, "enemy": "rogue", "n": 3, "camp": true, "night": true, "hostage": boy,
						"boss": {"name": "$missions_jakotsu_rogue_sannin_candidate$", "hp": 5200.0, "level": 58, "power": 3.2, "style": "kuchiyose", "contract": "yılan", "contract_tier": 2},
						"text": "$missions_raid_snake_lair_defeat_its$"},
					{"kind": "talk", "npc_id": "rehine", "text": "$missions_untie_daichis_ropes$", "say": "$missions_snake_snake_gone_i_want$", "then": "follow"},
					{"kind": "talk", "npc_id": "anne", "followers": true, "reunion": "rehine", "reunion_say": ["$missions_mom$", "$missions_daichi_my_baby_youre_alive$"], "pay": "pouch",
						"text": "$missions_take_daichi_his_mother_hes$", "say": "$missions_brought_him_back_me_this$"}]})
			var pup_spot = _spot("suna", 250, 600)
			var surv = _npc("tanik", "$missions_bahir_caravaner$", "merchant")
			t.append({"title": "$misc_mukuro_puppeteer$", "giver": kage, "brief": "$missions_legendary_puppeteer_raiding_caravans_land$",
				"steps": [
					{"kind": "talk", "at": _near_spot(pup_spot, 150, 220), "npc": surv, "busy": "fret", "text": "$missions_find_caravaner_who_survived_raid$", "say": "$missions_they_werent_human_creaking_things$"},
					{"kind": "collect", "at": _near_spot(pup_spot, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["puppet", "needle", "prints"],
						"finds": [MissionWork.clue_find("puppet"), MissionWork.clue_find("needle"), "$missions_one_persons_tracks_but_dozens$"], "text": "$missions_examine_tracks_at_raid_site$"},
					{"kind": "boss", "boss": "puppeteer", "at": pup_spot, "text": "$missions_defeat_mukuro_puppeteer$"},
					{"kind": "talk", "npc_id": "tanik", "pay": "pouch", "text": "$missions_report_bahir_caravaner$", "say": "$missions_over_really_over_desert_roads$"}]})
	var out = []
	for x in t:
		if x.is_empty():
			continue
		x["rank"] = rank
		x["village"] = here
		x["type"] = "quest"
		if not x.has("giver"):
			x["giver"] = Lang.f("missions_mission_desk", {"village": vn})
		out.append(x)
	return out


func _q_cat(here: String) -> Dictionary:
	var lady = _npc("leydi", "$missions_lady_sumire$", "vip")
	lady["look"]["gender"] = "f"
	var at = _inside(here, 0.1, 0.35)
	return {"title": "$missions_mikan_lost_cat$", "brief": "$missions_mikan_daimyos_wifes_cat_has$",
		"steps": [
			{"kind": "talk", "at": at, "npc": lady, "text": "$missions_talk_lady_sumire$", "say": "$missions_my_little_mikan_red_ribbon$"},
			{"kind": "cat", "village": here, "text": "$missions_find_catch_mikan_cat_f$"},
			{"kind": "talk", "npc_id": "leydi", "give": "cat", "text": "$missions_take_mikan_lady_sumire$", "say": "$missions_mikan_come_mommy_oh_face$"}]}


func _q_weeds(here: String) -> Dictionary:
	_gen_site = {}
	var farm = _place("hamlet", here)
	var site = _gen_site
	_gen_site = {}
	var n = _npc("ciftci", "$missions_tagosaku_farmer$", "elder")
	var q = {"title": "$missions_field_clearing$", "brief": "$missions_weeds_have_overrun_old_farmers$",
		"steps": [
			{"kind": "talk", "at": farm, "npc": n, "busy": "hoe", "text": "$missions_talk_tagosaku_farmer$", "say": "$missions_ahh_my_back_these_weeds$"},
			{"kind": "collect", "at": farm, "item": "yabani ot", "n": 8, "spread": 14, "work": "weed", "pile": "weeds", "label": "$missions_f_pull_weed_out_by$", "text": "$missions_pull_weeds_field_8$"},
			{"kind": "talk", "npc_id": "ciftci", "pay": "dango", "text": "$missions_return_farmer$", "say": "$missions_wow_now_thats_real_ninja$"}]}
	if not site.is_empty():
		q["site"] = site
	return q


func _q_fence(here: String) -> Dictionary:
	var at = _inside(here, 0.3, 0.75)
	var n = _npc("teyze", "$missions_auntie_hana$", "elder")
	n["look"]["gender"] = "f"
	return {"title": "$missions_fence_painting$", "brief": "$missions_auntie_hanas_garden_fence_needs$",
		"steps": [
			{"kind": "talk", "at": at, "npc": n, "busy": "sweep", "text": "$missions_talk_auntie_hana$", "say": "$missions_they_sent_youre_very_small$"},
			{"kind": "points", "at": at, "n": 6, "spread": 9, "label": "$missions_f_paint_fence_panel$", "work": "paint", "text": "$missions_paint_fence_panels_6$"},
			{"kind": "talk", "npc_id": "teyze", "text": "$missions_show_auntie_hana$", "say": "$missions_hmm_that_bits_little_crooked$"}]}


func _q_babysit(here: String) -> Dictionary:
	var at = _inside(here, 0.2, 0.6)
	var mom = _npc("anne", "$missions_sayo_worried_mother$", "civ")
	mom["look"]["gender"] = "f"
	var kid = _npc("cocuk", "$missions_little_tetsu$", "kid")
	kid["look"].merge({"gender": "m", "hair_style": "diken", "hair": _hex([Color(0.1, 0.08, 0.06), Color(0.35, 0.22, 0.12), Color(0.55, 0.3, 0.14)].pick_random())}, true)
	return {"title": "$missions_babysitting$", "brief": "$missions_keep_eye_naughty_son_mother$",
		"steps": [
			{"kind": "talk", "at": at, "npc": mom, "then": "leave", "text": "$missions_talk_sayo$", "say": "$missions_thank_so_much_tetsu_very$"},
			{"kind": "babysit", "at": at, "npc": kid, "time": 60.0, "text": "$missions_play_with_little_tetsu_dont$"},
			{"kind": "talk", "npc_id": "anne", "text": "$missions_hand_child_back_sayo$", "say": "$missions_tetsu_did_wear_out_ninja$"}]}


func _q_herbs(here: String, dangerous: bool) -> Dictionary:
	var area = _spot(here, 200 if dangerous else 80, 650 if dangerous else 300)
	var hosp = _inside(here, 0.05, 0.3)
	var nurse = _npc("hemsire", "$missions_nurse_kiyo$", "civ")
	nurse["look"].merge({"gender": "f", "top": _hex(Color(0.96, 0.96, 0.97)), "top2": _hex(Color(0.96, 0.96, 0.97)), "pants": _hex(Color(0.9, 0.9, 0.92)), "top_style": "uzun"}, true)
	var s = [{"kind": "goto", "at": area, "r": 25.0, "name": "$missions_medicinal_herb_valley$" if dangerous else "$missions_forest_edge$", "text": "$missions_go_where_medicinal_herbs_grow$"},
		{"kind": "collect", "at": area, "item": "herb", "n": 6, "spread": 26, "work": "herb", "label": "$missions_f_cut_medicinal_herb$", "text": "$missions_gather_medicinal_herbs_6$", "guard": {"enemy": "bandit", "n": 3} if dangerous else {}},
		{"kind": "talk", "at": hosp, "npc": nurse, "give": "herb_basket", "text": "$missions_deliver_herbs_nurse_at_hospital$", "say": "$missions_just_time_we_ran_out$"}]
	return {"title": "$missions_herbs_dangerous_valley$" if dangerous else "$missions_herb_gathering$",
		"brief": ("$missions_we_need_herbs_for_poison$" if dangerous else "$missions_gather_medicinal_herbs_from_forest$"), "steps": s}


func _q_escort(here: String, rank: String) -> Dictionary:
	var vip = rank == "A"
	var start = _start_spot(here, 10, 40)
	var dest = _poi(["hamlet", "inn", "town", "settlement"], start, 900.0)
	if dest == null or Vector2(dest[0], dest[1]).distance_to(Vector2(start[0], start[1])) < 250:
		dest = _near_spot(start, 400 if not vip else 550, 650 if not vip else 850, true)
	var n = _npc("eskort", "$missions_kanemori_daimyos_envoy$" if vip else "$missions_gonzo_merchant$", "vip" if vip else "merchant")
	var amb = [[0.35, "bandit", 3], [0.75, "bandit", 3]]
	if vip:
		amb = [[0.25, "rogue", 3], [0.55, ["kiri", "iwa", "kumo"].pick_random(), 2], [0.85, "samurai", 2]]
	return {"title": "$missions_escort_envoy$" if vip else "$missions_merchant_caravan_escort$",
		"brief": ("$missions_deliver_daimyos_envoy_safely_other$" if vip else "$missions_gonzo_merchant_setting_out_with$"),
		"steps": [
			{"kind": "talk", "at": start, "npc": n, "cart": not vip, "text": Lang.f("missions_meet", {"who": Lang.who(n)}), "say": ("$missions_these_documents_vital_ill_walk$" if vip else "$missions_ah_ninjas_here_roads_arent$")},
			{"kind": "escort", "npc_id": "eskort", "from": start, "to": dest, "ambush": amb, "text": Lang.f("missions_protect_all_way_destination", {"who": Lang.who(n)})},
			{"kind": "talk", "npc_id": "eskort", "pay": "pouch", "text": "$missions_complete_delivery$", "say": "$missions_we_made_safe_sound_i$"}]}


func _q_investigate(here: String) -> Dictionary:
	var victim = _npc("magdur", "$missions_jubei_shopkeeper$", "merchant")
	var w1 = _npc("tanik1", "$missions_oharu_baker$", "civ")
	w1["look"]["gender"] = "f"
	var w2 = _npc("tanik2", "$missions_daisuke_watchman$", "civ")
	var camp = _spot(here, 120, 500)
	var culprits = [["$missions_bandits_from_beyond_border$", true], ["$missions_baker_who_works_at_night$", false], ["$missions_village_watchman$", false]]
	culprits.shuffle()
	var choices = []
	for c in culprits:
		choices.append({"label": c[0], "ok": c[1], "reply": "$missions_muddy_sandal_prints_smell_campfire$" if c[1] else "$missions_hmm_clues_dont_fit_that$"})
	return {"title": "$missions_market_thefts$", "brief": "$missions_recent_weeks_market_shops_have$",
		"steps": [
			{"kind": "talk", "at": _inside(here, 0.15, 0.5), "npc": victim, "busy": "fret", "site": "stall_wrecked", "text": "$missions_talk_jubei_shopkeeper$", "say": "$missions_third_time_look_at_this$"},
			{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w1, "busy": "knead", "site": "bakery", "text": "$missions_witness_oharu_baker$", "say": "$missions_while_kneading_dough_at_night$"},
			{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w2, "busy": "fold", "text": "$missions_witness_daisuke_watchman$", "say": "$missions_that_night_there_were_muddy$"},
			{"kind": "collect", "at": _near_spot(camp, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "$missions_f_examine_trail$", "text": "$missions_examine_tracks_outside_village_3$",
				"finds": ["$missions_muddy_sandal_prints_three_people$", "$missions_dead_fire_ash_still_warm_2$", "$missions_torn_red_bandana_thats_mark$"]},
			{"kind": "talk", "npc_id": "magdur", "text": "$missions_tell_jubei_what_found$", "say": "$missions_muddy_sandal_prints_burnt_wood$", "choices": choices},
			{"kind": "kill", "at": camp, "enemy": "bandit", "n": 4, "camp": true, "text": "$missions_raid_bandit_camp_4$"},
			{"kind": "collect", "at": camp, "item": "ganimet", "n": 1, "spread": 4, "work": "sack", "label": "$missions_f_shoulder_stolen_goods$", "text": "$missions_take_sack_stolen_goods_from$"},
			{"kind": "talk", "npc_id": "magdur", "give": "sack", "pay": "pouch", "text": "$missions_return_stolen_goods_jubei$", "say": "$missions_my_money_my_goods_youre$"}]}


func _q_track(here: String, rank: String) -> Dictionary:
	var hunt = rank == "A"
	var start = _spot(here, 20, 80)
	var hide = _near_spot(start, 380 if not hunt else 700, 600 if not hunt else 1100, true)   # kaçak kampı köy içine düşmesin (2026-12-16 Discord: Otogakure'nin ortasındaydı)
	var n = _npc("izci", "$missions_kobu_tracker_ninja$", "ninja")
	var boss = {}
	var name = ""
	if hunt:
		name = ["Kurogiri", "Hisame", "Garyu", "Akagane"].pick_random()
		boss = {"name": Lang.f("missions_rogue_jonin", {"text": name}), "hp": 900.0, "level": 30, "power": 2.6, "flee": true}
	return {"title": Lang.f("missions_rogue_jonin_hunt", {"text": name}) if hunt else "$missions_tracking_with_ninken$",
		"brief": ("$missions_jonin_who_sold_villages_secrets$" if hunt else "$missions_rogue_ninja_raided_farm_follow$"),
		"steps": [
			{"kind": "talk", "at": start, "npc": n, "text": "$missions_meet_kobu_tracker$", "say": "$missions_my_dogs_have_scent_my$"},
			{"kind": "track", "from": start, "to": hide, "text": "$missions_follow_footprints$"},
			{"kind": "kill", "at": hide, "enemy": "rogue", "n": 3 if hunt else 2, "camp": true, "boss": boss, "text": (Lang.f("missions_defeat", {"who": Lang.who(boss)})) if hunt else "$missions_defeat_rogue_ninja$"},
			{"kind": "goto", "at": _inside(here, 0.0, 0.2), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_report$"}]}


func _q_border(here: String) -> Dictionary:
	var others = ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki"].filter(func(x): return x != here and not Game.village(x).is_empty())
	var to: String = others.pick_random()
	var a = Vector2(Game.village(here)["x"], Game.village(here)["y"])
	var b = Vector2(Game.village(to)["x"], Game.village(to)["y"])
	var mid = a.lerp(b, 0.45)
	var cp = _near_spot([mid.x, mid.y], 0, 40)
	var g = _npc("nobetci", "$kage_border_guard$", "ninja")
	var clerk = _npc("katip", "$missions_tomoe_clerk$", "civ")
	var pw = [["$missions_red_moon_does_not_burn$", true], ["$missions_wind_carries_sands$", false], ["$missions_water_pierces_stone$", false]]
	pw.shuffle()
	var choices = []
	for p in pw:
		choices.append({"label": "\"%s\"" % p[0], "ok": p[1], "reply": "$missions_correct_password_may_pass_safe$" if p[1] else "$missions_wrong_spy_seize_them$", "wrong": "ambush"})
	return {"title": Lang.f("missions_secret_letter", {"village": Game.village(to)["name"]}), "brief": Lang.f("missions_deliver_sealed_letter_youll_be", {"village": Game.village(to)["name"]}),
		"steps": [
			{"kind": "talk", "at": cp, "npc": g, "busy": "fold", "site": "checkpoint", "on_ok": "barrier", "text": "$missions_go_border_post_give_password$", "say": "$missions_halt_no_one_passes_beyond$", "choices": choices},
			{"kind": "talk", "at": _inside(to, 0.05, 0.3), "npc": clerk, "give": "letter", "text": Lang.f("missions_hand_deliver_letter_clerk", {"village": Game.village(to)["name"]}), "say": Lang.f("missions_seal_intact_no_one_has", {"here": Game.village(here)["name"]})}]}


## Av: avcının kampı, ormanda gerçek hayvanlar (vurulur, omuzlanır, askıya asılır)
func _q_hunt(here: String) -> Dictionary:
	var camp = _spot(here, 220, 460)
	var h = _npc("avci", ["$missions_gonta_hunter$", "$missions_matagi_hunter$", "$missions_tetsuo_hunter$", "$missions_ushio_hunter$"].pick_random(), "elder")
	return {"title": "$missions_hunting_season$", "brief": "$missions_old_hunter_who_brings_meat$",
		"steps": [
			{"kind": "talk", "at": camp, "npc": h, "busy": "fold", "site": "hunt_camp", "text": "$missions_talk_hunter_at_his_camp$", "say": "$missions_my_knees_gave_out_me$"},
			{"kind": "points", "at": _near_spot(camp, 45, 70), "n": 2, "work": "hunt", "label": "$missions_f_hang_game_rack$", "text": "$missions_shoot_game_shoulder_hang_camp$"},
			{"kind": "talk", "npc_id": "avci", "pay": "pouch", "text": "$missions_return_hunter$", "say": "$missions_clean_work_didnt_even_tear$"}]}


## Keşif seferleri (oyuncu isteği 2026-12-25): köye dönmeden 1-2 gece yabanda. Kampın bütün işi Kamp sisteminde gerçekten yapılır
## (dal, ateş, çadır, av / balık, yemek, gece); arada keşif, iz sürme ya da baskın. "sefer": köye dönersen görev yanar (Kamp denetler).
const SEFER_YER := {"suna": ["$missions_beyond_dunes$", "$missions_desert$"], "iwa": ["$missions_past_rocky_ridges$", "$missions_rocks$"], "kumo": ["$missions_slope_below_clouds$", "$missions_high_mountains$"], "kiri": ["$missions_inland_misty_coast$", "ada"],
	"shimo": ["$missions_snow_covered_pines$", "kar"], "yuki": ["$missions_frozen_plain$", "kar"], "ame": ["$missions_rain_flats$", "$missions_marsh$"], "kusa": ["$missions_head_high_grassland$", "otlak"], "taki": ["$missions_behind_waterfall_valley$", "vadi"], "tani": ["$missions_windy_valley$", "vadi"]}


func _kamp_adim(at: Array, is_: Array, n: int, metin: String) -> Dictionary:
	return {"kind": "points", "at": at, "n": n, "work": "kamp", "is": is_, "label": "", "text": metin}


func _q_sefer(here: String, tur: String) -> Dictionary:
	var yer: Array = SEFER_YER.get(here, ["$missions_deep_old_forest$", "orman"])
	var derin := tur == "derin"
	var at := _spot(here, 900.0 if derin else (420.0 if tur != "talim" else 260.0), 1700.0 if derin else (850.0 if tur != "talim" else 520.0))
	var ofis := _inside(here, 0.08, 0.35)
	var h := _npc("haritaci", ["$missions_mapmaker_mokuen$", "$missions_mapmaker_sazanami$", "$missions_mapmaker_tobei$", "$missions_mapmaker_rindo$"].pick_random(), "elder")
	var kur := [_kamp_adim(at, ["dal"], 3, "$missions_gather_dry_branches_around_camp_3$"), _kamp_adim(at, ["ates"], 1, "$missions_light_fire$"), _kamp_adim(at, ["cadir"], 1, "$missions_pitch_tent$")]
	var ye := [_kamp_adim(at, ["av", "balik"], 1, "$missions_find_something_eat_follow_tracks_hunt$"), _kamp_adim(at, ["pisir"], 1, "$missions_cook_catch_over_fire$")]
	var gece := _kamp_adim(at, ["gece"], 1, "$missions_wait_morning_tent$")
	var kes := func(i: int) -> Dictionary: return {"kind": "goto", "at": _near_spot(at, 130.0, 260.0, true), "r": 14.0, "name": Lang.f("missions_scouting_point", {"n": i}), "text": Lang.f("missions_scout_around_camp_point", {"n": i})}
	var don := {"kind": "talk", "npc_id": "haritaci", "pay": "pouch", "text": "$missions_return_village_report_mapmaker$"}
	var bas := {"kind": "talk", "at": ofis, "npc": h, "busy": "fold", "text": "$missions_talk_mapmaker$"}
	var git := {"kind": "goto", "at": at, "r": 16.0, "name": "$missions_camp_site$", "text": Lang.f("missions_go_camp_site", {"yer": yer[0]})}
	match tur:
		"talim":
			bas["say"] = "$missions_reading_about_not_enough_stay_out$"
			don["say"] = "$missions_smell_smoke_good_marked_name_map$"
			return {"title": "$missions_one_night_wild$", "sefer": 1, "brief": Lang.f("missions_one_night_without_returning_fire_shelter", {"yer": yer[0]}), "steps": [bas, git] + kur + ye + [gece, don]}
		"harita":
			bas["say"] = "$missions_corner_map_twenty_years_old_stay$"
			don["say"] = "$missions_so_riverbed_has_moved_finished_month$"
			return {"title": "$missions_empty_corner_map$", "sefer": 1, "brief": "$missions_mapmakers_map_old_camp_area_spend$",
				"steps": [bas, git] + kur + [ye[0], gece, kes.call(1), kes.call(2), kes.call(3), don]}
		"iz":
			var in_ := _near_spot(at, 150.0, 260.0, true)
			bas["say"] = Lang.f("missions_patrol_lost_bandit_trail_somewhere_terrain", {"yer": yer[1]})
			don["say"] = "$missions_how_many_they_where_they_got$"
			return {"title": "$missions_trail_goes_cold$", "sefer": 1, "brief": "$missions_find_bandit_trail_lost_wild_camp$",
				"steps": [bas, git] + kur + [gece, {"kind": "collect", "at": _near_spot(at, 60.0, 100.0, true), "item": "ipucu", "n": 3, "spread": 18, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["prints", "ash", "bandana"],
					"finds": [MissionWork.clue_find("prints"), MissionWork.clue_find("ash"), "$missions_tracks_get_deeper_they_carrying_load$"], "text": "$missions_follow_trail_morning_light_3$"},
					{"kind": "kill", "at": in_, "enemy": "bandit", "n": 4, "camp": true, "text": "$missions_break_up_bandit_den_4$"}, don]}
	bas["say"] = "$missions_two_nights_no_coming_back_between$"
	don["say"] = "$missions_said_two_nights_two_nights_opened$"
	return {"title": "$missions_beyond_map$", "sefer": 2, "brief": "$missions_two_nights_without_returning_camp_hunt$",
		"steps": [bas, git] + kur + ye + [gece, kes.call(1), kes.call(2), _kamp_adim(at, ["av", "balik"], 2, "$missions_find_food_second_day_2$"), _kamp_adim(at, ["gece"], 1, "$missions_spend_second_night$"),
			{"kind": "kill", "at": _near_spot(at, 180.0, 300.0, true), "enemy": "rogue", "n": 3, "camp": true, "text": "$missions_clear_rogue_ninja_who_settled_area$"}, don]}


## Kapı nöbeti: fenerleri yak, gelen yolcuların yükünü denetle; biri kaçakçı
func _q_guard(here: String) -> Dictionary:
	var v = Game.village(here)
	var gl: Array = v.get("gates", [])
	var ang = deg_to_rad(float(gl[0]) if not gl.is_empty() else 180.0)
	var out = Vector2(sin(ang), cos(ang))
	var gm = Vector2(v["x"], v["y"]) + out * (float(v["r"]) + 24.0)
	if here == "kumo" and Game.kumo_bl != null:   # Kumo'nun kapı yolu: köy planındaki gerçek kapı
		var kg: Array = Game.kumo_bl.P["gate"]["from"]
		gm = Vector2(float(v["x"]) + float(kg[0]), float(v["y"]) - float(kg[1]))
		out = (gm - Vector2(v["x"], v["y"])).normalized()
	var side = Vector2(out.y, -out.x)
	var post = gm + side * 7.0
	var g = _npc("nobetci", ["$missions_hayate_guard$", "$missions_kotetsu_guard$", "$missions_daisuke_guard$", "$missions_mozuku_guard$"].pick_random(), "ninja")
	var others = ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki"].filter(func(x): return x != here and not Game.village(x).is_empty())
	others.shuffle()
	var from_v: String = Game.village(others[0])["name"]
	var folk = [
		{"name": "$missions_heita_rice_merchant$", "kind": "merchant", "goods": "rice", "say": Lang.f("missions_good_evening_ninja_im_coming", {"from_v": from_v}), "open": "$missions_go_ahead_look_what_else$", "pass": "$missions_thanks_kid_well_done$"},
		{"name": "$missions_orie_cloth_seller$", "kind": "civ", "goods": "cloth", "f": true, "say": "$missions_oh_i_made_before_gate$", "open": "$missions_careful_thats_silk_dont_touch$", "pass": "$missions_youre_very_kind$"},
		{"name": "$missions_sazae_fishmonger$", "kind": "elder", "goods": "fish", "say": "$missions_hah_i_see_guards_changed$", "open": "$missions_cant_tell_from_smell_open$", "pass": "$missions_well_good_luck_with_watch$"}]
	folk.shuffle()
	folk = folk.slice(0, 2)
	folk.insert(randi_range(0, 2), {"name": "$missions_jirobei_traveller$", "kind": "civ", "goods": "tags", "bad": true, "say": "$missions_whats_with_checkpoint_this_late$", "open": "$missions_wait_dont_touch_that_fine$", "pass": "$missions_heh_heh_thanks_ninja_thanks$"})
	var steps = [
		{"kind": "talk", "at": [post.x, post.y], "npc": g, "busy": "fold", "site": "guard_post", "text": "$missions_take_over_watch_from_guard$", "say": "$missions_youre_finally_here_my_child$"},
		{"kind": "points", "at": [gm.x + out.x * 8.0, gm.y + out.y * 8.0], "n": 3, "work": "lamp", "night": true, "label": "$missions_f_light_lantern$", "text": "$missions_light_lanterns_gate_road_3$"}]
	for i in folk.size():
		var f: Dictionary = folk[i]
		var n = _npc("yolcu%d" % i, f["name"], f["kind"])
		if f.get("f", false):
			n["look"]["gender"] = "f"
		var stop = gm + out * 10.0 + side * (1.5 - i)
		var bad: bool = f.get("bad", false)
		var st0 = {"kind": "talk", "at": [stop.x, stop.y], "from": [gm.x + out.x * 42.0, gm.y + out.y * 42.0], "npc": n, "then": "leave", "text": "$missions_someones_coming_down_road_stop$", "say": f["say"],
			"choices": [
				{"label": "$missions_open_load_im_going_check$", "search": f["goods"], "reply": f["open"], "flag": "caught" if bad else "checked%d" % i},
				{"label": "$missions_may_pass$", "reply": f["pass"], "ok": not bad, "flag": "passed" if bad else "waved%d" % i}]}
		if bad:
			st0["leave_if"] = "passed"
		steps.append(st0)
		if bad:
			steps.append({"kind": "kill", "at": [stop.x, stop.y], "at_npc": "yolcu%d" % i, "enemy": "bandit", "n": 1, "boss": {"name": "$missions_jirobei_smuggler$", "hp": 700.0, "level": 7, "power": 1.0}, "skip_if": "passed", "text": "$missions_neutralize_smuggler$"})
	steps.append({"kind": "talk", "npc_id": "nobetci", "pay": "pouch", "text": "$missions_hand_over_watch$", "say": "$missions_caught_seals_at_gate_village$",
		"say_if": ["passed", "$missions_they_say_someone_got_through$"]})
	return {"title": "$missions_gate_watch$", "brief": "$missions_gate_guards_child_sick_youll$", "steps": steps}


## Haber zinciri: köyün çevresindeki işaret ateşi kulelerine haberi ulaştır; her kule ateşini yakar
func _q_relay(here: String) -> Dictionary:
	var vn: String = Game.village(here)["name"]
	var nw: Array = LazyFx.g("WorldNews").recent()
	var news = String(nw[nw.size() - 1]) if not nw.is_empty() else "$missions_tracks_foreign_ninja_have_been$"
	var names = ["Gaku", "Tobio", "Renji", "Isamu", "Hokuto", "Shinpei"]
	names.shuffle()
	var steps = []
	var a0 = randf() * TAU
	var v = Game.village(here)
	for i in 3:
		var rr = float(v["r"]) + randf_range(170.0, 300.0)
		var a = a0 + i * 280.0 / rr   # sınır boyunca dizili: kuleler birbirinin dumanını görür
		var at = _near_spot([float(v["x"]) + cos(a) * rr, float(v["y"]) + sin(a) * rr], 0, 60)
		var n = _npc("isaret%d" % i, Lang.f("missions_signal_sentry", {"names": names[i]}), "ninja")
		var st0 = {"kind": "talk", "at": at, "npc": n, "busy": "fold", "site": "beacon%d" % i, "on_ok": "beacon", "early": true,
			"text": Lang.f("missions_deliver_message_signal_tower", {"n": (i + 1)}),
			"say": [Lang.f("missions_messenger_from_read_then_understood", {"village": vn, "news": news}),
				Lang.f("missions_i_saw_smoke_knew_something", {"news": news}),
				"$missions_this_last_tower_ill_take$"][i]}
		if i == 2:
			st0["give"] = "scroll"
			st0["pay"] = "pouch"
		steps.append(st0)
	return {"title": "$missions_chain_fire$", "brief": Lang.f("missions_messenger_hawk_injured_youll_carry", {"news": news}), "steps": steps}


## Köyün çevresinde kıyı: suyun kenarındaki kara noktası (harita koordinatı). Su yoksa boş: o köyde balık görevi çıkmaz.
var _shores := {}   # köy -> bulunan kıyı noktaları (oturum boyunca bir kez aranır)
func _shore(here: String) -> Array:
	if not _shores.has(here):
		var found = []
		var v = Game.village(here)
		var c = _w([v["x"], v["y"]])
		var r0 = float(v["r"])
		var rr = r0 * 1.03
		# nehirler ince: halkaları ~35 m yay adımıyla tara, yakından uzağa
		while rr < r0 * 2.1 and found.size() < 8:
			var n = int(TAU * rr / 35.0)
			var a0 = randf() * TAU
			for k in n:
				var a = a0 + TAU * k / float(n)
				var dv = Vector3(cos(a), 0, sin(a))
				var p = c + dv * rr
				if Game.terrain_height(p.x, p.z) > -0.9:
					continue
				# sudan köye doğru yürü: ilk kuru nokta kıyıdır
				for b in range(1, 24):
					var q = p - dv * b * 1.5
					var h = Game.terrain_height(q.x, q.z)
					if h < 0.3:
						continue
					if h < 1.6 and Game.road_at(q.x, q.z) <= 0.0 and not Game.in_village_wall(q.x, q.z) and Game.terrain_height(q.x + dv.x * 8.0, q.z + dv.z * 8.0) < -0.5:
						var mp = Game.to_map(q)
						if found.all(func(f): return Vector2(f[0], f[1]).distance_to(mp) > 120.0):
							found.append([mp.x, mp.y])
					break
				if found.size() >= 8:
					break
			rr += 70.0
		_shores[here] = found
	var lst: Array = _shores[here]
	return lst.pick_random() if not lst.is_empty() else []


## Köyün yakınında gerçek dere üstünde görev köprüsünün yeri (tests/uret_kopru_yer.gd bir kez ölçüp yazar; arazi değişince yeniden).
## Döner: [harita x, harita y, köprü yönü (radyan), tabliye yüksekliği, köprü boyu] ya da []
var _kopru_yer = null
func kopru_yeri(vid: String) -> Array:
	if _kopru_yer == null:
		_kopru_yer = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/gorev_kopru.json"))
	var l: Array = (_kopru_yer as Dictionary).get(vid, [])
	return (l[0] as Array).duplicate() if not l.is_empty() else []   # en yakını


## İş adımının kendi yeri yoksa (aile / klan hikâyeleri) kurar: köprü onarımı gerçek derede köprü, balık iskelesi, yapı arsası.
## Yersiz adımda [F] noktası hiç çıkmıyor, görev kilitleniyordu; o adımda kalmış eski kayıt da yüklenince düzelir (2026-12-31)
func _is_yeri_tamamla(m: Dictionary) -> void:
	for i in m["steps"].size():
		var s: Dictionary = m["steps"][i]
		var w := String(s.get("work", ""))
		if i < int(m["step"]) or String(s.get("kind", "")) != "points" or not w in ["plank", "fish", "build"]:
			continue
		if m["steps"].any(func(e): return e.has("site") and e.get("at") == s.get("at")):
			continue
		var vid := String(m.get("village", Progress.home()))
		s["n"] = int(s.get("n0", s["n"]))
		s["site"] = {"plank": "repair_house", "fish": "fish_dock", "build": "build_lot"}[w]
		if w == "plank":
			var k := kopru_yeri(vid)
			if not k.is_empty():
				s["site"] = "bridge"
				s["kopru"] = k
				s["at"] = [k[0], k[1]]
		elif w == "fish":
			var sh = _shore(vid)
			if not sh.is_empty():
				s["at"] = sh
		if i + 1 < m["steps"].size() and String(m["steps"][i + 1].get("kind", "")) == "talk":   # konuşulacak kişi işin başında
			var t: Dictionary = m["steps"][i + 1]
			if s.has("kopru"):
				var yn := Vector2.from_angle(float(s["kopru"][2])) * -(float(s["kopru"][4]) * 0.5 + 3.5)
				t["at"] = [float(s["at"][0]) + yn.x, float(s["at"][1]) + yn.y]
			else:
				t["at"] = _near_spot(s["at"], 8, 14)


## Balık: kıyıda iskele, şamandıra batınca çek
func _q_fish(here: String) -> Dictionary:
	var sh = _shore(here)
	if sh.is_empty():
		return {}
	var f = _npc("balikci", ["$missions_urashima_fisher$", "$missions_kajiki_fisher$", "$missions_tomozo_fisher$"].pick_random(), "elder")
	return {"title": "$missions_evening_catch$", "brief": "$missions_old_fishers_hands_tremble_cant$",
		"steps": [
			{"kind": "talk", "at": sh, "npc": f, "busy": "fold", "site": "fish_dock", "text": "$missions_talk_fisher_his_pier$", "say": "$missions_my_hands_cant_hold_rod$"},
			{"kind": "points", "at": sh, "n": 3, "work": "fish", "label": "$missions_f_cast_line$", "text": "$missions_catch_fish_from_pier_3$"},
			{"kind": "talk", "npc_id": "balikci", "pay": "pouch", "text": "$missions_return_fisher$", "say": "$missions_baskets_full_that_big_ones$"}]}


## Onarım: fırtınanın kırdığı duvar tahtalarını yenile
func _q_repair(here: String) -> Dictionary:
	var at = _spot(here, 110, 320)
	var o = _npc("evsahibi", ["$missions_ohana_widow$", "$missions_gonpachi_miller$", "$missions_old_shizu$"].pick_random(), "elder")
	return {"title": "$missions_storm_damage$", "brief": "$missions_last_nights_storm_broke_front$",
		"steps": [
			{"kind": "talk", "at": at, "npc": o, "busy": "fret", "site": "repair_house", "text": "$missions_talk_huts_owner$", "say": "$missions_wind_tore_wall_like_paper$"},
			{"kind": "points", "at": at, "n": 4, "work": "plank", "label": "$missions_f_bring_plank_nail$", "text": "$missions_replace_broken_planks_4$"},
			{"kind": "talk", "npc_id": "evsahibi", "pay": "pouch", "text": "$missions_tell_owner$", "say": "$missions_its_sturdier_than_before_ill$"}]}


## İnşaat: ustayla birlikte ambarı temelden çatıya kur
func _q_build(here: String) -> Dictionary:
	var at = _spot(here, 100, 300)
	var u = _npc("usta", ["$missions_master_carpenter_daiku$", "$missions_master_carpenter_kanna$", "$missions_master_carpenter_genzo$"].pick_random(), "merchant")
	return {"title": "$missions_new_granary$", "brief": "$missions_new_granary_going_up_for$",
		"steps": [
			{"kind": "talk", "at": at, "npc": u, "busy": "fold", "site": "build_lot", "text": "$missions_talk_master_carpenter_at_building$", "say": "$missions_my_apprentice_bedridden_winter_at$"},
			{"kind": "points", "at": at, "n": 4, "work": "build", "label": "$missions_f_bring_log$", "text": "$missions_build_granary_posts_beams_walls$"},
			{"kind": "talk", "npc_id": "usta", "pay": "pouch", "text": "$missions_finish_job_with_master$", "say": "$missions_granary_day_ninja_worth_two$"}]}


## Ders: akademi öğrencilerine kunai atışı öğret
func _q_teach(here: String) -> Dictionary:
	var at = _inside(here, 0.25, 0.6)
	var s = _npc("sensei", ["$missions_academy_teacher_funeno$", "$missions_academy_teacher_daikoku$", "$missions_academy_teacher_suzume$"].pick_random(), "ninja")
	return {"title": "$missions_throwing_lesson$", "brief": "$missions_academy_teacher_has_been_called$",
		"steps": [
			{"kind": "talk", "at": at, "npc": s, "busy": "fold", "site": "class_yard", "text": "$missions_talk_academy_teacher$", "say": "$missions_ive_been_called_report_class$"},
			{"kind": "points", "at": at, "n": 3, "work": "teach", "label": "$missions_f_show_student$", "text": "$missions_teach_students_throw_kunai_3$"},
			{"kind": "talk", "npc_id": "sensei", "pay": "pouch", "text": "$missions_tell_teacher_about_lesson$", "say": "$missions_all_three_hit_target_did$"}]}


func _q_stealth(here: String) -> Dictionary:
	var camp = _spot(here, 250, 700)
	return {"title": "$missions_night_infiltration$", "brief": "$missions_smugglers_hiding_codebook_stolen_from$",
		"steps": [
			{"kind": "goto", "at": _near_spot(camp, 70, 90), "r": 10.0, "name": "$missions_near_camp$", "night": true, "text": "$missions_when_night_falls_go_near$"},
			{"kind": "stealth", "at": camp, "enemy": "rogue", "n": 4, "text": "$missions_take_codebook_without_being_noticed$"},
			{"kind": "talk", "at": _inside(here, 0.0, 0.25), "npc": _npc("sifreci", "$missions_cipher_officer_kosuke$", "ninja"), "give": "book", "text": "$missions_hand_deliver_book_cipher_officer$", "say": "$missions_all_pages_present_seal_intact$"}]}


func _q_chase(here: String) -> Dictionary:
	var market = _inside(here, 0.15, 0.55)
	return {"title": "$missions_stolen_scroll$", "brief": "$missions_thief_market_making_off_with$",
		"steps": [
			{"kind": "goto", "at": market, "r": 10.0, "name": "$missions_market$", "text": "$missions_go_market$"},
			{"kind": "chase", "at": market, "time": 75.0, "drop": "scroll", "text": "$missions_catch_thief_get_close_hit$"},
			{"kind": "talk", "at": _inside(here, 0.0, 0.25), "npc": _npc("rahip", "$missions_priest_jikai$", "elder"), "give": "scroll", "text": "$missions_hand_deliver_scroll_priest_jikai$", "say": "$missions_seal_unbroken_temples_century_old$"}]}


func _q_defend(here: String, rank: String) -> Dictionary:
	var a = rank == "A"
	var spot = _poi(["hamlet", "farm", "border", "outpost"], _inside(here), 1500.0)
	if spot == null:
		spot = _spot(here, 200, 600)
	var e = _npc("muhtar", "$missions_village_headman_genzo$" if not a else "$missions_post_commander_iwao$", "elder" if not a else "ninja")
	var enemy = "bandit" if not a else ["kiri", "iwa", "kumo", "suna"].filter(func(x): return x != here).pick_random()
	return {"title": "$missions_border_post_defense$" if a else "$missions_village_defense$",
		"brief": ("$missions_enemy_villages_vanguard_will_attack$" if a else "$missions_bandit_gang_about_raid_small$"),
		"steps": [
			{"kind": "talk", "at": spot, "npc": e, "text": Lang.f("missions_talk", {"who": Lang.who(e)}), "say": ("$missions_our_scouts_spotted_three_units$" if a else "$missions_ninja_thank_gods_bandits_will$")},
			{"kind": "defend", "at": spot, "enemy": enemy, "waves": [3, 4, 4] if a else [3, 3, 4], "barricade": true, "text": "$missions_repel_waves_attackers$"},
			{"kind": "talk", "npc_id": "muhtar", "pay": "pouch", "text": Lang.f("missions_talk", {"who": Lang.who(e)}), "say": "$missions_did_this_village_grateful_well$"}]}


func _q_rescue(here: String) -> Dictionary:
	var camp = _spot(here, 250, 700)
	var h = _npc("rehine", "$missions_ume_kidnapped_merchants_daughter$", "hostage")
	h["look"]["gender"] = "f"
	return {"title": "$missions_hostage_rescue$", "brief": "$missions_merchants_daughter_has_been_kidnapped$",
		"steps": [
			{"kind": "kill", "at": camp, "enemy": "bandit", "n": 5, "camp": true, "night": true, "hostage": h, "text": "$missions_defeat_guards_camp_5$"},
			{"kind": "talk", "npc_id": "rehine", "text": "$progress_untie_hostage$", "say": "$missions_my_saviour_my_legs_gone$", "then": "follow"},
			{"kind": "talk", "at": _inside(here, 0.0, 0.3), "npc": _npc("baba", "$missions_hachiro_merchant$", "merchant"), "followers": true, "reunion": "rehine", "pay": "pouch", "text": "$missions_take_ume_her_father_waiting$", "say": "$missions_ume_my_daughter_ninja_i$"}]}


func _q_sabotage(here: String) -> Dictionary:
	var camp = _spot(here, 300, 750)
	var safe = _near_spot(camp, 70, 90)
	return {"title": "$missions_supply_sabotage$", "brief": "$missions_plant_explosive_seals_crates_enemy$",
		"steps": [
			{"kind": "points", "at": camp, "n": 4, "spread": 14, "label": "$missions_f_stick_explosive_seal$", "fx": "tag", "work": "tag", "camp": true, "guards": {"enemy": "rogue", "n": 3}, "text": "$missions_plant_explosive_seals_crates_4$"},
			{"kind": "goto", "at": safe, "r": 10.0, "name": "$missions_safe_distance$", "boom": camp, "text": "$missions_retreat_safe_distance_detonate_seals$"},
			{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_report$"}]}


## Soruşturmanın olay yeri (mağdurun başında beklediği yer): metindeki olaya göre
func _crime_site(txt: String) -> String:
	var t = Lang.src(txt).to_lower()
	for pair in [["kuyu", "well_poisoned"], ["ambar", "barn_robbed"], ["ahır", "stable_burnt"], ["atölye", "workbench"], ["fabrika", "workbench"], ["kaybol", "notice"], ["kayıp", "notice"]]:
		if String(pair[0]) in t:
			return String(pair[1])
	return ""


# ------------------------------------------------------------------ köye özgü görevler (MissionLocal.POOL)
func _from_spec(here: String, sp: Dictionary) -> Dictionary:
	var r: String = sp["r"]
	var e: String = sp.get("e", "bandit")
	var en: String = sp.get("en", "")
	var giver = _npc("veren", sp.get("g", "$misc_villager$"), "elder" if r == "D" else "civ")
	var steps = []
	match sp["p"]:
		"escort":
			var start = _start_spot(here, 10, 40)
			var dest = _poi(["hamlet", "inn", "town", "oasis", "harbor", "port"], start, 900.0)
			if dest == null or Vector2(dest[0], dest[1]).distance_to(Vector2(start[0], start[1])) < 250:
				dest = _near_spot(start, 400, 700, true)
			var n = _npc("eskort", sp["npc"], "merchant")
			var amb = [[0.35, e, 3, en], [0.75, e, 3, en]]
			if r in ["A", "S"]:
				amb.append([0.9, e, 3, en])
			steps = [{"kind": "talk", "at": start, "npc": n, "text": Lang.f("missions_meet", {"who": sp["npc"]}), "say": sp.get("s1", "")},
				{"kind": "escort", "npc_id": "eskort", "from": start, "to": dest, "ambush": amb, "text": Lang.f("missions_protect_all_way_destination", {"who": sp["npc"]})},
				{"kind": "talk", "npc_id": "eskort", "text": "$missions_complete_delivery$", "say": sp.get("s2", "")}]
		"camp":
			var at = _inside(here, 0.2, 0.6)
			var camp = _spot(here, 200, 700)
			var boss = {}
			if sp.has("boss"):
				boss = {"name": sp["boss"], "hp": 500.0 + RANK_IDX[r] * 250.0, "level": 8 + RANK_IDX[r] * 8, "power": 1.6 + RANK_IDX[r] * 0.3, "flee": r in ["A", "S"]}
			steps = [{"kind": "talk", "at": at, "npc": giver, "text": Lang.f("missions_talk", {"who": Lang.who(giver)}), "say": sp.get("s1", "")},
				{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 4)) + (1 if not boss.is_empty() else 0), "camp": true, "boss": boss, "text": Lang.f("missions_break_up_camp", {"text": (en if en != "" else "$friends_enemy$")})},
				{"kind": "talk", "npc_id": "veren", "text": Lang.f("missions_return", {"who": Lang.who(giver)}), "say": sp.get("s2", "")}]
		"collect":
			var pk = _place_kind("%s %s %s %s" % [sp.get("t", ""), sp.get("b", ""), sp.get("item", ""), sp.get("g", "")])
			var area = _place(pk, here)
			var yay := 30.0
			if Lang.src(String(sp.get("t", ""))).begins_with("Hokage Kayası"):
				# yuvalar kayanın tepesinde: eskiden metindeki "kaya" sözcüğü rastgele bir orman dağını seçiyordu
				var vk: Dictionary = Game.village(here)
				for it in Interact.items:
					if it["kind"] == "lookout" and not it.get("interior", false) and Game.to_map(it["pos"]).distance_to(Vector2(float(vk["x"]), float(vk["y"]))) < float(vk["r"]) * 1.6:
						var m: Vector2 = Game.to_map(it["pos"])
						area = [m.x, m.y]
						yay = 9.0   # seyir terasının içinde kalsın (önü uçurum)
			if area == null:
				area = _spot(here, 120, 600)
			var g = {"enemy": sp["ge"], "n": int(sp.get("gn", 2)), "ename": en} if sp.has("ge") else {}
			var g_at = _near_spot(area, 10, 25) if pk in ["hamlet", "inn", "shrine", "dock", "onsen"] else _inside(here, 0.2, 0.6)
			steps = [{"kind": "talk", "at": g_at, "npc": giver, "text": Lang.f("missions_talk", {"who": Lang.who(giver)}), "say": sp.get("s1", "")},
				{"kind": "collect", "at": area, "item": sp["item"], "n": int(sp["n"]), "spread": yay, "guard": g, "text": Lang.tf("missions_gather", {"item": Lang.t(String(sp["item"])).capitalize(), "n": int(sp["n"])})},
				{"kind": "talk", "npc_id": "veren", "text": Lang.f("missions_take", {"who": Lang.who(giver)}), "say": sp.get("s2", "")}]
		"defend":
			var dk = _place_kind("%s %s" % [sp.get("t", ""), sp.get("b", "")])
			var spot = _place(dk if dk != "" else "hamlet", here)
			if spot == null:
				spot = _spot(here, 150, 600)
			steps = [{"kind": "talk", "at": spot, "npc": giver, "text": Lang.f("missions_talk", {"who": Lang.who(giver)}), "say": sp.get("s1", "")},
				{"kind": "defend", "at": spot, "enemy": e, "ename": en, "waves": sp.get("w", [3, 3]), "barricade": ["$missions_raid$", "$missions_siege$", "$gear_defense$"].any(func(k): return k in String(sp.get("t", ""))), "text": "$missions_repel_attacks$"},
				{"kind": "talk", "npc_id": "veren", "text": Lang.f("missions_talk", {"who": Lang.who(giver)}), "say": sp.get("s2", "")}]
		"rescue":
			var camp = _spot(here, 200, 650)
			var h = _npc("rehine", sp["hostage"], "hostage")
			steps = [{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 4)), "camp": true, "hostage": h, "text": Lang.f("missions_defeat_guards", {"n": int(sp.get("n", 4))})},
				{"kind": "talk", "npc_id": "rehine", "text": Lang.f("missions_untie", {"hostage": MissionGen.person_of(String(sp["hostage"]))}), "say": sp.get("s", ""), "then": "follow"},
				{"kind": "talk", "at": _inside(here, 0.0, 0.3), "npc": _npc("yakin", sp.get("kin", "$missions_waiting_relative$"), "civ"), "followers": true, "reunion": "rehine",
					"reunion_say": [sp.get("k1", "$missions_im_back$"), sp.get("k2", "$missions_youre_alive_thank_goodness$")], "pay": "pouch",
					"text": Lang.f("missions_following_reunite_them_with_waiting", {"hostage": MissionGen.person_of(String(sp["hostage"])), "kin": sp.get("kin", "$missions_relative$")}),
					"say": sp.get("s2", "$missions_brought_them_back_safe_sound$")}]
		"patrol":
			var w1 = _spot(here, 120, 300)
			var w2 = _near_spot(w1, 200, 320)
			var w3 = _near_spot(w2, 200, 320)
			steps = [{"kind": "goto", "at": w1, "r": 12.0, "name": "$missions_patrol_point_1$", "text": "$missions_patrol_point_1_2$"},
				{"kind": "goto", "at": w2, "r": 12.0, "name": "$missions_patrol_point_2$", "text": "$missions_patrol_point_2_2$"},
				{"kind": "kill", "at": w3, "enemy": e, "ename": en, "n": int(sp.get("n", 2)), "text": "$missions_catch_suspects_at_last_point$"},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_report$"}]
		"duel":
			var at = _spot(here, 30, 150)
			var opp = _npc("rakip", sp.get("g", en), "ninja")
			steps = [{"kind": "talk", "at": at, "npc": opp, "text": Lang.f("missions_meet", {"who": Lang.who(opp)}), "say": sp.get("s1", "")},
				{"kind": "kill", "at": at, "at_npc": "rakip", "enemy": e, "n": 1, "boss": {"name": en, "hp": float(sp.get("hp", 700.0)), "level": int(sp.get("lv", 22)), "power": 2.0 + RANK_IDX[r] * 0.3}, "text": Lang.f("missions_win_duel", {"text": en})},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "$misc_village$", "say": [en, sp.get("s2", "")], "text": "$missions_return_village$"}]
		"investigate":
			var v = _npc("veren", sp.get("g", "$missions_victim$"), "merchant")
			var w1 = _npc("tanik1", sp["w1"], "civ")
			var w2 = _npc("tanik2", sp["w2"], "civ")
			var camp = _spot(here, 150, 550)
			var choices = []
			for c in sp["c"]:
				choices.append({"label": c[0], "ok": c[1], "reply": "$missions_clues_point_this_go_after$" if c[1] else "$missions_hmm_clues_dont_fit_that_2$"})
			choices.shuffle()
			var s0 = {"kind": "talk", "at": _inside(here, 0.15, 0.5), "npc": v, "busy": "fret", "text": Lang.f("missions_talk", {"who": Lang.who(v)}), "say": sp["b"]}
			var crime = _crime_site("%s %s" % [sp["t"], sp["b"]])
			if crime != "":
				s0["site"] = crime
			var trail = ["prints", MissionWork.clue_kind(String(sp["item"])), "ash"]
			steps = [s0,
				{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w1, "text": Lang.f("missions_witness", {"text": sp["w1"]}), "say": sp["w1s"]},
				{"kind": "talk", "at": _inside(here, 0.2, 0.6), "npc": w2, "text": Lang.f("missions_witness", {"text": sp["w2"]}), "say": sp["w2s"]},
				{"kind": "collect", "at": _near_spot(camp, 60, 90), "item": sp["item"], "n": 3, "spread": 16, "work": "clue", "label": "$missions_f_examine_trail$", "clues": trail,
					"finds": trail.map(func(k): return MissionWork.clue_find(k, int(sp.get("n", 3)))), "text": "$missions_examine_tracks_outside_village_3$"},
				{"kind": "talk", "npc_id": "veren", "text": Lang.f("missions_tell", {"who": Lang.who(v)}), "say": "$missions_based_what_found_whos_culprit$", "choices": choices},
				{"kind": "kill", "at": camp, "enemy": e, "ename": en, "n": int(sp.get("n", 3)), "camp": true, "text": "$missions_catch_culprits$"},
				{"kind": "talk", "npc_id": "veren", "text": Lang.f("missions_return", {"who": Lang.who(v)}), "say": "$missions_truth_has_come_out_village$"}]
			giver = v
		"chase":
			# olay yeri açık zeminde: rastgele nokta bir binanın (ör. hastane) içine düşünce işaret orayı gösteriyor, oyuncu yaklaşamıyor, kaçak da içeride doğuyordu
			var mw = open_ground(_w(_inside(here, 0.15, 0.55)), 40.0)
			var mm = Game.to_map(mw)
			var market = [mm.x, mm.y]
			steps = [{"kind": "goto", "at": market, "r": 10.0, "name": "$missions_crime_scene$", "text": "$missions_go_scene$"},
				{"kind": "chase", "at": market, "time": 75.0, "thief": sp.get("en", "Kaçak"), "text": "$missions_catch_fugitive$"},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_hand_them_over$"}]
		"stealth":
			var camp = _spot(here, 250, 700)
			steps = [{"kind": "goto", "at": _near_spot(camp, 70, 90), "r": 10.0, "name": "$missions_near_target$", "night": true, "text": "$missions_when_night_falls_go_near_2$"},
				{"kind": "stealth", "at": camp, "enemy": e, "ename": en, "n": 4, "goal": Lang.t(String(sp.get("item", "belge"))).capitalize(), "text": Lang.tf("missions_take_without_being_noticed_f", {"belgeyi": Lang.t(String(sp.get("item", "belgeyi")))})},
				{"kind": "goto", "at": _inside(here, 0.0, 0.25), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village$"}]
	if steps.is_empty():
		_gen_site = {}
		return {}
	var out = {"title": sp["t"], "brief": sp["b"], "giver": giver["name"] if sp.has("g") else Lang.f("missions_mission_desk", {"village": Game.village(here).get("name", here)}),
		"steps": steps, "rank": r, "village": here, "type": "quest", "local": true}
	if not _gen_site.is_empty():
		out["site"] = _gen_site
		_gen_site = {}
	return out


# ------------------------------------------------------------------ görev masası (veri API'si + varsayılan diyalog)
var _boards := {}   # köy -> {"t": msec, "list": [...], "rank": int}
var _board_seq := 0


func rep(vid: String) -> int:
	return int(Game.profile.get("rep", {}).get(vid, 0))


## Köy dışından gelenler itibar kazanana kadar az ve düşük rütbeli görev görür
func board_limits(vid: String) -> Dictionary:
	var ranks: Array = RANK_FOR[int(Game.profile["rank"])].duplicate()
	var note = ""
	# chūnin: jōnin terfisi 6 B-rank + 4 A-rank görev ister; Güç 60'tan itibaren panoda A-rank görevler de çıkar
	if int(Game.profile["rank"]) == 2:
		if int(Game.profile.get("level", 1)) >= 60:
			ranks.append("A")
		else:
			note = "$missions_rank_missions_unlock_at_power$"
	# genin takımı olan hoca: takımına D/C görevleri de verilir (kanon: Kakashi ve Takım 7)
	if int(Game.profile["rank"]) >= 3 and String(Game.profile.get("pupils", {}).get("state", "")) == "active":
		for r in ["C", "D"]:
			if not r in ranks:
				ranks.push_front(r)
	if vid == Progress.home():
		return {"ranks": ranks, "max": 6, "note": note}
	var rp = rep(vid)
	if rp < 20:
		var low = ranks.filter(func(x): return x in ["D", "C"])
		return {"ranks": low if not low.is_empty() else ["C"], "max": 2, "note": Lang.f("missions_youre_stranger_here_more_missions", {"n": rp})}
	if rp < 60:
		return {"ranks": ranks.filter(func(x): return x != "S"), "max": 4, "note": Lang.f("missions_youre_known_here_at_reputation", {"n": rp})}
	return {"ranks": ranks, "max": 6, "note": ""}


## Görev masası verisi: [{id, title, rank, village, giver, brief, objectives, rewards{ryo,xp,gear_chance,rep}, local, steps}]
func board_missions(vid: String, refresh := false) -> Array:
	if vid == LazyFx.g("RogueJobs").BOARD:
		return LazyFx.g("RogueJobs").board(refresh)   # yeraltı panosu
	var now = Time.get_ticks_msec()
	if not refresh and _boards.has(vid) and now - int(_boards[vid]["t"]) < 600000 and int(_boards[vid]["rank"]) == int(Game.profile["rank"]) and _boards[vid].get("ranks", []) == board_limits(vid)["ranks"] and int(_boards[vid].get("stamp", 0)) == LazyFx.g("WorldNews").stamp(vid) + LazyFx.g("Tokumu").damga():
		# en yüksek rütbeli görev alındıysa (terfi şartı: ör. 3 A-rank) pano beklemeden yenilenir
		var rk: Array = _boards[vid]["ranks"]
		var top0 = rk[rk.size() - 1]
		if rk.size() <= 1 or (_boards[vid]["list"] as Array).any(func(x): return x["rank"] == top0):
			return _boards[vid]["list"]
	var lim = board_limits(vid)
	var ranks: Array = lim["ranks"]
	var out = []
	# dünyada olanlardan doğan ilanlar (WorldNews): kayıp ninja, soyulan kervan, firari, son yadigâr, yangın
	var st_news = LazyFx.g("WorldNews").stamp(vid) + LazyFx.g("Tokumu").damga()
	out.append_array(LazyFx.g("Tokumu").pano(vid))   # jōnine özel dosya
	for inc in LazyFx.g("WorldNews").open_for(vid):
		if not LazyFx.g("WorldNews").rank_of(inc) in ranks and String(inc["kind"]) != "fire":
			continue   # rütbene göre değil: başka takım gider (yangına herkes koşar)
		var dm = LazyFx.g("WorldNews").mission_for(inc)
		if dm.is_empty():
			inc["left"] = 0.0   # geçersiz (kişi öldü vb.): bir sonraki turda kapanır
		else:
			out.append(dm)
	var local = (LazyFx.g("MissionLocal").POOL.get(vid, []) as Array).filter(func(x): return x["r"] in ranks)
	local = local.duplicate()
	local.shuffle()
	for sp in local.slice(0, 3):
		var m = _from_spec(vid, sp)
		if not m.is_empty():
			out.append(m)
	var gen = []
	var sefer := []
	var recent: Array = Game.profile.get("mis_recent", [])
	for r in ranks:
		var ts = _templates(r, vid).filter(func(x): return not x["title"] in recent)
		sefer.append_array(ts.filter(func(x): return int(x.get("sefer", 0)) > 0))
		ts.shuffle()
		gen.append_array(ts.slice(0, 1))
	# rastgele üretilen görevler: her panoda farklı işveren, hedef, eşya, düşman (MissionGen)
	for sp in LazyFx.g("MissionGen").specs(vid, ranks, 5 + ranks.size()):
		var gm = _from_spec(vid, sp)
		if not gm.is_empty():
			gen.append(gm)
	gen.shuffle()
	# keşif seferi: her iki yenilemenin birinde panoda bir tane olur (havuzda onca ilanın arasında kayboluyordu; ölçüm 2026-12-25:
	# 12 yenilemede 0-3, jōninde hiç)
	if not sefer.is_empty() and randf() < 0.5 and not gen.any(func(x): return int(x.get("sefer", 0)) > 0):
		gen.push_front(sefer.pick_random())
	# önce sınır uygulanır: garanti kontrolü oyuncunun göreceği liste üzerinde yapılsın (yerel ilanlar sınırı aşabilir)
	out = out.slice(0, int(lim["max"]))
	# panoda en yüksek rütbeden en az bir görev hep olsun (terfi şartı görevleri kaybolmasın)
	var top = ranks[ranks.size() - 1]
	var want_top = 2 if top == "A" and int(Game.profile["rank"]) == 2 else 1   # chūnin: jōnin için A-rank'lar hep panoda
	if ranks.size() > 1:
		for _k in want_top:
			if out.filter(func(x): return x["rank"] == top).size() >= want_top:
				break
			var ti = gen.find_custom(func(x): return x["rank"] == top)
			if ti < 0:
				var extra = _templates(top, vid)
				if extra.is_empty():
					break
				gen.append(extra.pick_random())
				ti = gen.size() - 1
			var tm = gen.pop_at(ti)
			if out.size() >= int(lim["max"]):
				var ri = out.find_custom(func(x): return x["rank"] != top)
				if ri >= 0:
					out[ri] = tm
			else:
				out.append(tm)
	for m in gen:
		if out.size() >= int(lim["max"]):
			break
		out.append(m)
	out = out.slice(0, int(lim["max"]))
	for m in out:
		_board_seq += 1
		m["id"] = "b%d" % _board_seq
		m["objectives"] = m["steps"].map(func(x): return x["text"])
		var rw: Array = REWARD[m["rank"]]
		m["rewards"] = {"ryo": rw[0], "xp": rw[1], "gear_chance": GEAR_CHANCE[m["rank"]], "rep": REP_GAIN[m["rank"]]}
	_boards[vid] = {"t": now, "list": out, "rank": int(Game.profile["rank"]), "ranks": ranks, "stamp": st_news}
	return out


static func _script_has(scr, method: String) -> bool:
	if scr == null:
		return false
	for m in scr.get_script_method_list():
		if m["name"] == method:
			return true
	return false


func open_board(it: Dictionary) -> void:
	var here = Progress.home()
	var best = 1e9
	for v in Game.world_info["villages"]:
		var d: float = Game.to_map(it["pos"]).distance_to(Vector2(v["x"], v["y"]))
		if d < best:
			best = d; here = v["id"]
	board_village = here
	var cur = active()
	if not cur.is_empty():
		var opts = [{"label": Lang.f("missions_abandon_mission_reputation", {"rank": REP_GAIN.get(cur.get("rank", "D"), 2)}), "cb": func(): abandon()}]
		Hud.dialog("$missions_mission_desk_3$", Lang.f("missions_active_mission_step", {"title": cur["title"], "rank": cur["rank"], "desc": cur["desc"], "progress": int(cur.get("progress", 0)) + 1, "count": cur["count"]}), opts)
		return
	if Hud.has_method("show_mission_board"):
		Hud.call("show_mission_board", here)
		return
	board = board_missions(here)
	var opts = []
	for m in board:
		var rw: Dictionary = m["rewards"]
		opts.append({"label": "[%s] %s%s — %d Ryō%s" % [m["rank"], "★ " if m.get("local", false) else "", m["title"], rw["ryo"], "$missions_equipment$" if rw["gear_chance"] >= 0.5 else ""],
			"cb": _brief.bind(m), "tip": m["brief"]})
	var lim = board_limits(here)
	Hud.dialog(Lang.f("missions_mission_desk_2", {"here": Game.village(here)["name"]}), Lang.f("missions_rank_reputation_village_specific_mission", {"rank": Data.RANKS[int(Game.profile["rank"])], "here": Game.village(here)["name"], "here2": rep(here), "note": ("\n" + lim["note"]) if lim["note"] != "" else ""}), opts)


func _brief(m: Dictionary) -> void:
	var lines = []
	for i in m["steps"].size():
		lines.append("%d. %s" % [i + 1, m["steps"][i]["text"]])
	Hud.dialog("[%s] %s" % [m["rank"], m["title"]], Lang.f("missions_issued_by", {"brief": m["brief"], "giver": m["giver"], "lines": "\n".join(lines)}),
		[{"label": "$missions_accept$", "cb": accept.bind(m)}, {"label": "$missions_look_at_other_missions$", "cb": func(): open_board({"pos": _vpos(board_village)})}])


## m: görev sözlüğü ya da board_missions'tan gelen id
func accept(m) -> void:
	if not m is Dictionary:
		var found = {}
		for vid in _boards:
			for x in _boards[vid]["list"]:
				if String(x.get("id", "")) == String(m):
					found = x
		if found.is_empty():
			return
		m = found
	for vid in _boards:
		_boards[vid]["list"] = (_boards[vid]["list"] as Array).filter(func(x): return x.get("id", "") != m.get("id", "?"))
	m = m.duplicate(true)
	if m.has("title"):
		LazyFx.g("MissionGen").remember(String(m["title"]))
	if not m.has("steps"):
		m["steps"] = [{"kind": "goto", "at": [0, 0], "text": m.get("desc", "")}]
	_skip_middleman(m)
	m["id"] = "q%d" % Time.get_ticks_msec()
	m["step"] = 0
	m["progress"] = 0
	m["count"] = m["steps"].size()
	m["flags"] = {}
	m["type"] = "quest"
	_beklet()
	Game.profile["active_mission"] = m
	Game.profile["track"] = ""   # yeni görev alınınca ok ona dönsün
	Hud.banner(Lang.f("missions_mission", {"title": m["title"]}), "%s-rank" % m["rank"], Color(1, 0.75, 0.35))
	_setup(m)


## Araya giren iş (sınır baskını, Kage çağrısı) eldeki görevi silmez: görev bekler, araya giren bitince kaldığı adımdan sürer.
## (2026-12-31 oyuncu: baskın usta sınavının üstüne yazıyordu, usta "sınavın bitmedi" deyip kalıyordu)
func _beklet() -> void:
	var e := active()
	if e.is_empty() or String(e.get("type", "")) != "quest":
		return
	var esya := {}
	for k in ["package", "ipucu", "yabani ot"]:   # temizlik bunları çantadan alır
		if Game.profile.get("inventory", {}).has(k):
			esya[k] = Game.profile["inventory"][k]
	e["bekleyen_esya"] = esya
	(Game.profile.get_or_add("bekleyen_gorev", []) as Array).append(e)
	_cleanup()
	Hud.msg(Lang.tf("missions_current_mission_hold_continues_where_left", {"title": LazyFx.g("Lang").t(String(e.get("title", "")))}), Color(1, 0.85, 0.6), 6.0)


func _bekleyeni_ac() -> void:
	var l: Array = Game.profile.get("bekleyen_gorev", [])
	if l.is_empty():
		return
	var m: Dictionary = l.pop_back()
	var esya: Dictionary = m.get("bekleyen_esya", {})
	m.erase("bekleyen_esya")
	for k in esya:
		Game.profile["inventory"][k] = esya[k]
	if l.is_empty():
		Game.profile.erase("bekleyen_gorev")
	Game.profile["active_mission"] = m
	Hud.banner(Lang.f("missions_mission", {"title": m["title"]}), LazyFx.g("Lang").t("$missions_where_left_off$"), Color(1, 0.75, 0.35))
	_setup(m)
	Hud.objective_changed()
	Game.save_soon()


## Panodan/Kage'den alınan görevde köy içindeki aracıya uğramak yok: ilk "git konuş" adımı köyün içindeyse
## atlanır, sözü görev açıklamasına eklenir; aracı görev sonunda rapor verilecek kişi olarak bekler.
func _skip_middleman(m: Dictionary) -> void:
	var steps: Array = m.get("steps", [])
	if steps.size() < 2:
		return
	var s0: Dictionary = steps[0]
	if s0.get("kind", "") != "talk" or not s0.has("npc") or not s0.has("at") or s0.has("choices") or s0.has("then"):
		return
	var v = Game.village(String(m.get("village", Progress.home())))
	if v.is_empty():
		return
	if Vector2(float(s0["at"][0]), float(s0["at"][1])).distance_to(Vector2(float(v["x"]), float(v["y"]))) > float(v.get("r", 200)):
		return   # müşteri görev yerinde bekliyor (savunma, eskort...) -> o gerçek görev adımı
	var spec: Dictionary = s0["npc"]
	var id = String(spec.get("id", ""))
	if String(s0.get("say", "")) != "":
		m["brief"] = "%s

%s: \"%s\"" % [m.get("brief", ""), spec.get("name", ""), s0["say"]]
	steps.remove_at(0)
	for st2 in steps:
		if st2.get("npc_id", "") == id and not st2.has("npc"):
			st2.erase("npc_id")
			st2["npc"] = spec
			st2["at"] = s0["at"]
			st2["early"] = true   # görev veren baştan beri yerinde (işiyle meşgul), sonunda ona dönülür
			if s0.has("busy"):
				st2["busy"] = s0["busy"]
			if s0.has("site"):
				st2["site"] = s0["site"]
			break

func abandon() -> void:
	var m = active()
	if not m.is_empty():
		_rep(m.get("village", Progress.home()), -REP_GAIN.get(m.get("rank", "D"), 2))
	if String(m.get("exam", "")) == "chunin":
		ChuninExam.withdraw()   # sınav aşaması da sıfırlanır: yoksa Hokage yeni sınav vermiyordu
	_cleanup()
	Game.profile["active_mission"] = {}
	Hud.objective_changed()


func fail(reason: String) -> void:
	var m = active()
	if m.is_empty():
		return
	LazyFx.g("Istatistik").arti("gorev_kotu")
	Hud.banner("$missions_mission_failed$", reason, Color(1, 0.4, 0.35))
	Sfx.play("hurt", null, 0.7)
	_call_hook(String(m.get("hook", "")), m.duplicate(true), false)
	LazyFx.g("HaberAgi").soylenti("gorev_kotu", false)
	_rep(m.get("village", Progress.home()), -REP_GAIN.get(m.get("rank", "D"), 2) * 2)
	_cleanup()
	Game.profile["active_mission"] = {}
	Hud.objective_changed()


func _rep(vid: String, n: int) -> void:
	if not Game.profile.has("rep"):
		Game.profile["rep"] = {}
	if n > 0:
		n = int(round(n * (1.0 + LazyFx.g("Stats").skill(Game.profile, "rep"))))
	Game.profile["rep"][vid] = int(Game.profile["rep"].get(vid, 0)) + n


## Kayıttan yüklenen ya da yeni kabul edilen görevin mevcut adımını kurar
func _setup(m: Dictionary) -> void:
	if m.get("type", "") != "quest":
		_setup_legacy(m)
		return
	_cleanup_nodes()
	_begin_step()


func _cur() -> Dictionary:
	var m = active()
	if m.is_empty() or m.get("type", "") != "quest":
		return {}
	var i = int(m["step"])
	return m["steps"][i] if i < m["steps"].size() else {}


func _key() -> String:
	var m = active()
	return "%s:%d" % [m.get("id", ""), int(m.get("step", 0))]


# ------------------------------------------------------------------ adım başlatma
var site_node: Node3D = null


## Eski kayıtta suyun içine düşmüş görev yerleri en yakın kuru yere taşınır (aynı yeri kullanan adımlar birlikte)
func _kuruya_al(m: Dictionary) -> void:
	if m.get("_kuru", false):
		return
	m["_kuru"] = true
	var tasinan := {}
	for s in m.get("steps", []):
		var at = s.get("at")
		if at is Array and at.size() >= 2 and Lang.src(String(s.get("name", ""))) != "Kage Kulesi" and Game.islak(float(at[0]), -float(at[1])):
			var k := "%.1f,%.1f" % [float(at[0]), float(at[1])]
			if not tasinan.has(k):
				tasinan[k] = _temiz([float(at[0]), float(at[1])])
			s["at"] = (tasinan[k] as Array).duplicate()


## Görev mekânı (mezra, han, harabe...) bütün ayak iziyle boş yere oturur; aynı yerdeki adımlar da onunla kayar. Bir kez.
func _settle_site(m: Dictionary) -> void:
	var sd: Dictionary = m["site"]
	if bool(sd.get("ok", false)) or String(sd["kind"]) == "dock" or not SiteFit.ready():
		return   # iskele kıyıda kalır
	sd["ok"] = true
	var c0 := Vector2(float(sd["at"][0]), float(sd["at"][1]))
	var q := SiteFit.place(_w(sd["at"]), SiteFit.SITE_RECT.get(String(sd["kind"]), Rect2(-8, -8, 16, 16)))
	var c1: Vector2 = Game.to_map(q)
	var d := c1 - c0
	sd["at"] = [c1.x, c1.y]
	if d.length() < 0.5:
		return
	for s in m["steps"]:
		for k in ["at", "from", "to"]:
			var a = s.get(k)
			if a is Array and a.size() == 2 and (a[0] is float or a[0] is int) and Vector2(float(a[0]), float(a[1])).distance_to(c0) < 60.0:
				s[k] = [float(a[0]) + d.x, float(a[1]) + d.y]


## Çadırlı kamp (gizlilik / iş görevleri): tüm halka boş zeminde; yer bir kez seçilir, kayıtta kalır
func _camp_site(s: Dictionary, c: Vector3) -> Vector3:
	if not bool(s.get("camp_ok", false)) and SiteFit.ready():
		s["camp_ok"] = true
		c = SiteFit.place(c, Rect2(-16, -16, 32, 32), 0.0, 240.0, {"road": 6.0, "avoid": SiteFit.forests()})
		s["at"] = [Game.to_map(c).x, Game.to_map(c).y]
	return c


func _begin_step() -> void:
	_kuruya_al(active())
	var m = active()
	if String(m.get("hook", "")) == "Kage.summit_done":
		Kage.eski_zirve.call_deferred()   # eski kayıt: ayakta gezilen zirve görevi yerine masalı zirve
		return
	if m.has("site") and (site_node == null or not is_instance_valid(site_node)):
		_settle_site(m)
		site_node = _build_site(String(m["site"]["kind"]), _w(m["site"]["at"]))
		pickups.append(site_node)   # görev bitince kalkar
	var s = _cur()
	if s.is_empty():
		return
	if s.has("skip_if") and m.get("flags", {}).get(String(s["skip_if"]), false):
		m["step"] = int(m["step"]) + 1
		if int(m["step"]) >= m["steps"].size():
			complete()
		else:
			_begin_step()
		return
	for n in step_nodes:
		if is_instance_valid(n):
			if n.has_meta("lair_mouth") and m.has("lair_h"):
				pickups.append(n)   # rehine hâlâ inde: mağara ağzı görev sonuna kadar kalır (çıkınca geri girilemiyordu, Discord 2026-12-06)
				continue
			_retire(n)   # adım değişince kamp / cesetler gözünün önünde yok olmaz
	step_nodes.clear()
	_lair_mouth_ensure(m)
	_is_yeri_tamamla(m)
	# iş yerleri görev başından beri kurulu (tarla, bahçe); görev veren orada işiyle meşgul
	for es in m["steps"]:
		if String(es.get("work", "")) == "paint":
			MissionWork.I().garden(_w(es["at"]), int(es.get("n0", es["n"])))
		elif String(es.get("work", "")) == "weed":
			MissionWork.I().field(_w(es["at"]))
		if es.has("site") and es.has("at"):
			MissionWork.I().site(String(es["site"]), _w(es["at"]))
	for es in m["steps"]:
		if es.get("early", false) and es.has("npc"):
			_work_npc(_ensure_npc(es), es)
	st = {"n": 0, "t": 0.0}
	m["progress"] = int(m["step"])
	m["desc"] = s["text"]
	_track_base = null   # başka hedef takip edilirken saklanan eski görev değerleri yeni adımın adını ezmesin
	has_marker = true
	target_name = s.get("name", m["title"])
	Hud.objective_changed()
	Hud.objective_progress("")
	if s.get("night", false) and Game.world:
		var tod: float = Game.world.env.time_of_day
		if tod > 0.25 and tod < 0.78:
			Game.world.env.time_of_day = 0.86
			Hud.msg("$missions_waited_for_night_fall$", Color(0.7, 0.8, 1.0))
	if s.has("setup"):
		MissionWork.I().call_deferred("step_setup", String(s["setup"]), s)
	var root = get_tree().current_scene
	match s["kind"]:
		"goto":
			target_marker = _goto_yeri(s)
		"talk":
			var npc = _ensure_npc(s)
			if npc:
				target_marker = npc.global_position
				target_name = npc.display
				_work_npc(npc, s)
				target_marker = npc.global_position
				if s.has("at"):
					var nm0 = Game.to_map(npc.global_position)
					s["at"] = [nm0.x, nm0.y]
					for later in m["steps"]:
						if later != s and later.get("kind", "") == "talk" and later.has("at") and String(later.get("npc", {}).get("id", "")) == npc.quest_tag:
							later["at"] = [nm0.x, nm0.y]
				if s.get("cart", false):
					MissionWork.I().cart_begin(npc)
				if s.has("from") and not npc.has_meta("arrived"):
					# yolun ucundan yürüyerek gelir
					npc.set_meta("arrived", true)
					var stop_at = npc.global_position
					npc.global_position = open_ground(_w(s["from"]), 10.0)
					npc.mode = "march"
					npc.goal = stop_at
					npc.speed = 2.6
				if not npc.visible:
					MissionWork.I().walk_back(npc)
		"kill":
			var c = _w(s["at"])
			if s.has("at_npc") and npcs.has(s["at_npc"]) and is_instance_valid(npcs[s["at_npc"]]):
				c = npcs[s["at_npc"]].global_position
				npcs[s["at_npc"]].queue_free()
				npcs.erase(s["at_npc"])
			if s.get("camp", false):
				# yerleşke: düşman tipine ve göreve göre (haydut kampı, kale, karakol, mağara sığınağı, deney ini);
				# yoldan uzak, ormanın/kayalığın içinde
				st["lair"] = _lair_kind(s)
				if bool(s.get("camp_ok", false)):   # kayıttan dönünce aynı yer
					Roadside._add_clear(Game.to_map(c).x, Game.to_map(c).y, 24.0)
				else:
					c = _lair_site(c, String(st["lair"]))
					s["camp_ok"] = SiteFit.ready()
				s["at"] = [Game.to_map(c).x, Game.to_map(c).y]
				step_nodes.append(_camp(c, String(st["lair"])))
			target_marker = c
			s["n0"] = int(s.get("n0", s["n"]))
			var es = []
			if String(st.get("lair", "")) in INLER:
				s["n"] = 1   # düşman içeride: mağaraya girince karşına çıkar
			else:
				es = _spawn_kill(s, c)
			if s.has("hostage") and String(st.get("lair", "")) in INLER:
				m["lair_h"] = String(s["hostage"].get("id", ""))   # rehine inin dibinde (lair_room kurar)
				m["lair_kind"] = String(st["lair"])
				m["lair_at"] = s["at"]
			elif s.has("hostage"):
				var hp = c + Vector3(3, 0, 3)
				var h = _make_npc(s["hostage"], hp)
				h.mode = "cower"
				MissionWork.I().bind(h)   # kazığa bağlı
		"collect":
			var c = _w(s["at"])
			target_marker = c
			var wk = String(s.get("work", ""))
			if wk == "" and MissionWork.item_class(String(s["item"])) != "":
				wk = "item"   # rastgele havuz eşyası: kendi modeli, elle alınır / küfeye yüklenir
				if MissionWork.item_act(String(s["item"])) == "back":
					MissionWork.I().load_begin()
			var fld = {}
			if wk == "weed":
				fld = MissionWork.I().field(c)
				(fld["spots"] as Array).shuffle()
				target_marker = fld["root"].global_position
			for i in (int(s["n"]) + 1 if wk != "" else 0):
				var wq = c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * float(s.get("spread", 20))
				var extra = {}
				if s.has("pile"):
					extra = {"pile": String(s["pile"]), "pile_at": fld["pile_at"] if not fld.is_empty() else c + Vector3(2.5, 0, 1.5)}
				if not fld.is_empty():
					wq = fld["spots"][i % fld["spots"].size()]
				else:
					wq = open_ground(wq, 12.0)
				if wk == "clue":
					if i >= int(s["n"]):
						continue   # ipuçlarının yedeği olmaz
					var clks: Array = s.get("clues", [])
					var clk = String(clks[i]) if i < clks.size() else String(["prints", "ash", "bandana"][i % 3])
					extra = {"clue": i, "ck": clk, "find": String((s.get("finds", []) as Array)[i]) if i < (s.get("finds", []) as Array).size() else MissionWork.clue_find(clk)}
				elif wk == "sack" and i >= int(s["n"]):
					continue
				if wk == "item":
					extra = {"item": String(s["item"]), "act": MissionWork.item_act(String(s["item"])), "reach": 0.6}
					MissionWork.I().make(wk, wq, randf() * TAU, i, MissionWork.item_label(String(s["item"])), extra)
					continue
				MissionWork.I().make(wk, wq, randf() * TAU, i, String(s.get("label", "$missions_f_gather$")), extra)
			for i in (int(s["n"]) + 2 if wk == "" else 0):
				var pk = Pickup.new()
				pk.item = s["item"]
				root.add_child(pk)
				var q = c + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * float(s.get("spread", 20))
				pk.global_position = open_ground(q, 12.0)   # ağaç gövdesi/kökü, bina, kaya içine düşmesin (eskiden hiç bakılmıyordu)
				step_nodes.append(pk)
			var g: Dictionary = s.get("guard", {})
			if not g.is_empty():
				_spawn(g["enemy"], c, int(g["n"]), 25.0, g.get("ename", ""))   # tek güçlü bekçi
		"escort":
			var npc: QuestNPC = npcs.get(s["npc_id"])
			if npc == null or not is_instance_valid(npc):
				npc = _make_npc(_npc(s["npc_id"], "$missions_escort$"), _w(s["from"]))
			npc.team = "player"
			if not npc.is_in_group("fighters"):
				npc.add_to_group("fighters")
			npc.max_hp = 260.0
			npc.hp = npc.max_hp
			npc.mode = "escort"
			_escort_route(s, npc)
			st["amb"] = 0
			target_marker = npc.global_position
			target_name = npc.display
		"stealth":
			var c = _camp_site(s, _w(s["at"]))
			target_marker = c
			step_nodes.append(_camp(c))
			var gs = _spawn(s["enemy"], c, int(s["n"]), 16.0, s.get("ename", ""), false)
			st["guards"] = gs
			st["cones"] = []
			for e in gs:
				e.blind_t = 1e9
				var cone = _cone_mesh()
				root.add_child(cone)
				step_nodes.append(cone)
				st["cones"].append(cone)
			st["detect"] = 0.0
			st["alarm"] = false
			if s.has("vip"):
				# ANBU suikast emri (2026-12-10): hedef nöbetçilerin ortasında; fark edilmeden arkasından indirilir. Alarm çalarsa hedef kaçar.
				var vp: Enemy = _spawn_boss(s["vip"], String(s["enemy"]), open_ground(c + Vector3(1.5, 0, -2.0), 6.0))
				vp.blind_t = 1e9
				vp.set_meta("q", _key())
				vp.set_meta("silent_kill", true)
				step_nodes.append(vp)
				gs.append(vp)
				var vcone = _cone_mesh()
				root.add_child(vcone)
				step_nodes.append(vcone)
				st["cones"].append(vcone)
				st["vip"] = vp
				target_marker = vp.global_position
			else:
				MissionWork.I().make("book", open_ground(c + Vector3(2.6, 0, 1.4), 6.0), randf() * TAU, 0, "[F] %s" % s.get("goal", "$missions_take_codebook$"), {"look": String(s.get("goal", ""))})
		"tail":
			_setup_tail(s)
		"chase":
			var c = _w(s["at"])
			var a = Enemy.archetype("bandit", 1)
			a["name"] = s.get("thief", "$missions_nezumi_scroll_thief$")
			a["speed"] = 9.4
			a["hp"] = 160.0
			a["level"] = 14
			a["respawn"] = false
			var e = Enemy.new()
			e.setup(a)
			e.set_meta("q", _key())
			root.add_child(e)
			var p = open_ground(c + Vector3(8, 0, 0), 20.0)
			p.y = Game.ground_height(p.x, p.z)
			e.global_position = p
			e.home = p
			step_nodes.append(e)
			st["thief"] = e
			st["caught"] = false
			Hud.banner("$missions_thief$", Lang.f("missions_give_chase", {"time": int(s["time"])}), Color(1, 0.6, 0.3))
		"defend":
			var c = _w(s["at"])
			target_marker = c
			# köy içi savunma: köyün muhafızları da yanında savaşır (tek başına dalgalara karşı kalma)
			var dv = Game.village_at(c) if Game.has_method("village_at") else ""
			if dv == "":
				for vv in Game.world_info["villages"]:
					if Game.to_map(c).distance_to(Vector2(vv["x"], vv["y"])) < float(vv["r"]) * 1.1:
						dv = String(vv["id"])
						break
			if dv != "" and not Orgs.is_rogue():
				var lv = int(Game.profile.get("level", 1))
				for i in 3:
					var g = Kage._ninja_of(dv, i, lv + randi_range(-2, 2), "player")
					get_tree().current_scene.add_child(g)
					var q = open_ground(c + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 6.0, 15.0)
					g.global_position = q
					g.home = q
					FX.smoke_puff(q + Vector3.UP, 0.8, 10)
					step_nodes.append(g)
				Hud.msg("$missions_village_guards_have_joined_defense$", Color(0.7, 0.9, 1.0))
			# barikat kurulu, köylüler saman balyalarının ardına sinmiş
			var hid = []
			var bs: Dictionary = MissionWork.I().barricade(c) if s.get("barricade", false) else {}
			for i in (3 if not bs.is_empty() else 0):
				var vn = _make_npc(_npc("koylu%d" % i, "$misc_villager$", "civ"), bs["hide"][i])
				vn.global_position = Vector3(bs["hide"][i].x, Game.ground_height(bs["hide"][i].x, bs["hide"][i].z), bs["hide"][i].z)
				vn.home = vn.global_position
				vn.mode = "cower"
				hid.append(vn)
			st["hid"] = hid
			st["wave"] = -1
			st["alive"] = []
			st["next_t"] = 2.0
		"track":
			_track_route(s)
			target_marker = st["prints"][0]
			MissionWork.I().dog_begin(st["prints"])
			Hud.msg("$missions_ninken_has_scent_follow_sandal$", Color(0.8, 0.95, 1.0))
		"points":
			var c = _camp_site(s, _w(s["at"])) if s.get("camp", false) else _w(s["at"])
			target_marker = c
			if s.get("camp", false):
				step_nodes.append(_camp(c))
			var gd: Dictionary = s.get("guards", {})
			if not gd.is_empty():
				var gs = _spawn(gd["enemy"], c, int(gd["n"]), 16.0, "", false)
				st["guards"] = gs
				st["cones"] = []
				for e in gs:
					e.blind_t = 1e9
					var cone = _cone_mesh()
					root.add_child(cone)
					step_nodes.append(cone)
					st["cones"].append(cone)
				st["detect"] = 0.0
				st["alarm"] = false
			if String(s.get("work", "")) == "paint":
				var gdn = MissionWork.I().garden(c, int(s["n"]))
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = MissionWork.I().arm_garden(s["label"])
				target_marker = gdn["root"].global_position
			if String(s.get("work", "")) == "douse":
				var fd2: Dictionary = MissionWork.I().fire_site(c, s["label"])
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = (fd2["flames"] as Array).filter(func(x): return is_instance_valid(x)).size()
				target_marker = fd2["root"].global_position + Vector3.UP * 2.0
				var dmap = Game.to_map(fd2["door"])
				var omap = Game.to_map(fd2["npc_at"])
				var si = int(m["step"])
				if si + 2 < m["steps"].size():
					m["steps"][si + 1]["at"] = [dmap.x, dmap.y]
					m["steps"][si + 2]["at"] = [omap.x, omap.y]
					var own = _ensure_npc({"at": [omap.x, omap.y], "npc": m["steps"][si + 2].get("npc", {})})
					if own and not own.has_meta("was_busy"):
						own.set_meta("was_busy", true)
						MissionWork.I().place_worker(own, fd2["npc_at"], fd2["face"])
						MissionWork.I().busy(own, "fret")
						MissionWork.I()._say(own, "$missions_help_my_child_inside$", 4.0)
			if String(s.get("work", "")) in ["fish", "plank", "build", "teach", "block", "stash", "cage", "pack", "decoy", "rob"]:
				s["n0"] = int(s.get("n0", s["n"]))
				s["n"] = MissionWork.I().job_begin(String(s["work"]), int(s["n0"]), s["label"])
				if is_instance_valid(MissionWork.inst.job_d.get("root")):
					target_marker = MissionWork.inst.job_d["root"].global_position
			if String(s.get("work", "")) == "haul":
				MissionWork.I().haul_begin(s["label"])
			if String(s.get("work", "")) == "kamp":   # keşif seferi: kampın kendi işleri (dal, ateş, çadır, av, yemek, gece)
				target_marker = LazyFx.g("Kamp").I().sefer_basla(c, String(m.get("id", "")))
			if String(s.get("work", "")) in ["sizma", "kulak"]:   # ANBU: gerçek köye sızma / klan toplantısını dinleme
				target_marker = LazyFx.g("AnbuGizli").I().adim_basla(c, m, s)
			if String(s.get("work", "")) == "hunt":
				MissionWork.I().hunt_begin(c, int(s["n"]), s["label"], String(s.get("prey", "")))
			if String(s.get("work", "")) == "lamp":
				var lv = Game.village(String(m.get("village", Progress.home())))
				var lout = c - _w([lv["x"], lv["y"]])
				lout.y = 0
				lout = lout.normalized()
				var lside = Vector3(lout.z, 0, -lout.x)
				for i in int(s["n"]):
					var sgn = 1.0 if i % 2 == 0 else -1.0
					var lq = MissionWork.I().clear_spot(c + lout * (3.0 + i * 7.0) + lside * 3.6 * sgn, 0.4, 0.4, 8.0)
					var arm = -lside * sgn
					MissionWork.I().make("lamp", lq, atan2(-arm.z, arm.x), i, s["label"], {"keep": true})
			if String(s.get("work", "")) == "tag":
				for i in int(s["n"]):
					var a2 = TAU * float(i) / float(s["n"]) + randf_range(-0.3, 0.3)
					var q2 = MissionWork.I().clear_spot(c + Vector3(cos(a2), 0, sin(a2)) * float(s.get("spread", 10)) * randf_range(0.6, 1.0), 1.6, 1.0, 16.0)
					MissionWork.I().make("crate", q2, randf() * TAU, i, s["label"], {"keep": true})
			for i in (int(s["n"]) if not s.has("work") else 0):
				var a = TAU * float(i) / float(s["n"]) + randf_range(-0.3, 0.3)
				var q = c + Vector3(cos(a), 0, sin(a)) * float(s.get("spread", 10)) * randf_range(0.6, 1.0)
				var sk = MissionWork.spot_class(String(s["label"]))
				if sk != "":
					# gerçek nesne: mühür taşı / sandık / parşömen kaidesi (yüzü merkeze dönük)
					var sq = open_ground(q, 15.0)
					var tc = c - sq
					MissionWork.I().make("spot", sq, atan2(tc.x, tc.z) if Vector2(tc.x, tc.z).length() > 0.5 else randf() * TAU, i, s["label"], {"style": sk, "keep": true})
				else:
					_quest_point(open_ground(q, 15.0), s["label"], i)
		"babysit":
			var kid = _ensure_npc({"at": s["at"], "npc": s["npc"]})
			kid.mode = "kid"
			kid.home = kid.global_position
			MissionWork.I().kid_begin(kid)
			st["t"] = 0.0
			st["lost"] = 0.0
			target_marker = kid.global_position
			target_name = kid.display
		"cat":
			var c = LazyFx.g("CatNPC").new()
			root.add_child(c)
			var at = _inside(s.get("village", Progress.home()), 0.2, 0.8)
			c.global_position = open_ground(_w(at))
			step_nodes.append(c)
			st["cat"] = c
			target_marker = c.global_position
			target_name = "$missions_mikan_cat$"
		"boss":
			# köy merkezine (kage binasının içine / yerin altına) değil: köyün dışında açık arazi, yer kayda yazılır
			if not s.has("at"):
				s["at"] = _spot(s["near"], 250, 600)
			var c = open_ground(_w(s["at"]), 40.0)
			var b = Boss.new()
			b.setup(Boss.make(s["boss"]))
			root.add_child(b)
			b.global_position = c
			b.home = c
			step_nodes.append(b)
			target_marker = c


func _next_step() -> void:
	var m = active()
	if m.is_empty():
		return
	Sfx.play("levelup", null, 1.6, 0.35)
	m["step"] = int(m["step"]) + 1
	if int(m["step"]) >= m["steps"].size():
		complete()
	else:
		_begin_step()
		Game.save_soon()


# ------------------------------------------------------------------ yardımcılar
func _ensure_npc(s: Dictionary) -> QuestNPC:
	var spec: Dictionary = s.get("npc", {})
	var id: String = s.get("npc_id", spec.get("id", ""))
	if npcs.has(id) and is_instance_valid(npcs[id]) and not npcs[id].dead:
		return npcs[id]
	if spec.is_empty():   # kayıt yüklenince: kişi önceki adımda tanıtılmıştı, adı / görünüşü / yeri oradan (yoksa yanında adsız biri doğuyordu)
		for o in active().get("steps", []):
			if String(o.get("npc", {}).get("id", "")) == id:
				spec = o["npc"]
				if not s.has("at") and o.has("at"):
					s["at"] = o["at"]
				break
	if spec.is_empty():
		spec = _npc(id, id.capitalize())
	var at = s.get("at", [Game.to_map(Game.player.global_position).x + 6, Game.to_map(Game.player.global_position).y])
	return _make_npc(spec, _w(at))


## Binaların üstüne/içine düşmeyen açık zemin noktası: p'den başlayıp dışa sarmal arar (çatı = zemin yüksekliği araziden çok yüksek)
static var _og_q: PhysicsShapeQueryParameters3D = _make_og_q()


static func _make_og_q() -> PhysicsShapeQueryParameters3D:
	var sq = PhysicsShapeQueryParameters3D.new()
	var sph = SphereShape3D.new()
	sph.radius = 0.6
	sq.shape = sph
	sq.collision_mask = 1
	return sq


## avoid: [[harita merkezi Vector2, yarıçap], ...] — bu dairelere düşen noktalar dolu sayılır (arena / akademi sahası düz ve boş olduğu için seçiliyordu)
## Görev noktası / eşyası uzakta kurulurken oradaki kayalar, kayalık sütunlar henüz yüklenmemiş olur (çarpışma yok):
## open_ground boş sanıp kayanın içine koyuyordu (Kiri devriye noktası, Kayıp Kunai). Oyuncu 110 m'ye girince (bölge yüklü)
## nokta ve eşyalar bir kez daha denetlenir; dolu yerdekiler en yakın açık zemine taşınır.
func _resettle(s: Dictionary, pl: Node3D) -> void:
	if s.get("_settled", false) or not s.has("at") or pl == null:
		return
	var c: Vector3 = _w(s["at"])
	var uzak := Vector2(pl.global_position.x - c.x, pl.global_position.z - c.z).length()
	if uzak > 110.0 or (s.get("_settled1", false) and uzak > 45.0):
		return
	s["_settled1"] = true
	s["_settled"] = uzak <= 45.0   # büyük kayaların çarpışması yaklaşınca yüklenir: 45 m'de bir kez daha bakılır
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	if space == null:
		return
	if String(s.get("kind", "")) in ["goto", "collect"] and Lang.src(String(s.get("name", ""))) != "Kage Kulesi" and not _og_ok(c, space):
		var q := open_ground(c, 20.0)
		var mq = Game.to_map(q)
		s["at"] = [mq.x, mq.y]
		if String(s.get("kind", "")) == "goto":
			target_marker = q
	for n in step_nodes:
		if is_instance_valid(n) and (n is Pickup or (n is Node3D and n.has_meta("it"))):   # toplanacak eşya / iş nesnesi
			var np: Vector3 = (n as Node3D).global_position
			if not _og_ok(np, space):
				var q2 := open_ground(np, 12.0)
				if not _og_ok(q2, space):   # geniş kayanın ortası: kenarına kadar ara
					q2 = open_ground(np, 60.0)
				(n as Node3D).global_position = q2 + (Vector3.UP * (np.y - Game.ground_height(np.x, np.z)) if n is Pickup else Vector3.ZERO)
				if n.has_meta("it"):
					n.get_meta("it")["pos"] = q2 + Vector3.UP * 0.2


## Görev kişisi uzakta kurulurken binalar yüklü değildi: oyuncu yaklaşınca duvarın / binanın içinde kalan kişi en yakın açık zemine
## çıkar (Discord 2026-12-21: kedi görevi teslim edilemiyordu). Saniyede bir bakılır; iş başındaki ve yürüyen kişiye dokunulmaz.
func _unstick_npc(n: Node3D, s: Dictionary, pl: Node3D) -> void:
	if Game.now() < float(st.get("unstick_t", 0.0)):
		return
	st["unstick_t"] = Game.now() + 1.0
	if n.has_meta("lair_in") or n.has_meta("was_busy") or String(n.get("mode")) in ["follow", "escort", "march", "leave"]:
		return
	if n.global_position.distance_to(pl.global_position) > 90.0 or Game.world == null or (Interiors.inst and Interiors.inst.inside != ""):
		return
	if _og_ok(n.global_position, Game.world.get_world_3d().direct_space_state):
		return
	var q := open_ground(n.global_position, 25.0)
	if q.distance_to(n.global_position) < 0.5:
		return
	n.global_position = q
	n.set("home", q)
	if s.has("at"):
		var mq = Game.to_map(q)
		s["at"] = [mq.x, mq.y]


static func open_ground(p: Vector3, max_r := 60.0, avoid := []) -> Vector3:
	p = Game.out_of_wall(p)
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	# halka halka sık arama: her 1.5 m'de 12 yön (eskiden 12 m'de toplam 9 nokta vardı; dev ağaç gövdesi / sık binalar
	# hepsini kapatınca İÇERİDEKİ ilk nokta dönüyordu -> eşyalar ağacın/binanın içine düşüyordu). Bulunamazsa menzil 3 katına kadar büyür.
	var r = 0.0
	var lim = max_r * 3.0
	while r <= lim:
		var n = 1 if r == 0.0 else 12
		var off = randf() * TAU
		for i in n:
			var a = off + TAU * i / n
			var q = p + Vector3(cos(a) * r, 0, sin(a) * r)
			if _og_ok(q, space) and not _in_avoid(q, avoid):
				q.y = Game.ground_height(q.x, q.z)
				return q
		r += 1.5
	p.y = Game.ground_height(p.x, p.z)
	return p


## Tören / sahne alanı (düğün, klan töreni, festival, düello, okul ziyareti — 2026-12-07 kullanıcı: düğün Hokage kayalığına
## kurulmuştu, harita değişince eski yer seçimi kayaya / binaya / suya düşüyordu): alanın TAMAMI (yarı genişlik half) denetlenir —
## düz (yükseklik farkı <= 1.2 m), her ızgara noktası açık zemin (bina / çatı / duvar / kaya / ağaç gövdesi yok), su yok.
## Yükseklik farkı döner (engel / su varsa INF).
## dal > 0: alanın çevresinde bu kadar yakında ağaç gövdesi / duvar olan yer 2 puan kötüleşir (dallar düğün sahnesinin üstüne giriyordu, 2026-12-23)
static func site_score(q: Vector3, half := 12.0, dal := 0.0) -> float:
	var lo := 1e9
	var agac := 0.0
	var hi := -1e9
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	var n := 3
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var x: float = q.x + half * float(ix) / n
			var z: float = q.z + half * float(iz) / n
			var h = Game.ground_height(x, z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			if hi - lo > 3.0:
				return INF
			if Game.water_level(x, z, h) > h - 0.05:
				return INF
			if not _og_ok(Vector3(x, h, z), space):
				return INF
	if dal > 0.0 and space != null:   # alanın çevresinde (dal metre) gövde / duvar var mı: tek kutu sorgusu, bütün haritanın ağaçlarını görür
		var kutu := BoxShape3D.new()
		kutu.size = Vector3((half + dal) * 2.0, 1.0, (half + dal) * 2.0)
		var qk := PhysicsShapeQueryParameters3D.new()
		qk.shape = kutu
		qk.collision_mask = 1
		qk.transform = Transform3D(Basis.IDENTITY, Vector3(q.x, hi + 4.0, q.z))
		for c in space.intersect_shape(qk, 8):
			if not (c["collider"] is CharacterBody3D):
				agac = 2.0
				break
	return hi - lo + agac


## base çevresinde halka halka ilk düz, boş alan; yoksa (Ame gölü gibi) max_r içinde en düz boş alan
static func ceremony_site(base: Vector3, half := 12.0, max_r := 600.0) -> Vector3:
	var r := 0.0
	var best := Vector3.INF
	var best_s := INF
	var duz_r := -1.0
	while r <= max_r:
		var n := 1 if r == 0.0 else clampi(int(r / 9.0), 14, 40)
		for i in n:
			var a := TAU * float(i) / float(n)
			var q = open_ground(base + Vector3(cos(a) * r, 0, sin(a) * r), 6.0)
			if q.distance_to(base) > r + 12.0:
				continue
			if SiteFit.rock_hit(Game.to_map(q), half):
				continue   # uzaktan seçilirken kaya henüz yüklü değil: veriden bakılır
			var sc := site_score(q, half, 5.0)
			if sc <= 1.2:
				return q
			if sc < best_s:
				best_s = sc
				best = q
				if sc <= 3.2 and duz_r < 0.0:
					duz_r = r
		if duz_r >= 0.0 and r > duz_r + 84.0:
			return best   # dalsız düz yer yakında yok: düz ama ağaca yakın olan (arama uzayıp oyunu bekletmesin)
		r += 12.0
	return best if best != Vector3.INF else open_ground(base, 60.0)


static func _in_avoid(q: Vector3, avoid: Array) -> bool:
	for av in avoid:
		if Vector2(q.x, -q.z).distance_to(av[0]) < float(av[1]):
			return true
	return false


## Bu nokta boş zemin mi: köy suru, ağaç gövdesi/kökü, bina/çatı/kaya (ışın + gövde boyu çakışma)
static func _og_ok(q: Vector3, space) -> bool:
	var gh = Game.ground_height(q.x, q.z)
	if _bulutta(q.x, q.z) or Game.islak(q.x, q.z):   # göl / nehir: görev kampı suyun dibine kuruluyordu (2026-12-31 gewdf.png)
		return false
	if Game.in_village_wall(q.x, q.z):  # Suna/Kiri kayalık suru: içine/üstüne görev noktası düşmesin
		return false
	if Game.world and Game.world.vegetation and Game.world.vegetation.trunk_near(q.x, q.z, 2.5):
		return false   # ağaç gövdesinin içine görev / düşman / NPC / eşya konmasın
	if load("res://scripts/world/parsel.gd").engel(q.x, q.z):
		return false   # harita verisindeki ağaç kökü / kaya / ev (yüklü olmasa da)
	for o in [Vector2(3, 0), Vector2(0, 3)]:   # dik yamaç / tepe kenarı: görev noktası ve eşya düz yere konur
		if absf(Game.terrain_height(q.x + o.x, q.z + o.y) - Game.terrain_height(q.x - o.x, q.z - o.y)) > 4.5:
			return false
	if space == null:
		return true
	# yukarıdan aşağı ışın: zeminden yüksek bir şeye çarparsa (bina, çatı, duvar) burası dolu
	var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, gh + 260.0, q.z), Vector3(q.x, gh - 1.0, q.z), 1))   # 260: 60 m'den yüksek kayanın içi açık sanılıyordu (odunlar dağın içinde, 2026-12-31 oyuncu)
	# üstte 25 m'ye kadar bir şey varsa dolu (bina, kubbe ev, çatı, kaya); içi boş binalarda gövde testi
	# çakışma bulamaz, o yüzden yüksek kubbe çatılar (Suna 12-18 m) da dolu sayılır
	# (2026-11-16: sınır 25 m idi -> Kazekage kubbesi / Mizukage binası (38 m) gibi yüksek, içi boş kabukların içi "açık
	# zemin" sayılıyordu: görev noktası / doğuş / oyuncu kabuğun içine düşüyordu. Işının başladığı 60 m'ye dek her şey dolu.)
	if not hit.is_empty() and float(hit["position"].y) > gh + 1.0:
		return false
	# içeriden yukarı ışın: tek yüzlü kabuk binalar (Kazekage / Mizukage, pişmiş köy gövdesi) yukarıdan inen ışına görünmez,
	# içerisi "açık" sanılıyordu (köy merkezi Suna'da 2 m, Kiri'de 38 m tavanın altı). Üstü 60 m içinde kapalıysa dolu.
	var up = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, gh + 0.6, q.z), Vector3(q.x, gh + 260.0, q.z), 1))
	if not up.is_empty() and not (up["collider"] is CharacterBody3D):
		return false
	if up.is_empty() and _in_mountain(q, gh, space):
		return false
	# gövde boyunda çakışma (yandan değen kaya/duvar/ağaç gövdesi, ışının ıskaladığı içbükey kaya)
	if _og_q == null:   # statik ilk değer bazı açılışlarda henüz kurulmamış oluyordu (binlerce hata, zemin araması hep başarısız)
		_og_q = _make_og_q()
	for hy in [0.7, 1.5]:
		_og_q.transform = Transform3D(Basis.IDENTITY, Vector3(q.x, gh + hy, q.z))
		for h in space.intersect_shape(_og_q, 4):
			if not (h["collider"] is CharacterBody3D):   # oyuncu/NPC'nin yanı "dolu" sayılmaz
				return false
	return true


## 60 m'den yüksek kaya dağının içi (Iwa'nın 240-460 m'lik dağları): yukarıdaki iki ışın kabuğa yetişmiyor, dağın içi "açık zemin"
## sayılıyordu. Tepesi kapalı ve yanların çoğu da aynı gövdeyle çevriliyse içeridedir (köprü / kemer / çıkıntı altı sayılmaz).
static func _in_mountain(q: Vector3, gh: float, space, need := 6) -> bool:
	var up = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, gh + 60.0, q.z), Vector3(q.x, gh + 700.0, q.z), 1))
	if up.is_empty() or up["collider"] is CharacterBody3D:
		return false
	var o := Vector3(q.x, gh + 1.0, q.z)
	var n := 0
	for i in 8:
		var rq := PhysicsRayQueryParameters3D.create(o, o + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * 260.0, 1)
		var h = space.intersect_ray(rq)
		var skip: Array[RID] = []
		while not h.is_empty() and h["collider"] is CharacterBody3D and skip.size() < 8:   # yanda duran kişi kayayı gizlemesin
			skip.append(h["rid"])
			rq.exclude = skip
			h = space.intersect_ray(rq)
		if not h.is_empty() and h["collider"] == up["collider"]:
			n += 1
	return n >= need


## Oyuncu yerde ve kaya dağının içinde, sekiz yanı da aynı kayayla kapalı mı (oda / mağara / çatı sayılmaz)
static func sealed_in_rock(p: Vector3) -> bool:
	if Game.world == null or not Game.world.is_inside_tree() or (Interiors.inst and Interiors.inst.inside != ""):
		return false
	var gh: float = Game.ground_height(p.x, p.z)
	return absf(p.y - gh) < 4.0 and _in_mountain(p, gh, Game.world.get_world_3d().direct_space_state, 8)


func _make_npc(spec: Dictionary, pos: Vector3) -> QuestNPC:
	var npc = QuestNPC.new()
	var lk = {}
	for k in spec.get("look", {}):
		var v = spec["look"][k]
		lk[k] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
	npc.look = lk
	npc.display = spec.get("name", "$misc_villager$")
	npc.team = "neutral"
	npc.quest_tag = spec.get("id", "")
	get_tree().current_scene.add_child(npc)
	pos = open_ground(pos)
	npc.global_position = pos
	npc.home = pos
	npcs[npc.quest_tag] = npc
	pickups.append(npc)
	return npc


## Görev düşmanları 1v1 ağırlıklı: n kişilik grup yerine n'nin gücünü toplayan TEK ninja doğar
## (çok kişilik grup yalnız gizlilik nöbetçilerinde: solo=false)
## Rütbeye göre düşman (B ve üstü): kanonda B rütbe chūnin, A jōnin, S kage seviyesi rakip ister. Eskiden görev rütbesi düşmanı
## hiç etkilemiyordu (B rütbe haydut = 70 can, seviye 2) ve gruplar tek düşmana indirgeniyordu: "bir haydut çıktı, tek attım".
## Seviye rütbeden; can/güç NPC eğrisinden (Stats.ninja_hp, missions güç eğrisi 1.3 + lv x 0.035). En az B 3, A 4, S 5 düşman.
const RANK_LV := {"B": 55, "A": 95, "S": 150}   # 2026-11-10 yeni güç sistemi (Kage 200, jōnin 90): "S rank bile çok basit" -> B chūnin, A jōnin, S Kage yolunun dengi
const C_LV := 28   # C-rank: genin/chūnin arası rakip (eskiden ölçeksizdi)
const RANK_MIN_N := {"B": 3, "A": 3, "S": 4}
const RANK_MAX_N := {"B": 4, "A": 4, "S": 5}   # 8 kişilik S grupları 7 sn'de öldürüyordu


func _mission_rank() -> String:
	return String(active().get("rank", "C")) if not active().is_empty() else "C"


func _rank_scale(a: Dictionary, rank: String) -> void:
	if not RANK_LV.has(rank) and rank != "C":
		return
	var base = int(RANK_LV[rank]) if RANK_LV.has(rank) else C_LV
	var lv = base + randi_range(-base / 12, base / 12)
	var kf = 0.75 if String(a.get("kind", "")) == "bandit" else 1.0   # haydut ninjadan biraz zayıf
	a["level"] = maxi(int(a.get("level", 1)), lv)
	a["hp"] = maxf(float(a.get("hp", 70.0)), (180.0 + lv * 18.0) * kf)   # Enemy.setup ayrıca x(0.75 + lv x 0.004)
	a["power"] = maxf(float(a.get("power", 1.0)), LazyFx.g("Stats").npc_power(lv) * kf * 0.85)
	a["npc_curve"] = true   # grup üyesi: birlikte vurdukları için %15 hafif (boss değil)
	a["guard"] = maxf(float(a.get("guard", 0.15)), 0.3)
	a["sub"] = maxf(float(a.get("sub", 0.0)), 0.2)
	a["xp"] = int(float(a.get("xp", 20)) * (1.0 + lv * 0.05))
	a["ryo"] = int(float(a.get("ryo", 10)) * (1.0 + lv * 0.05))


func _spawn(kind: String, at: Vector3, n: int, spread: float, nm := "", solo := true, uniform := "") -> Array:
	if kind == "samurai":
		kind = "rogue"   # görevlerde samuray yok: karşına çıkan ninjadır
	var out = []
	var rk = _mission_rank()
	if RANK_LV.has(rk):
		solo = false   # B+ görevler gerçek grup
		n = clampi(n, int(RANK_MIN_N[rk]), int(RANK_MAX_N[rk]))
	var cnt = n
	if solo and n > 1:
		cnt = 1
	if not kind in ["bandit", "genin_rival", "wolf", "bear", "boar", "animal"]:   # zayıflar (haydut, genin) kalabalık gelebilir
		cnt = mini(cnt, Combat.foe_count(cnt))   # ninja grubu takımın kadar (yalnızken 1); eksik kalan güç tek tek düşmana biner
	for i in cnt:
		var e = Enemy.new()
		var a = Enemy.archetype(kind, i)
		if not kind in ["wolf", "bear", "boar", "animal"]:
			Enemy.arm(a)
		a["respawn"] = false
		if nm != "":
			a["name"] = nm
		if uniform != "":   # köyün görevlisi (korucu...): kaçak kıyafeti değil o yerin köy üniforması
			a["look"] = _uniform(a["look"], uniform)
			a["no_clan"] = true
		if cnt < n:
			Enemy.toughen(a, ceili(float(n) / cnt), String(active().get("rank", "C")) if not active().is_empty() else "C")
		_rank_scale(a, rk)
		e.setup(a)
		e.set_meta("mission", true)
		e.set_meta("q", _key())
		get_tree().current_scene.add_child(e)
		# kaya/duvar/ev içinde doğmasın (öldürülemeyen düşman görevi kilitliyordu)
		var p = open_ground(at + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * spread, 30.0)
		e.global_position = p
		e.home = p
		e.wander_to = p
		step_nodes.append(e)
		out.append(e)
	return out


func _spawn_boss(b: Dictionary, kind: String, at: Vector3) -> Enemy:
	var e = Enemy.new()
	if b.has("aka"):   # Akatsuki üyesi: o an yaşayan gerçek üye (görev alındıktan sonra ölen varsa yerine geçen)
		b["person"] = Orgs.aka_kisi(String(b["aka"]))
	var wp = WorldPeople.get_p(String(b.get("person", "")))
	if not wp.is_empty() and (not b.get("dostca", false) or WorldPeople.alive(wp)):
		# dünyadan gerçek biri (dinamik pano): kendi Güç'ü, klanı, gözü, jutsuları
		var pa = WorldPeople.arch_of(wp)
		pa["respawn"] = false
		e.setup(pa)
		e.set_meta("mission", true)
		e.set_meta("q", _key())
		e.set_meta("flee", b.get("flee", false))
		e.set_meta("boss_q", true)
		if b.get("dostca", false):   # onurlu düello (Kage adaylığı): gerçek kişi ölmez, dibe inince pes eder; oyuncuyu da öldürmez
			e.set_meta("spare", true)
			e.set_meta("duel_rival", true)
		get_tree().current_scene.add_child(e)
		var pp = open_ground(at, 30.0)
		e.global_position = pp
		e.home = pp
		step_nodes.append(e)
		# kanon: Akatsuki üyeleri ikili gezer — avlanan üyenin ortağı (hayattaysa ve sen değilsen) yanındadır
		# (2026-12-16 Discord: peşlerine düşünce hep tek başına çıkıyorlardı)
		if WorldAkatsuki.is_member(wp):
			var mid := WorldAkatsuki.partner_of(String(wp["id"]))
			if WorldAkatsuki._ok(mid):
				var ma = WorldPeople.arch_of(WorldPeople.get_p(mid))
				ma["respawn"] = false
				var m2 = Enemy.new()
				m2.setup(ma)
				m2.set_meta("mission", true)
				m2.set_meta("q", _key())
				m2.set_meta("akatsuki", String(WorldPeople.get_p(mid).get("name", "")))
				get_tree().current_scene.add_child(m2)
				var mp = open_ground(pp + Vector3(randf_range(-4, 4), 0, randf_range(3, 6)), 20.0)
				m2.global_position = mp
				m2.home = mp
				step_nodes.append(m2)
		return e
	if kind == "samurai":
		kind = "rogue"
	var a = Enemy.archetype(kind, 0)
	a["respawn"] = false
	a["name"] = b.get("name", a["name"])
	# görev verisindeki can/güç, oyuncu yakın dövüşü güçlüyken yazılmıştı: denge sonrası ~8-12 kombo / ölümcül ama ani değil
	a["hp"] = float(b.get("hp", 600.0)) * 0.42
	a["level"] = int(b.get("level", 20))
	a["power"] = float(b.get("power", 2.0)) * 0.85
	a["guard"] = 0.35
	a["sub"] = 0.3
	Enemy.arm(a)
	var rk = _mission_rank()
	if RANK_LV.has(rk):   # B+ boss: rütbesinin adamlarından belirgin güçlü (taban)
		var blv = int(round(int(RANK_LV[rk]) * 1.12))   # boss: grubunun %12 üstü
		a["level"] = maxi(int(a["level"]), blv)
		a["hp"] = maxf(float(a["hp"]), (180.0 + blv * 18.0) * 2.5)
		a["power"] = maxf(float(a["power"]), LazyFx.g("Stats").npc_power(blv) * 1.15)
		a["npc_curve"] = true
	a["xp"] = int(b.get("level", 20)) * 25
	a["ryo"] = int(b.get("level", 20)) * 20
	if b.has("look"):
		a["look"] = b["look"]
	# tarz + rütbeye göre dövüş ustalığı: her boss farklı dövüşür (aynı görev hep aynı tarz)
	var mr = String(active().get("rank", "B"))
	LazyFx.g("BossStyles").dress(a, String(b.get("rank", mr)), hash(String(a["name"]) + String(active().get("title", ""))), String(b.get("style", "")))
	if b.has("jutsu"):   # kendi teknikleri olan patron (yılan yolunun ustası)
		a["jutsu"] = (b["jutsu"] as Array).duplicate()
		a["no_clan"] = true   # kendi kimliği var: rastgele klan zarı adını, saçını, tekniğini değiştirmesin
		a.erase("auto_jutsu")
	e.setup(a)
	if b.has("soyun"):
		e.set_meta("soyun", int(b["soyun"]))   # canı azalınca deri değiştirip toparlanır (LegendPaths._usta_tick)
	if b.has("contract"):
		e.set_meta("contract", b["contract"])
		e.set_meta("contract_tier", int(b.get("contract_tier", 1)))
	e.set_meta("mission", true)
	e.set_meta("q", _key())
	e.set_meta("flee", b.get("flee", false))
	e.set_meta("boss_q", true)
	get_tree().current_scene.add_child(e)
	var p = open_ground(at, 30.0)
	e.global_position = p
	e.home = p
	step_nodes.append(e)
	return e


## İki nokta arası zeminde yürünebilir yol noktaları
func _path(a: Vector3, b: Vector3, step: float) -> Array:
	# kayalık surlu köy (Suna, Kiri): içeriden dışarı (ya da tersi) giden rota surun geçidinden geçer. Düz çizgi kaya duvarına
	# dayanıyordu: eskort duvarın dibinde %4'te kalıyordu (Discord 2026-12-06, AYAYAYA.png)
	var wps: Array = Game.wall_waypoints(a, b)
	if not wps.is_empty():
		var all := []
		var pts := [a] + wps + [b]
		for k in pts.size() - 1:
			var seg: Array = _path_leg(pts[k], pts[k + 1], step)
			if k > 0:
				seg.pop_front()
			all.append_array(seg)
		return all
	return _path_leg(a, b, step)


func _path_leg(a: Vector3, b: Vector3, step: float) -> Array:
	var out = []
	var d = a.distance_to(b)
	var n = maxi(2, int(d / step))
	var side = (b - a).cross(Vector3.UP).normalized()
	var ph = randf() * TAU
	for i in n + 1:
		var t = float(i) / n
		var p = a.lerp(b, t) + side * sin(t * 9.0 + ph) * minf(6.0, d * 0.02) * (1.0 - absf(t * 2.0 - 1.0))
		# iz ağaç gövdesinin içine düşmesin: yana kaydır (dev orman ağaçları)
		var veg = Game.world.vegetation if Game.world else null
		if veg:
			for o in [0.0, 4.0, -4.0, 8.0, -8.0, 12.0, -12.0]:
				var q = p + side * o
				if not veg.trunk_near(q.x, q.z, 1.0):
					p = q
					break
		p.y = Game.ground_height(p.x, p.z)
		out.append(p)
	return out


## Eskort rotası: kişinin durduğu yerden hedefe. Düz hat açıksa eskisi gibi; dağ / kaya / sur kesiyorsa çevresinden dolaşan yol
## aranır (_tick_escort kare kare yürütür, bu sırada kişi bekler). Hedef dağın içindeyse önce açık zemine alınır.
func _escort_route(s: Dictionary, npc: Fighter) -> void:   # npc: eskort kişisi ya da izlenen şüpheli (path / path_i / reroute / nav)
	var a: Vector3 = npc.global_position
	var b := open_ground(_w(s["to"]), 120.0)
	_escort_to(s, b)
	var p := _path(a, b, 30.0)
	# yol noktası bina / kaya içine düşmesin (son nokta yapının içindeyken eskort %97'de kalıyordu)
	for pi in range(1, p.size()):
		p[pi] = open_ground(p[pi], 12.0)
	st["rt_base"] = 0.0
	st.erase("rt")
	npc.reroute = false
	npc.path = p
	npc.path_i = 0
	st["rt_i"] = 0
	if WalkRoute.path_blocked(p):
		st["rt"] = WalkRoute.find(a, b)


## Eskortun hedefi kayınca aynı yerdeki sonraki adımlar da kayar (karşı elçi, teslim yeri)
func _escort_to(s: Dictionary, b: Vector3) -> void:
	var c0 := Vector2(float(s["to"][0]), float(s["to"][1]))
	var c1: Vector2 = Game.to_map(b)
	if c0.distance_to(c1) < 1.0:
		return
	s["to"] = [c1.x, c1.y]
	var steps: Array = active().get("steps", [])
	for i in range(int(active().get("step", 0)) + 1, steps.size()):
		var at = steps[i].get("at")
		if at is Array and at.size() == 2 and Vector2(float(at[0]), float(at[1])).distance_to(c0) < 60.0:
			steps[i]["at"] = [float(at[0]) + c1.x - c0.x, float(at[1]) + c1.y - c0.y]


## Yol aranıyorsa ilerletir (true = kişi beklesin). Yürürken önündeki parçalar yeniden denetlenir: uzaktaki kaya rota çizilirken
## henüz yüklenmemiş olabilir; kapalıysa ya da kişi takıldıysa bulunduğu yerden yeni yol aranır.
func _escort_route_tick(s: Dictionary, npc: Fighter) -> bool:
	if st.has("rt"):
		var rt: WalkRoute = st["rt"]
		if not rt.step(3000):
			return true
		st.erase("rt")
		if rt.path.size() > 1:
			var frac := _escort_frac(npc)
			if frac <= 0.0 and rt.reached:
				_escort_shorten(s, rt.path)
			npc.path = rt.path
			npc.path_i = 1
			st["rt_base"] = frac
			st["rt_i"] = 1
			if not rt.reached:
				_escort_to(s, rt.path[-1])   # hedefe yürünerek varılamıyor: ulaşılan en yakın yer hedef olur
		LazyFx.g("NpcNav").reset(npc)
		return false
	var look: bool = npc.path_i != int(st.get("rt_i", 0)) and npc.path_i < npc.path.size()
	if look:
		st["rt_i"] = npc.path_i
	if npc.reroute or (look and (WalkRoute.blocked(npc.global_position, npc.path[npc.path_i]) or WalkRoute.path_blocked(npc.path, npc.path_i + 1, npc.path_i + 2))):
		npc.reroute = false
		st["rt"] = WalkRoute.find(npc.global_position, _w(s["to"]))
		return true
	return false


## Dağ halkasının / köyün öbür yanına düşen hedef 600 m'lik yolu 3 km'ye çıkarmasın: yer adı olmayan hedef, dolaşan yolun üstünde
## ilk düşünülen uzunluktaki noktaya alınır (gerçek yerler — mezra, han — yerinde kalır).
func _escort_shorten(s: Dictionary, p: Array) -> void:
	var direct: float = p[0].distance_to(p[-1])
	var total := 0.0
	for i in range(1, p.size()):
		total += p[i - 1].distance_to(p[i])
	if total < direct * 1.6 + 150.0:
		return
	var m: Vector2 = Game.to_map(p[-1])
	for q in Game.pois:
		if m.distance_to(Vector2(float(q["x"]), float(q["y"]))) < 60.0:
			return
	var l := 0.0
	for i in range(1, p.size() - 1):
		l += p[i - 1].distance_to(p[i])
		if l >= maxf(direct, 250.0) and _poi_outside(Game.to_map(p[i])):
			p.resize(i + 1)
			_escort_to(s, p[i])
			return


## Yolun alınan oranı; yol yeniden çizilince geriye düşmez
func _escort_frac(npc: Fighter) -> float:
	var base := float(st.get("rt_base", 0.0))
	return base + (1.0 - base) * float(npc.path_i) / float(maxi(1, npc.path.size()))


## İz sürme hattı (ayak izleri + Ninken): düz hat dağın / yapının içinden geçiyorsa eskortla aynı yol araması çevresinden dolaştırır
func _track_route(s: Dictionary) -> void:
	var a := open_ground(_w(s["from"]), 40.0)
	var b := open_ground(_w(s["to"]), 120.0)
	_escort_to(s, b)
	st["prints"] = _path(a, b, 7.0)
	st["idx"] = 0
	st["shown"] = 0
	st["chk"] = 1    # buraya kadarki izler denetlendi
	st["rt_n"] = 0
	if WalkRoute.path_blocked(st["prints"]):
		_track_find(s, 1)


## İzleri keep'te keser, oradan hedefe yeni yol arar
func _track_find(s: Dictionary, keep: int) -> void:
	var prints: Array = st["prints"]
	st["rt_old"] = prints.slice(keep)
	st["rt_n"] = int(st["rt_n"]) + 1
	prints.resize(keep)   # aynı dizi: Ninken de bunu izliyor
	st["rt"] = WalkRoute.find(prints[-1], _w(s["to"]))


## Arama sürüyorsa ilerletir (true = hat henüz tamam değil). Uzaktaki kaya hat çizilirken yüklenmemiş olabilir: önündeki izler
## gösterilmeden önce yeniden denetlenir.
func _track_route_tick(s: Dictionary) -> bool:
	var prints: Array = st["prints"]
	if st.has("rt"):
		var rt: WalkRoute = st["rt"]
		if not rt.step(3000):
			return true
		st.erase("rt")
		if rt.path.size() > 1:
			if prints.size() == 1 and rt.reached:
				_escort_shorten(s, rt.path)
			for i in range(1, rt.path.size()):
				var n := maxi(1, ceili(rt.path[i - 1].distance_to(rt.path[i]) / 7.0))
				for k in range(1, n + 1):
					var q: Vector3 = rt.path[i - 1].lerp(rt.path[i], float(k) / n)
					q.y = Game.ground_height(q.x, q.z)
					prints.append(q)
			if not rt.reached:
				_escort_to(s, prints[-1])
		else:
			prints.append_array(st["rt_old"])
		st.erase("rt_old")
	while int(st["chk"]) < mini(int(st["idx"]) + 22, prints.size()):
		var c := int(st["chk"])
		if int(st["rt_n"]) < 8 and WalkRoute.blocked(prints[c - 1], prints[c]):
			_track_find(s, c)
			return true
		st["chk"] = c + 1
	return false


## Basit haydut kampı: çadırlar, kamp ateşi, sandıklar, kazık çit
## Kill adımının düşmanları: 1v1 ağırlıklı (boss varsa yalnız o, adamlarının gücü ona eklenir)
func _spawn_kill(s: Dictionary, c: Vector3) -> Array:
	var n = int(s.get("n0", s["n"]))
	var boss: Dictionary = s.get("boss", {})
	var es = []
	if not boss.is_empty():
		var b2 = boss.duplicate()
		b2["hp"] = float(b2.get("hp", 600.0)) * (1.0 + 0.12 * maxi(0, n - 1))
		b2["power"] = float(b2.get("power", 2.0)) * (1.0 + 0.03 * maxi(0, n - 1))
		es.append(_spawn_boss(b2, s["enemy"], c))
		if RANK_LV.has(_mission_rank()) and n > 1:   # B+: boss adamlarıyla gelir (eskiden "3 baskıncı ve örgüt üyesi" yalnız üyeydi)
			var mrk = _mission_rank()
			es.append_array(_spawn(s["enemy"], c, clampi(n - 1, 2, int(RANK_MAX_N[mrk]) - 1), 14.0, s.get("ename", ""), false, String(s.get("uniform", ""))))
	else:
		es = _spawn(s["enemy"], c, n, 14.0, s.get("ename", ""), true, String(s.get("uniform", "")))
	s["n"] = es.size()
	return es


const INLER := ["cave", "lab", "yuva"]   # düşmanı içeride bekleyen yerleşkeler


## Yerleşke türü: kim, ne iş yapıyor
func _lair_kind(s: Dictionary) -> String:
	if s.has("lair"):   # görev yuvanın türünü kendi söylüyor
		return String(s["lair"])
	var m = active()
	var txt = Lang.src(String(m.get("title", "")) + " " + String(m.get("brief", "")) + " " + String(s.get("text", ""))).to_lower()
	var e = String(s.get("enemy", ""))
	for w in ["deney", "laboratuvar", "kaçır", " in", "inini", "ses ninja", "zehir", "panzehir"]:
		if w in txt:
			return "lab"
	if e == "oto":
		return "lab"
	if e == "samurai" or "kale" in txt or "paralı" in txt:
		return "fort"
	if e in ["kiri", "kumo", "iwa", "suna", "konoha"]:
		return "outpost"
	if e == "bandit" or "haydut" in txt or "kervan" in txt:
		return "bandit"
	return "cave"


## Orman açıklığı: bitki örtüsünün "açıklık" gürültüsü düşükse ağaç çıkmaz (vegetation.gd ile aynı formül)
static func glade(x: float, z: float) -> bool:
	for o in [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -16)]:
		var cl = Game._wh_vn((x + o.x) / 260.0, (z + o.y) / 260.0, 11) * 0.6 + Game._wh_vn((x + o.x) / 130.0, (z + o.y) / 130.0, 12) * 0.4
		if cl > 0.3:
			return false
	return true


## Yoldan uzak (en az 70 m), köy dışında, karada, tercihen orman açıklığında bir nokta; bulunamazsa olduğu yer
## Dev ağaçlı özel ormanlar (Ölüm Ormanı, Nara ormanı): glade() yalnız sıradan ormanın gürültüsüne bakar, bunları görmez —
## in ağzı dev bir gövdenin içine düşüyordu (işaretçi ağacı gösteriyor, giriş yok, görev ilerlemiyordu)
static func in_special_forest(q: Vector3, pad := 40.0) -> bool:
	var m = Game.to_map(q)
	for l in Game.world_info.get("landmarks", []):
		if String(l.get("id", "")) in ["forest_death", "nara_forest"]:
			if Vector2(m.x - float(l["x"]), m.y - float(l["y"])).length() < float(l.get("r", 300)) + pad:
				return true
	return false


func _lair_site(c: Vector3, kind := "bandit") -> Vector3:
	var q0 = _lair_site_pick(c)
	if SiteFit.ready():   # yerleşkenin tüm ayak izi (kale 32x32) kayaya, mezraya, yola değmesin
		var h: float = {"fort": 17.0, "outpost": 16.0, "cave": 13.0, "lab": 13.0}.get(kind, 16.0)
		q0 = SiteFit.place(q0, Rect2(-h, -h, h * 2.0, h * 2.0), 0.0, 240.0, {"road": 20.0, "avoid": SiteFit.forests()})
	var mm = Game.to_map(q0)
	Roadside._add_clear(mm.x, mm.y, 24.0)   # in ağzının çevresinde ağaç çıkmasın
	return q0


## İnin / kampın kurulacağı yer uygun mu: gövdesi kayaya, ağaca, eve, suya, dik yamaca girmesin; kapısının önü (köye bakan yön,
## _lair_mouth) 12 m açık ve düz olsun. 2026-12-31 "Kurbağanın Gözü": yer rastgele seçiliyordu, kayanın önüne / içine düşebiliyordu
func _in_yeri(q: Vector3) -> bool:
	var space = Game.world.get_world_3d().direct_space_state if Game.world and Game.world.is_inside_tree() else null
	var hv = Game.village(String(active().get("village", Progress.home())))
	var yon := Vector3(0, 0, 1)
	if not hv.is_empty():
		yon = Game.from_map(Vector2(float(hv["x"]), float(hv["y"]))) - q
		yon.y = 0.0
		yon = yon.normalized() if yon.length() > 1.0 else Vector3(0, 0, 1)
	var yan := Vector3(yon.z, 0, -yon.x)
	var h0: float = Game.ground_height(q.x, q.z)
	for o in [Vector2(0, 0), Vector2(0, 4), Vector2(0, 8), Vector2(0, 12), Vector2(5, 0), Vector2(-5, 0), Vector2(3, 7), Vector2(-3, 7), Vector2(0, -5)]:
		var n: Vector3 = q + yan * o.x + yon * o.y
		var h: float = Game.ground_height(n.x, n.z)
		if absf(h - h0) > 2.6 or Game.water_level(n.x, n.z, h) > h - 0.05 or not _og_ok(n, space):
			return false
	return true


func _lair_site_pick(c: Vector3) -> Vector3:
	# özel ormanın içindeyse önce ormanın kenarının dışına (merkezden uzaklaşan yönde) taşı
	var m0 = Game.to_map(c)
	for l in Game.world_info.get("landmarks", []):
		if String(l.get("id", "")) in ["forest_death", "nara_forest"]:
			var lc = Vector2(float(l["x"]), float(l["y"]))
			var dv = m0 - lc
			if dv.length() < float(l.get("r", 300)) + 40.0:
				var dir = dv.normalized() if dv.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU)
				m0 = lc + dir * (float(l.get("r", 300)) + 60.0)
				c = Game.from_map(m0)
	var fallback = c
	var have_fb = Game.road_dist(c.x, c.z) > 70.0 and not in_special_forest(c)
	if have_fb and glade(c.x, c.z) and _in_yeri(c):
		return c
	var temiz_fb := false   # açıklık değil ama kurulabilir yer: hiç açıklık çıkmazsa bu (kayanın içi değil)
	for i in 240:
		var a = randf() * TAU
		var q = c + Vector3(cos(a), 0, sin(a)) * randf_range(40.0, 260.0 if i < 120 else 420.0)
		var m = Game.to_map(q)
		if Game.road_dist(q.x, q.z) < 70.0 or Game.terrain_height(m.x, -m.y) < 0.8 or Game.in_village_wall(m.x, -m.y) or in_special_forest(q):
			continue
		q.y = Game.ground_height(q.x, q.z)
		if _in_yeri(q):
			if glade(q.x, q.z):
				return q
			if not temiz_fb:
				fallback = q
				temiz_fb = true
				have_fb = true
		elif not have_fb:
			fallback = q
			have_fb = true
	return fallback


func _camp(c: Vector3, kind := "bandit") -> Node3D:
	match kind:
		"fort":
			return _lair_fort(c)
		"outpost":
			return _lair_outpost(c)
		"cave", "lab":
			return _lair_mouth(c, kind == "lab")
		"yuva":   # gizli örgütün yuvası: kaçak sığınağı modeli
			return _lair_mouth(c, false, "lair_yuva", "$missions_enter_hideout$")
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	# haydut kampı: ateş, çadırlar, çalıntı mal (kırsal takımın kampı, iklime göre); çevresinde aralıklı kazık siper
	_kirsal(root, "rural_camp", c, 0.0)
	for i in 14:
		if i % 7 == 0:
			continue
		var a = TAU * i / 14.0
		var p = Vector3(cos(a), 0, sin(a)) * 15.0
		p.y = Game.ground_height(c.x + p.x, c.z + p.z) - c.y - 0.6
		MissionWork.gv("gv_kazik_sur", root, p, PI * 0.5 - a)
	return root


## Kırsal takımdan yer (köycük, iskele, tapınak, han, kamp...): iklimin çeşidi varsa o; çarpışması ve ışığı kendi modelinden.
## y verilmezse tabanı zeminin ortalamasına oturur.
static func _kirsal(root: Node3D, ad: String, at: Vector3, yaw: float, y := NAN) -> void:
	var VB = load("res://scripts/world/villages_bl.gd")
	var nm := "rural:" + ad
	var bio := Game.biome_at(at.x, at.z)
	for e in (["col", "sicak", "kaya"] if bio in [3, 13] else (["kar"] if bio in [8, 15] else (["kaya"] if bio in [5, 9, 14] else []))):
		if ResourceLoader.exists("res://assets/world_bl/rural/%s_%s.glb" % [ad, e]):
			nm += "_" + String(e)
			break
	VB._prep(nm)
	var n: Node3D = VB._inst(nm)
	if n == null:
		return
	var bas := Basis(Vector3.UP, yaw)
	if is_nan(y):
		var bb: AABB = VB._aabb.get(nm, AABB())
		var ust := 0.0
		var alt := 1e9
		for q in [Vector2(0.15, 0.15), Vector2(0.85, 0.15), Vector2(0.15, 0.85), Vector2(0.85, 0.85), Vector2(0.5, 0.5)]:
			var w := at + bas * Vector3(bb.position.x + bb.size.x * q.x, 0.0, bb.position.z + bb.size.z * q.y)
			var hh := Game.ground_height(w.x, w.z)
			ust += hh * 0.2
			alt = minf(alt, hh)
		y = lerpf(alt, ust, 0.7) - 0.04
	var xf := Transform3D(bas, Vector3(at.x, y, at.z))
	root.add_child(n)
	n.global_transform = xf
	var body := StaticBody3D.new()
	root.add_child(body)
	for e in VB._col.get(nm, []):
		var cs := CollisionShape3D.new()
		cs.shape = e[0]
		body.add_child(cs)
		cs.global_transform = xf * (e[1] as Transform3D)
	var isik := []
	Lights.model(nm.get_slice(":", 1), xf, isik)
	if not isik.is_empty():
		var la := "gorev:%d" % n.get_instance_id()
		Lights.kaydet(la, isik)
		n.tree_exiting.connect(func(): Lights.sil(la), CONNECT_ONE_SHOT)


## Kale (samuray / paralı asker): kare ahşap çit, kapı, iki gözetleme kulesi, ortada salon, sancaklar
func _lair_fort(c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var gy = func(x: float, z: float) -> float: return Game.ground_height(c.x + x, c.z + z) - c.y
	var R = 16.0
	for side in 4:
		var rot = deg_to_rad(side * 90.0)
		for k in 17:
			var t = -R + k * 2.0
			if side == 0 and absf(t) < 3.0:
				continue   # kapı
			var p = Vector3(t, 0, R).rotated(Vector3.UP, rot)
			p.y = gy.call(p.x, p.z)
			MissionWork.gv("gv_kazik_sur", root, p, rot)
	for sx in [-1.0, 1.0]:
		MissionWork.gv("gv_gozetleme", root, Vector3(sx * 5.4, gy.call(sx * 5.4, R - 2.6), R - 2.6))
		MissionWork.gv("gv_flama", root, Vector3(sx * 2.7, gy.call(sx * 2.7, R + 1.2), R + 1.2), 0.0 if sx > 0.0 else PI)
	MissionWork.gv("gv_kale_salon", root, Vector3(0, gy.call(0, -7), -7))
	for k in 3:
		MissionWork.gv("gv_talim_kukla", root, Vector3(-6 + k * 6, gy.call(-6 + k * 6, 4), 4), k * 0.4 - 0.4)
	return root


## Köy karakolu (Kiri/Kumo/Iwa/Suna öncüleri): alçak taş sur, köy renginde sancaklar ve çadırlar, gözetleme platformu
func _lair_outpost(c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var yer = func(x: float, z: float) -> Vector3: return Vector3(x, Game.ground_height(c.x + x, c.z + z) - c.y, z)
	for i in 22:
		if i % 11 == 0:
			continue   # iki giriş
		var a = TAU * i / 22.0
		MissionWork.gv("gv_tas_sur", root, yer.call(cos(a) * 14.0, sin(a) * 14.0), PI * 0.5 - a)
	for i in 3:
		var a = TAU * i / 3.0 + 0.5
		var p: Vector3 = yer.call(cos(a) * 8.0, sin(a) * 8.0)
		Orgs.hideout_model(root, "sg_cadir_a" if i % 2 == 0 else "sg_cadir_b", p, -a - PI * 0.5, 160.0, 0.0)   # ağzı ateşe bakar
		MissionWork.gv("gv_flama", root, yer.call(cos(a + 0.42) * 9.0, sin(a + 0.42) * 9.0), -a)
	MissionWork.gv("gv_gozetleme", root, yer.call(7.5, -6.5))
	var fp: Vector3 = yer.call(0.0, 2.5)
	MissionWork.gv("gv_ates_tasi", root, fp)
	LazyFx.g("CampKit").fire_fx(root, c + fp)
	return root


## Mağara / in girişi: kaya yığını, karanlık ağız, iki meşale; [F] ile içeri (Interiors "lair_cave"/"lair_lab")
func _lair_mouth(c: Vector3, lab: bool, room := "", label := "") -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	var sig := room in ["rogue_hideout", "lair_yuva"]   # kaçak sığınağı: Blender modeli (iki kaya sivrisinin arasına sıkışmış ahşap cephe), kapısı 1.2 m içeride
	var cols: Array = []
	if sig:
		Orgs.hideout_model(root, "sg_dis", Vector3.ZERO, 0.0, 130.0, 1600.0)
	else:
		var b = MB.new()
		var rng = RandomNumberGenerator.new()
		rng.seed = int(c.x * 3 + c.z * 5)
		var rock = Color(0.46, 0.43, 0.39)
		cols = LazyFx.g("CampKit").cave_mouth(b, rng, rock, lab)   # düzensiz kaya tepe, kaya kemer, kararan geçit, iskele, meşaleler
		var mi = MeshInstance3D.new()
		mi.mesh = b.build(LazyFx.g("Props").toon())
		root.add_child(mi)
	var hv = Game.village(String(active().get("village", Progress.home())))
	var face = Vector3(0, 0, 1)
	if not hv.is_empty():
		face = Game.from_map(Vector2(float(hv["x"]), float(hv["y"]))) - c
		face.y = 0.0
		face = face.normalized() if face.length() > 1.0 else Vector3(0, 0, 1)
	root.rotation.y = atan2(face.x, face.z)
	var body = StaticBody3D.new()
	root.add_child(body)
	for cc in cols:   # çarpışma görünen kaya kütlelerinden
		var cs = CollisionShape3D.new()
		var sh = SphereShape3D.new()
		sh.radius = float(cc[1])
		cs.shape = sh
		cs.position = cc[0]
		body.add_child(cs)
	for sx in ([] if sig else [-1.0, 1.0]):   # meşale alevleri
		LazyFx.g("CampKit").fire_fx(root, root.global_transform * Vector3(sx * 2.6, 2.3, 0.6), 0.45)
	if sig:   # kapı fenerlerinin ışığı
		var ol := OmniLight3D.new()
		ol.light_color = Color(1.0, 0.68, 0.38)
		ol.light_energy = 1.4
		ol.omni_range = 9.0
		ol.position = Vector3(0, 3.2, 1.2)
		ol.distance_fade_enabled = true
		ol.distance_fade_begin = 60.0
		root.add_child(ol)
	root.set_meta("lair_mouth", true)
	var door = {"pos": c + face * 0.6 + Vector3(0, 0.4, 0), "radius": 2.6, "kind": "enter", "label": label if label != "" else "[F] %s" % ("$missions_enter_lair$" if lab else "$missions_enter_cave$"),
		"room": room if room != "" else ("lair_lab" if lab else "lair_cave"), "out": c + face * 3.0 + Vector3(0, 0.2, 0), "seed": int(c.x),
		"node": root.get_instance_id()}   # her mağaranın kapısı ayrı: aynı yere yeniden kurulan mağaranın kapısı eskisiyle karışmaz
	Interact.add(door)
	# kapı kimliğiyle silinir: içerik eşitliğiyle silince, aynı yere yeniden kurulan sığınağın (kaçak sığınağı) YENİ kapısı da
	# eskisi sahneden kalkarken siliniyordu, sığınağa girilemiyordu (Discord 2026-12-17)
	root.tree_exiting.connect(func(): Interact.items = Interact.items.filter(func(it): return not is_same(it, door)))
	# düğüm sahneden çıkarılıp geri konunca (uzak nesne ayıklama / iç mekân) kapı da geri gelsin: içerideyken kapı siliniyor,
	# çıkınca mağaraya bir daha girilemiyordu (Discord 2026-12-06, kaçırma görevi)
	root.tree_entered.connect(func(): if not Interact.items.any(func(it): return is_same(it, door)): Interact.add(door))
	root.set_meta("lair_door", door)
	return root


## Rehine indeyken (kayıttan dönüş, ya da adım değişti) mağara ağzı yoksa yeniden kurar: içeri girilemeyen rehine görevi kilitliyordu
func _lair_mouth_ensure(m: Dictionary) -> void:
	if not m.has("lair_h"):
		return
	if not m.has("lair_at"):   # eski kayıt: rehineli öldürme adımının yeri kampın yeri
		for x in m.get("steps", []):
			if x.get("kind", "") == "kill" and x.has("hostage") and x.has("at"):
				m["lair_at"] = x["at"]
		if not m.has("lair_at"):
			return
	for x in pickups + step_nodes:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_mouth"):
			return
	var h = npcs.get(String(m["lair_h"]))
	if h != null and is_instance_valid(h) and h.mode == "follow" and not h.has_meta("lair_in"):
		return   # rehine çözülmüş, dışarıda seninle
	var c: Vector3 = _w(m["lair_at"])
	pickups.append(_camp(c, String(m.get("lair_kind", "cave"))))


## Mağara ağzının [F] kapısı etkileşim listesinde yoksa geri koyar (içerideyken siliniyordu; çıkınca geri girilemiyordu)
func _lair_door_fix() -> void:
	for x in pickups + step_nodes:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_door") and x.is_inside_tree():
			var d: Dictionary = x.get_meta("lair_door")
			if not Interact.items.any(func(it): return is_same(it, d)):
				Interact.add(d)


## İç mekân ini kuruldu: bu adımın düşmanı (ya da daha önce doğmuş olan) odanın dibinde
func lair_room(origin: Vector3) -> void:
	_lair_hostage_in(origin)
	var s = _cur()
	if s.is_empty() or s.get("kind", "") != "kill" or not String(st.get("lair", "")) in INLER:
		return
	var at = origin + Vector3(0, 0.1, -36.0 if st["lair"] == "yuva" else -42.0)   # büyük salonun dibi
	var alive = step_nodes.filter(func(e): return is_instance_valid(e) and e is Enemy and not Combat.out(e))
	if st.get("lair_spawned", false):
		for e in alive:
			e.global_position = at + Vector3(randf_range(-6, 6), 0, randf_range(-3, 3))
			e.home = e.global_position
			e.wander_to = e.global_position
		return
	st["lair_spawned"] = true
	var es = _spawn_kill(s, at)
	for e in es:
		e.global_position = at + Vector3(randf_range(-6, 6), 0, randf_range(-3, 3))
		e.home = e.global_position
		e.wander_to = e.global_position
	target_marker = at


## İndeki rehine: mağaranın dibinde kazığa bağlı bekler. Oda her girişte yeniden kurulur; rehine çıkışta saklanır,
## girişte gösterilir. Çözülmüşse (takipte) seninle birlikte girer çıkar.
func _lair_hostage_spec() -> Dictionary:
	var m = active()
	if m.is_empty() or not m.has("steps") or not m.has("lair_h"):
		return {}
	var i = int(m.get("step", 0))
	for k in [i, i - 1]:
		if k >= 0 and k < m["steps"].size():
			var x: Dictionary = m["steps"][k]
			if x.get("kind", "") == "kill" and x.has("hostage"):
				return x["hostage"]
	return {}


func _lair_hostage_in(origin: Vector3) -> void:
	var m = active()
	if m.is_empty() or not m.has("lair_h"):
		return
	var id = String(m["lair_h"])
	var h = npcs.get(id)
	var W = MissionWork.I()
	if h != null and is_instance_valid(h) and not h.dead:
		if W.bound_d.has(h):
			h.visible = true
			W.bound_d[h]["post"].visible = true
		elif h.mode == "follow":
			h.global_position = origin + Vector3(1.5, 0.1, -5.0)
	else:
		var hs = _lair_hostage_spec()
		if hs.is_empty():
			return
		h = _make_npc(hs, Vector3(origin.x, 0, origin.z))
		var hp = origin + Vector3(9.0, 0.1, -38.0)
		h.global_position = hp
		h.home = hp
		h.set_meta("lair_in", true)
		W._look_at(h, origin + Vector3(0, 0.1, -20.0))
		h.mode = "cower"
		W.bind(h, true)
	var s = _cur()
	if s.get("kind", "") == "talk" and String(s.get("npc_id", "")) == id:
		target_marker = h.global_position


func _lair_hostage_out(out: Vector3) -> void:
	var m = active()
	if m.is_empty() or not m.has("lair_h"):
		return
	var h = npcs.get(String(m["lair_h"]))
	if h == null or not is_instance_valid(h):
		return
	h.set_meta("lair_out", out)
	var W = MissionWork.I()
	if W.bound_d.has(h):
		h.visible = false
		W.bound_d[h]["post"].visible = false
	elif h.mode == "follow":
		h.remove_meta("lair_in")
		h.global_position = open_ground(out + Vector3(1.5, 0, 2.5), 8.0)
		h.home = h.global_position


## İnde yenildin: düşman inde kalır, yeniden girince tam canla karşına çıkar
func lair_reset() -> void:
	_lair_door_fix()
	if Game.player:
		_lair_hostage_out(Game.player.global_position)
	if not String(st.get("lair", "")) in INLER:
		return
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy:
			e.queue_free()
	step_nodes = step_nodes.filter(func(e): return is_instance_valid(e) and not e is Enemy)
	st["lair_spawned"] = false


## İnden çıkınca düşman peşinden dışarı gelir (havada asılı kalmasın)
func lair_left(out: Vector3) -> void:
	_lair_hostage_out(out)
	_lair_door_fix()
	if not String(st.get("lair", "")) in INLER:
		return
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead:
			e.global_position = open_ground(out + Vector3(randf_range(-4, 4), 0, randf_range(3, 6)), 12.0)
			e.home = e.global_position
			e.wander_to = e.global_position
	target_marker = out


## Görevin geçtiği yer (yakında gerçeği yoksa): çiftlik, iskele, tapınak, yol hanı, kaplıca, harabe, kule
func _build_site(kind: String, c: Vector3) -> Node3D:
	var root = Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = c
	if kind == "dock":
		# iskele: başı en yakın suya uzanır, tabanı su kotunda; kıyıya oturur
		var islak := func(w: Vector3) -> float: return 1.0 if Game.water_level(w.x, w.z) > Game.terrain_height(w.x, w.z) + 0.15 else 0.0
		var yon := Vector3(0, 0, 1)
		var su := 0.0
		for a in 16:
			var tv := Vector3(cos(a * TAU / 16.0), 0, sin(a * TAU / 16.0))
			var top := 0.0
			for u in [5.0, 9.0, 13.0, 18.0, 24.0]:
				top += float(islak.call(c + tv * u))
			if top > su:
				su = top
				yon = tv
		var kiyi := c
		for k in 40:   # suyun başladığı yer
			kiyi = c + yon * (k * 0.75 - 6.0)
			if islak.call(kiyi) > 0.0:
				break
		var ic := kiyi + yon * 4.0
		_kirsal(root, "rural_dock", kiyi - yon * 1.0, atan2(yon.x, yon.z), Game.water_level(ic.x, ic.z) + 0.1 if su > 0.0 else NAN)
		return root
	# görev veren kişi c'de bekler: yapı onun arkasında, önü ona bakar
	var on: float = {"hamlet": 20.5, "shrine": 9.5, "inn": 12.5, "onsen": 13.0, "ruin": 12.0, "checkpoint": 9.0, "tower": 6.0, "monument": 8.5}.get(kind, 9.0)
	var en := 0.0
	var en_iyi := 1e9
	for a in 12:   # çevrenin en düz, boş yanı
		var yaw := a * TAU / 12.0
		var o := c - Vector3(sin(yaw), 0, cos(yaw)) * on
		var lo := 1e9
		var hi := -1e9
		var ceza := 0.0
		for q in [Vector2(-0.7, -0.7), Vector2(0.7, -0.7), Vector2(-0.7, 0.7), Vector2(0.7, 0.7), Vector2.ZERO]:
			var w := o + Vector3(q.x, 0, q.y).rotated(Vector3.UP, yaw) * on
			var h := Game.ground_height(w.x, w.z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			ceza += Game.wet_at(w.x, w.z) * 6.0
			if Game.road_dist(w.x, w.z) < 4.0:
				ceza += 3.0
			if not _og_ok(Vector3(w.x, h, w.z), root.get_world_3d().direct_space_state):
				ceza += 2.0
		if hi - lo + ceza < en_iyi:
			en_iyi = hi - lo + ceza
			en = yaw
	_kirsal(root, "rural_" + (kind if kind in ["hamlet", "shrine", "inn", "onsen", "ruin", "checkpoint", "tower", "monument"] else "ruin"), c - Vector3(sin(en), 0, cos(en)) * on, en)
	return root


func _quest_point(pos: Vector3, label: String, idx: int) -> void:
	pos.y = Game.ground_height(pos.x, pos.z)
	var d = {"pos": pos, "radius": 3.0, "kind": "quest", "label": label, "qkey": _key(), "qi": idx}
	Interact.add(d)
	var mk := Node3D.new()
	get_tree().current_scene.add_child(mk)
	MissionWork.gv("gv_gorev_kutu", mk)
	mk.global_position = pos
	mk.set_meta("qp", d)
	step_nodes.append(mk)
	FX.aura(mk, Color(1, 0.85, 0.3), 0.3, Vector3(0, 0.8, 0), 0.0)


func _remove_point(d: Dictionary) -> void:
	Interact.items.erase(d)
	for n in step_nodes:
		if is_instance_valid(n) and n.has_meta("qp") and n.get_meta("qp") == d:
			n.queue_free()


## Görüş konisi: yerde kırmızı yarı saydam yelpaze
func _cone_mesh() -> MeshInstance3D:
	var st2 = SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half = deg_to_rad(38.0)
	var segs = 12
	for i in segs:
		var a0 = -half + 2.0 * half * i / segs
		var a1 = -half + 2.0 * half * (i + 1) / segs
		st2.add_vertex(Vector3.ZERO)
		st2.add_vertex(Vector3(-sin(a0), 0, -cos(a0)))
		st2.add_vertex(Vector3(-sin(a1), 0, -cos(a1)))
	var mi = MeshInstance3D.new()
	mi.mesh = st2.commit()
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.15, 0.1, 0.22)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("ui_mark", true)
	return mi


func _cleanup_nodes() -> void:
	for x in step_nodes:
		if is_instance_valid(x):
			_retire(x)
	step_nodes.clear()
	var drop = []
	for it in Interact.items:
		if it.get("kind", "") == "quest":
			drop.append(it)
	for it in drop:
		Interact.items.erase(it)


## Görevin dünyada bıraktıkları (kamp, çadır, sandık, cesetler, sağ kalan düşman) görev / adım bitince gözünün önünde yok olmaz:
## yerinde kalır, sen görüş alanından çıkınca (160 m) kalkar. Yalnız arayüz işaretleri (görev noktası ışığı, görüş konisi) hemen gider.
func _retire(x: Node) -> void:
	if not (x is Node3D) or x.has_meta("qp") or x.has_meta("ui_mark") or not x.is_inside_tree():
		x.queue_free()
		return
	if x is QuestNPC and x.mode in ["follow", "escort"] and active().is_empty():
		x.mode = "idle"
		MissionWork.I().walk_off(x)
	if x is Enemy and not x.dead:
		x.blind_t = 0.0   # gizlilik görevinin kör nöbetçisi artık sıradan düşman
	var t := 0.0
	while t < 1200.0 and is_instance_valid(x):
		await get_tree().create_timer(3.0).timeout
		t += 3.0
		if is_instance_valid(x) and Game.player and x.global_position.distance_to(Game.player.global_position) > 160.0:
			break
	if is_instance_valid(x):
		x.queue_free()


func _linger(x: Node3D) -> void:
	if x is QuestNPC:
		if x.mode in ["follow", "escort"]:   # görev bitti / bırakıldı: peşinden gelen kişi 20 dk daha izliyordu (2026-12-31 bagz.png)
			x.mode = "idle"
			MissionWork.I().walk_off(x)
		x.line = ["$missions_thanks_again_ninja$", "$missions_well_done_village_proud$", "$missions_next_time_ill_ask_for$"].pick_random()
		x.quest_tag = ""
	var t := 0.0
	while t < 1200.0 and is_instance_valid(x):
		await get_tree().create_timer(2.0).timeout
		t += 2.0
		if is_instance_valid(x) and Game.player and x.global_position.distance_to(Game.player.global_position) > 160.0:
			break
	if is_instance_valid(x):
		x.queue_free()


func _cleanup() -> void:
	_cleanup_nodes()
	for x in pickups:
		if is_instance_valid(x) and x is Node and x.has_meta("lair_door"):
			Interact.items.erase(x.get_meta("lair_door"))   # görev bitti: boş ine giriş kalmasın
	for x in pickups:
		if is_instance_valid(x):
			# görev bitince kişiler ve iş yeri (tarla, bahçe, sepet) gözünün önünde yok olmaz: sen uzaklaşınca kalkar
			if x is Node3D and x.is_inside_tree() and x.visible and Game.player and x.global_position.distance_to(Game.player.global_position) < 160.0:
				_linger(x)
			else:
				x.queue_free()
	pickups.clear()
	npcs.clear()
	st = {}
	has_marker = false
	Hud.objective_progress("")
	var inv: Dictionary = Game.profile.get("inventory", {})
	for k in ["package", "ipucu", "yabani ot"]:
		inv.erase(k)


func complete() -> void:
	var m = active()
	var rw: Array = REWARD[m["rank"]]
	if String(m["rank"]) in ["A", "S"]:
		LazyFx.g("HaberAgi").soylenti("gorev_iyi", true)
	var bonus = 1.0
	if m.get("flags", {}).get("haggle_ok", false):
		bonus += 0.2 + (0.1 if LazyFx.g("Stats").skill(Game.profile, "haggle") > 0.0 else 0.0)   # pazarlık tuttu (Dil Bilen: +%10)
	if m.get("flags", {}).get("detected", false):
		bonus -= 0.3
	if m.get("flags", {}).get("wrong", false):
		bonus -= 0.25
	var ryo = int(rw[0] * bonus)
	if m.get("no_pay", false):
		ryo = 0   # parası iş içinde elden ödendi
	_cleanup()
	Game.profile["active_mission"] = {}
	LazyFx.g("Istatistik").arti("gorev_" + String(m["rank"]))
	Game.profile["missions_done"][m["rank"]] = int(Game.profile["missions_done"].get(m["rank"], 0)) + 1
	if m.has("clan_issue"):
		LazyFx.g("ClanIssues").on_mission_done(m["clan_issue"])   # klanın derdi için açılan görev bitti
	if not m.has("porg_is"):   # örgüt seferinin sonucunu kendi afişi söyler (kasa, ün)
		Hud.banner("$missions_mission_complete$", "%s  (+%d Ryō)" % [m["title"], ryo], Color(0.5, 1, 0.6))
	LazyFx.g("Friends").on_mission_done(String(m["rank"]))
	Progress.add_ryo(ryo)
	# görev XP'si: rütbeye göre bir seviyenin belli bir payıyla sınırlı (S görevi tek başına birkaç seviye atlatmasın)
	var plv = int(Game.profile.get("level", 1))
	var cap = Data.xp_for_level(plv) * float({"D": 0.3, "C": 0.45, "B": 0.6, "A": 0.85, "S": 1.2}.get(m["rank"], 0.6))
	Progress.add_xp(int(minf(rw[1] * (1.0 + plv / 20.0), cap)))
	_rep(m.get("village", Progress.home()), int(REP_GAIN[m["rank"]] * (1.5 if m.get("local", false) else 1.0)))
	if randf() < GEAR_CHANCE[m["rank"]]:
		var gid = ""
		if m["rank"] == "S" and randf() < 0.5:
			gid = LazyFx.g("Gear").random_legendary()
		else:
			gid = LazyFx.g("Gear").random_reward(RANK_IDX[m["rank"]] + 1)
		if gid != "" and not LazyFx.g("Gear").item(gid).is_empty():
			LazyFx.g("Gear").grant(Game.profile, gid)
			Hud.msg(Lang.f("missions_reward_equipment_tab_equipment", {"gid": LazyFx.g("Gear").item(gid)["name"]}), Color(0.7, 0.9, 1.0))
	if str(m.get("title", "")) == "Kahraman Suyu":   # muhafızlar bir şişe bırakır (tek kaynak)
		Game.profile["inventory"]["eiyu_mizu"] = int(Game.profile["inventory"].get("eiyu_mizu", 0)) + 1
		Hud.msg("$missions_guards_gave_bottle_hero_water$", Color(0.7, 0.9, 1.0))
	LazyFx.g("Journal").add(Lang.f("missions_completed_mission", {"rank": m["rank"], "title": m["title"]}), "mission")
	_call_hook(String(m.get("hook", "")), m, true)
	Hud.objective_changed()
	Game.save_soon()


## Sınav/terfi/Kage görevleri bitince sahibine haber ver: "Autoload.metot"
func _call_hook(hk: String, m: Dictionary, ok: bool) -> void:
	if hk == "" or not hk.contains("."):
		return
	var parts = hk.split(".")
	var n = get_node_or_null("/root/" + parts[0])
	# autoload olmayan işleyiciler: dostlar (sahnedeki düğüm) ve kaçak dostluk (sınıf)
	if n == null and parts[0] == "Friends":
		n = LazyFx.g("Friends").inst()
	if n == null and parts[0] == "RogueBonds":
		# düğüm değil: ertelenmiş çağrıya kadar yaşamıyor, af ve ortak işin sonucu hiç yazılmıyordu (2026-12-23 Discord) → hemen
		LazyFx.g("RogueBonds").new().call(parts[1], m, ok)
		return
	if parts[0] == "Tarih":
		LazyFx.g("Tarih").bitti(m, ok)
		return
	if parts[0] == "ClanLead":
		LazyFx.g("ClanLead").done(m, ok)
		return
	if parts[0] == "KinQuests":
		LazyFx.g("KinQuests").done(m, ok)
		return
	if parts[0] == "RogueJobs":
		LazyFx.g("RogueJobs").done(m, ok)
		return
	if parts[0] == "OrgSefer":
		LazyFx.g("OrgSefer").done(m, ok)
		return
	if parts[0] == "Tokumu":
		LazyFx.g("Tokumu").done(m, ok)
		return
	if n == null and parts[0] == "WorldNews":
		LazyFx.g("WorldNews").new().mission_done(m, ok)   # düğüm değil: ertelenmiş çağrıya kadar yaşamaz
		return
	if n and n.has_method(parts[1]):
		n.call_deferred(parts[1], m, ok)


# ------------------------------------------------------------------ olaylar
## Görev hedefi öldürülmeden savaştan çekildi (Izanami: kaderini kabul etti): yenilmiş sayılır, çekip gider.
## Eskiden yalnız tarafsız oluyordu: ölmediği için görev bitirilemiyordu
func yola_geldi(e: Node) -> void:
	var m = active()
	var gorevde: bool = e.has_meta("q") or e.has_meta("bingo_id") or (not m.is_empty() and m.get("type", "") in ["kill", "boss"])
	if not gorevde:
		return
	step_nodes.erase(e)
	on_kill(e)
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(e):
			e.queue_free())


## Dostça düelloda rakip pes etti (Enemy.die "spare"): adım tamam, rakip selam verip çekilir
func rakip_pes(e: Node) -> void:
	e.team = "neutral"
	e.target = null
	if e.has_meta("duel_rival"):
		e.remove_meta("duel_rival")
	Hud.msg(Lang.tf("missions_knelt_enough_hat_will_suit_ill", {"display_name": String(e.display_name)}), Color(1.0, 0.9, 0.65), 6.0)
	step_nodes.erase(e)   # sonraki adımın temizliği onu bir anda silmesin
	on_kill(e)
	get_tree().create_timer(5.0).timeout.connect(func():
		if is_instance_valid(e):
			e.queue_free())


func on_kill(e: Node) -> void:
	if e.has_meta("bingo_id"):
		_bingo_killed(e)
	var m = active()
	if m.is_empty():
		return
	if m.get("type", "") != "quest":
		if m["type"] == "kill" and e.get("arch") != null and e.arch.get("kind", "") == m.get("enemy", ""):
			_legacy_advance()
		elif m["type"] == "boss" and e is Boss:
			_legacy_advance()
		return
	var s = _cur()
	if e.get_meta("q", "") != _key() and not (s.get("kind", "") == "boss" and e is Boss):
		return
	st["n"] = int(st.get("n", 0)) + 1
	match s.get("kind", ""):
		"kill":
			Hud.objective_progress("%s: %d/%d" % [s["text"], st["n"], s["n"]])
			if int(st["n"]) >= int(s["n"]):
				_next_step()
		"chase":
			if s.has("drop"):
				# hırsız yere serildi: çaldığı elinden düşer, yerden alınır
				var dp = open_ground(e.global_position + Vector3(0.8, 0, 0.5), 3.0)
				MissionWork.I().make(String(s["drop"]), dp, randf() * TAU, 0, "$missions_f_take_scroll$", {})
				target_marker = dp
				Hud.msg("$missions_thief_down_scroll_fell_from$", Color(1, 0.9, 0.6))
			else:
				Hud.msg("$missions_got_scroll_back$", Color(0.6, 1, 0.6))
				_next_step()
		"boss":
			_next_step()
		"stealth":
			if st.get("vip") == e:
				if bool(st.get("alarm", false)):
					Hud.msg("$missions_target_dead_but_alarm_sounded$", Color(1, 0.75, 0.5))
				else:
					Hud.banner("$missions_silent_order$", "$missions_target_was_taken_down_without$", Color(0.75, 0.8, 0.95))
					LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 3.0)
					active()["flags"]["silent"] = true
				_next_step()
		"tail":
			if st.get("suspect") == e:
				Hud.msg("$missions_suspect_dead_never_learned_who$", Color(1, 0.75, 0.5))
				active()["flags"]["tail_lost"] = true
				_next_step()


func on_dummy_broken() -> void:
	pass


func on_pickup(item: String) -> void:
	var s = _cur()
	if s.get("kind", "") == "collect" and item == s.get("item", ""):
		st["n"] = int(st.get("n", 0)) + 1
		Hud.objective_progress("%s %d/%d" % [Lang.head(s["text"], "("), st["n"], s["n"]])
		if int(st["n"]) >= int(s["n"]):
			_next_step()
	var m = active()
	if not m.is_empty() and m.get("type", "") == "collect" and item == "herb":
		_legacy_advance()


## Görev veren iş yerinde, işiyle meşgul (bir kez kurulur)
func _work_npc(npc, s: Dictionary) -> void:
	if npc == null or not s.has("busy") or npc.has_meta("was_busy"):
		return
	npc.set_meta("was_busy", true)
	var W = MissionWork.I()
	if s.has("site") and s.has("at"):
		var sd: Dictionary = W.site(String(s["site"]), _w(s["at"]))
		W.place_worker(npc, sd["npc_at"], sd["face"])
	else:
		match String(s["busy"]):
			"hoe":
				if not W.field_d.is_empty() and is_instance_valid(W.field_d.get("root")):
					W.place_worker(npc, W.field_d["farmer_at"], W.field_d["face"])
			"sweep":
				if not W.garden_d.is_empty() and is_instance_valid(W.garden_d.get("root")):
					W.place_worker(npc, W.garden_d["npc_at"], W.garden_d["face"])
	# kişi iş yerine taşındı: adımın yeri de orası (uzaklaştı sanılıp yeniden doğmasın)
	var mp = Game.to_map(npc.global_position)
	s["at"] = [mp.x, mp.y]
	W.busy(npc, String(s["busy"]))


## Bir iş nesnesi tamamlandı (MissionWork.run sonu)
func work_done(it: Dictionary) -> void:
	var s = _cur()
	if it.get("qkey", "") != _key() or not s.get("kind", "") in ["collect", "points", "stealth", "chase"]:
		return
	if s["kind"] == "stealth":
		Hud.msg(Lang.f("missions_got", {"goal": s.get("goal", "$missions_codebook$")}), Color(0.6, 1, 0.6))
		if not bool(st.get("alarm", false)):
			LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 2.0)   # fark edilmeden sızma: gizlilik ustalığı
		_next_step()
		return
	if s["kind"] == "chase":
		Hud.msg("$missions_got_scroll_back$", Color(0.6, 1, 0.6))
		_next_step()
		return
	st["n"] = int(st.get("n", 0)) + 1
	Hud.objective_progress("%s %d/%d" % [Lang.head(s["text"], "("), st["n"], s["n"]])
	if int(st["n"]) >= int(s["n"]):
		_next_step()


func on_cat_caught() -> void:
	var s = _cur()
	if s.get("kind", "") == "cat":
		_next_step()
	var m = active()
	if not m.is_empty() and m.get("type", "") == "cat":
		_legacy_advance()


func on_interact(it: Dictionary) -> void:
	if it.get("kind", "") == "bounty_board":
		open_bingo_dialog()
		return
	if it.get("kind", "") != "quest" or it.get("qkey", "") != _key():
		return
	var s = _cur()
	if it.has("work"):
		MissionWork.I().run(it)   # oyuncu işi eliyle yapar; bitince work_done
		return
	_remove_point(it)
	if Game.player:
		Game.player.model.play("interact", 0.1, 1.2, true)
	match s.get("kind", ""):
		"stealth":
			Hud.msg(Lang.f("missions_got", {"goal": s.get("goal", "$missions_codebook$")}), Color(0.6, 1, 0.6))
			_next_step()
		"points":
			st["n"] = int(st.get("n", 0)) + 1
			if s.get("fx", "") == "paint":
				FX.burst(it["pos"] + Vector3.UP * 0.8, {"amount": 10, "life": 0.6, "size": 0.25, "vmin": 1, "vmax": 3, "gravity": Vector3(0, -6, 0),
					"colors": [Color(0.9, 0.3, 0.25, 1), Color(0.9, 0.3, 0.25, 0)]})
			else:
				Sfx.play("seal", it["pos"], 1.2)
			Hud.objective_progress("%s %d/%d" % [Lang.head(s["text"], "("), st["n"], s["n"]])
			if int(st["n"]) >= int(s["n"]):
				_next_step()


## Şu anki adımın konuşulacak görev kişisi p'ye yakınsa onu döndürür ([F] önceliği için)
func talk_target_near(p: Vector3, r: float) -> QuestNPC:
	var s = _cur()
	if s.is_empty() or s.get("kind", "") != "talk":
		return null
	var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
	var n = npcs.get(id)
	if n != null and is_instance_valid(n) and not n.dead and n.global_position.distance_to(p) < r:
		return n
	return null


## QuestNPC [F] ile konuşulunca; true dönerse diyalog görev tarafından açıldı
## Seçeneksiz görev konuşmasında senin cevapların: görev başında ayrıntı sor / pazarlık / güven ver; teslimde farklı karşılıklar
func _talk_replies(npc: QuestNPC, s: Dictionary) -> Array:
	var m = active()
	var first = int(m.get("step", 0)) == 0
	var opts = []
	if first:
		opts.append({"label": "$missions_dont_worry_ill_handle$", "cb": func(): _after_talk(npc, s)})
		opts.append({"label": "$missions_tell_me_bit_more$", "cb": func():
			Hud.dialog(npc.display, String(m.get("brief", "$missions_theres_nothing_else_tell_rest$")), _talk_replies(npc, s))})
		if not m.get("flags", {}).has("haggle"):
			opts.append({"label": "$missions_raise_reward_ill_go_right$", "cb": func():
				m["flags"]["haggle"] = true
				var rep = int(Game.profile.get("rep", {}).get(String(m.get("village", Progress.home())), 0))
				if randf() < clampf(0.35 + rep / 300.0 + LazyFx.g("Stats").skill(Game.profile, "haggle"), 0.15, 0.97):   # Sosyal: Dil Bilen
					m["flags"]["haggle_ok"] = true
					Hud.dialog(npc.display, "$missions_hmph_fine_ill_pay_bit$", _talk_replies(npc, s))
				else:
					_rep(String(m.get("village", Progress.home())), -1)
					Hud.dialog(npc.display, "$missions_haggling_since_when_ninja_merchants$", _talk_replies(npc, s))})
		opts.append({"label": "$missions_dont_have_guards_why_call$", "cb": func():
			Hud.dialog(npc.display, ["$missions_guards_there_two_old_men$", "$missions_we_tried_theyre_all_hospital$", "$missions_this_job_needs_someone_who$"].pick_random(), _talk_replies(npc, s))})
	else:
		opts.append({"label": "$missions_youre_welcome_was_my_mission$", "cb": func(): _after_talk(npc, s)})
		opts.append({"label": "$missions_this_job_was_harder_than$", "cb": func():
			Hud.dialog(npc.display, "$missions_i_know_i_know_here$", [{"label": "$missions_thank$", "cb": func():
				Progress.add_ryo(20 + RANK_IDX.get(String(m.get("rank", "D")), 0) * 20)
				_after_talk(npc, s)}])})
		opts.append({"label": "$missions_be_more_careful_next_time$", "cb": func():
			Hud.dialog(npc.display, "$missions_youre_right_wont_happen_again$", [{"label": "$missions_continue$", "cb": func(): _after_talk(npc, s)}])})
	return opts


func on_quest_talk(npc: QuestNPC) -> bool:
	var s = _cur()
	if s.is_empty():
		return false
	var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
	if s["kind"] == "escort" and npc.quest_tag == s.get("npc_id", ""):
		Hud.dialog(npc.display, s.get("line", "$missions_go_ahead_look_ill_catch$"), [])
		return true
	if s["kind"] == "babysit" and npc.quest_tag == s.get("npc", {}).get("id", ""):
		Hud.dialog(npc.display, ["$missions_lets_play_tag_catch_me$", "$missions_wheres_my_mom_ninja_show$", "$missions_hehe_cant_catch_me$"].pick_random(), [])
		return true
	if s["kind"] != "talk" or npc.quest_tag != id:
		return false
	if is_instance_valid(MissionWork.inst):
		MissionWork.inst.stop_busy(npc)
	var choices: Array = s.get("choices", [])
	var opts = []
	if choices.is_empty():
		opts = _talk_replies(npc, s)
	else:
		for c in choices:
			opts.append({"label": c["label"], "cb": func():
				var m = active()
				if not c.get("ok", true):
					m["flags"]["wrong"] = true
				if c.has("vote"):  # Kage seçimi / konsey oyu
					m["flags"]["votes"] = int(m["flags"].get("votes", 0)) + int(c["vote"])
				if c.has("flag"):
					m["flags"][String(c["flag"])] = true
				if c.has("search"):
					Hud.close_dialog()
					await MissionWork.I().search_pack(npc, String(c["search"]))   # bohçayı açtır
				# kaçak işleri: rüşvet (kese yetmezse tutmaz), küfe araması, kafa tutma
				var bad: bool = c.get("fight", false)
				if c.has("cost"):
					if int(Game.profile.get("ryo", 0)) >= int(c["cost"]):
						Progress.add_ryo(-int(c["cost"]))
					else:
						bad = true
				if c.get("inspect", false):
					Hud.close_dialog()
					bad = not await MissionWork.I().inspect_load(npc)
				if c.has("pass_flag") and not bad:
					m["flags"][String(c["pass_flag"])] = true
				Hud.dialog(npc.display, String(c.get("reply_bad", c.get("reply", ""))) if bad else String(c.get("reply", "")), [{"label": "$missions_continue$", "cb": func():
					if not c.get("ok", true) and c.get("wrong", "") == "ambush":
						_spawn("rogue", npc.global_position + Vector3(6, 0, 6), 3, 6.0)   # tek güçlü suikastçı
						Hud.banner("$missions_ambush$", "$missions_they_thought_were_spy$", Color(1, 0.4, 0.3))
					_after_talk(npc, s)}])})
	var line = s.get("say", "...")
	if s.has("say_if") and active().get("flags", {}).get(String(s["say_if"][0]), false):
		line = s["say_if"][1]
	Hud.dialog(npc.display, line, opts)
	return true


var _konus_k := ""   # konuşma sonrası sahnesi (ip çözme, ödeme) süren adım
var _konus_t := -99999
func _after_talk(npc: QuestNPC, s: Dictionary) -> void:
	Hud.close_dialog()
	# sahne sürerken kişiye yeniden [F]: adım iki kez ilerliyor, aradaki adım (ör. "sığınağa getir") hiç oynanmadan geçiliyordu
	var ky: String = _key()
	if _konus_k == ky and Time.get_ticks_msec() - _konus_t < 20000:
		return
	_konus_k = ky
	_konus_t = Time.get_ticks_msec()
	if is_instance_valid(npc) and is_instance_valid(MissionWork.inst) and MissionWork.inst.bound_d.has(npc):
		await MissionWork.inst.untie(npc)   # ipleri kes
	if s.has("reunion") and is_instance_valid(npcs.get(s["reunion"])) and is_instance_valid(npc):
		if npcs[s["reunion"]].has_meta("lair_in"):
			npcs[s["reunion"]].remove_meta("lair_in")
		await MissionWork.I().reunite(npcs[s["reunion"]], npc, s.get("reunion_say", []))
	if s.get("then", "") == "follow":
		npc.mode = "follow"
		npc.team = "player"
	if s.has("give") and is_instance_valid(npc):
		await MissionWork.I().give(npc, String(s["give"]))   # elden teslim
	if is_instance_valid(npc) and is_instance_valid(MissionWork.inst) and MissionWork.inst.rider_kind == "load" and not s.get("keep_load", false):
		await MissionWork.inst.unload(npc)   # küfeyi önüne indir
	if s.has("pay") and is_instance_valid(npc):
		await MissionWork.I().receive(npc, String(s["pay"]))   # teşekkür / ödeme elden
	if String(s.get("on_ok", "")) == "barrier" and not active().get("flags", {}).get("wrong", false):
		MissionWork.I().open_barrier()
	elif s.has("on_ok") and String(s["on_ok"]) != "barrier":
		await MissionWork.I().site_event(String(s["on_ok"]), npc, s)
	if s.get("then", "") == "leave" and (not s.has("leave_if") or active().get("flags", {}).get(String(s["leave_if"]), false)):
		MissionWork.I().walk_off(npc)
	_konus_k = ""
	if _key() != ky:
		return
	_next_step()


func on_quest_npc_died(npc: QuestNPC) -> void:
	var s = _cur()
	var guarded = not s.is_empty() and (s["kind"] == "escort" or s.get("followers", false) or s["kind"] == "babysit")
	if (npc.get("team") == "player" or guarded) and Game.player and Game.player.combat and Game.player.combat.modes and Game.player.combat.modes.get("eyes"):
		Game.player.combat.modes.eyes.on_ally_died(npc)  # yanında ölen dost (korunan/peşinden gelen): Mangekyō uyanışı
	if guarded:
		fail(Lang.f("kage_died", {"old": npc.display}))


# ------------------------------------------------------------------ adım güncellemesi
## Tab > Görevler'den seçilen takip: "" otomatik, "story" hikâye, "waypoint" seçilen yer, "none" ok gizli
var _track_base = null
var _track_applied = null   # takibin koyduğu işaret (kareler arasında değişmediyse görev işareti geri konur)


func _process(dt: float) -> void:
	# takip başka şeyi gösterdiyse görev adımının kendi işaretini geri koy (adım mantığı onu kullanır)
	if _track_base != null:
		# kareler arasında başka kod (sınav, olay) yeni hedef koyduysa o kalır: eski işaret geri yazılınca Suna sınavında ok
		# 26 km ötedeki Konoha kulesini gösteriyordu
		if _track_applied == [has_marker, target_marker, target_name]:
			has_marker = _track_base[0]; target_marker = _track_base[1]; target_name = _track_base[2]; story_target = _track_base[3]
		_track_base = null
	_process_steps(dt)
	_aim_objective()
	_apply_track()


## Ok her adımda yerde gerçekten duran nesneyi gösterir: o adımın kalan [F] noktalarından oyuncuya en yakını.
## Omuzda yük varken alınacak yeni yük değil, bırakılacak yer gösterilir. Nokta yoksa adımın kendi işareti kalır.
func _aim_objective() -> void:
	var m = active()
	if m.is_empty() or m.get("type", "") != "quest" or Game.player == null or Game.paused:
		return
	if String(_cur().get("work", "")) == "hunt":   # av: canlı hayvan / askı mantığı kendi işaretini verir
		return
	var sp = objective_spot()
	if sp != null:
		target_marker = sp
	elif String(_cur().get("kind", "")) == "kill" and _cur().has("at"):
		# dövüş adımı: ok her kare sana en yakın canlı görev düşmanının üstünde (koşan düşmanın gerisinde kalmaz)
		var c = _w(_cur()["at"])
		var pp = Game.player.global_position
		var bd = 1e18
		for e in step_nodes:
			# kampın çevresindeki ya da (inin içindeysen) yanındaki düşman; in dışındayken ok in ağzında kalır
			if is_instance_valid(e) and e is Enemy and not Combat.out(e) and e.get_meta("q", "") == _key() and (e.global_position.distance_to(c) < 300.0 or e.global_position.distance_to(pp) < 200.0):
				var d = e.global_position.distance_squared_to(pp)
				if d < bd:
					bd = d
					target_marker = e.global_position
		if bd > 1e17 and String(st.get("lair", "")) in INLER:
			target_marker = c


func objective_spot():
	var k = _key()
	var pp = Game.player.global_position
	var carry = is_instance_valid(MissionWork.inst) and is_instance_valid(MissionWork.inst.rider)
	var best = null
	var bd = 1e18
	for pass_i in 2:
		for it in Interact.items:
			if it.get("kind", "") != "quest" or it.get("qkey", "") != k:
				continue
			if pass_i == 0 and carry and String(it.get("work", "")) in ["loot", "carcass", "sack", "chest"]:
				continue
			var p: Vector3 = it["pos"]
			var d = pp.distance_squared_to(p)
			if d < bd:
				bd = d
				best = p
		if best != null:
			break
	return best


## Takip edilebilecek şu an aktif her şey: [anahtar, etiket] — ok/ışık sütunu bunlardan birini gösterir (menüde ◀ ▶, oyunda L tuşu)
func track_options() -> Array:
	var out = []
	var m = active()
	out.append(["", Lang.f("missions_mission_2", {"title": String(m.get("title", ""))}) if not m.is_empty() else "$missions_automatic_mission_next_objective$"])
	var tb = _tracked_bounty()
	if not tb.is_empty():
		out.append(["bounty", Lang.f("missions_wanted", {"alias": tb["alias"]})])
	var wp = Game.profile.get("waypoint")
	if wp is Array and wp.size() >= 4:
		out.append(["waypoint", String(wp[3])])
	if LazyFx.g("KokLab").takipte():
		out.append(["lab", LazyFx.g("KokLab").T(LazyFx.g("KokLab").AD)])
	var st = story_target_for(Progress.story())
	if not st.is_empty():
		out.append(["story", "%s: %s" % ["$missions_my_first_goal$" if LazyFx.g("Journal").is_free() else "$missions_story$", st["name"]]])
	for gid in LazyFx.g("Journal").goals():
		if not LazyFx.g("Journal").goal_target(String(gid)).is_empty():
			out.append(["goal:" + String(gid), Lang.f("missions_objective", {"gid": LazyFx.g("Journal").GOALS[gid]["name"]})])
	out.append(["none", "$missions_tracking_off$"])
	return out


func track_index(opts: Array) -> int:
	var tr = String(Game.profile.get("track", ""))
	if tr == "mission":
		tr = ""
	for i in opts.size():
		if String(opts[i][0]) == tr:
			return i
	return 0


func set_track(key: String, label := "") -> void:
	Game.profile["track"] = key
	if label != "":
		Hud.msg(Lang.f("missions_tracking", {"label": label}), Color(0.75, 0.95, 1.0))


## L: aktif hedefler arasında sıradakine geç
func cycle_track() -> void:
	if Game.profile.is_empty():
		return
	var opts = track_options()
	var i = posmod(track_index(opts) + 1, opts.size())
	set_track(String(opts[i][0]), Lang.f("missions_l_next", {"opts": opts[i][1], "n": i + 1, "opts2": opts.size()}))
	Sfx.play("click")


func _apply_track() -> void:
	if Game.profile.is_empty():
		return
	var tr = String(Game.profile.get("track", ""))
	if tr == "" or tr == "mission":
		return
	var base = [has_marker, target_marker, target_name, story_target]
	if tr == "none":
		has_marker = false
	elif tr == "story":
		var t = story_target_for(Progress.story())
		has_marker = not t.is_empty()
		if has_marker:
			target_marker = t["pos"]; target_name = t["name"]; story_target = true
	elif tr.begins_with("goal:"):
		var gt = LazyFx.g("Journal").goal_target(tr.substr(5))
		has_marker = not gt.is_empty()
		if has_marker:
			target_marker = gt["pos"]; target_name = gt["name"]; story_target = true
	elif tr == "lab":
		var lb: Dictionary = LazyFx.g("KokLab").hedef()
		if lb.is_empty():
			Game.profile["track"] = ""
			return
		has_marker = true; target_marker = lb["pos"]; target_name = lb["name"]; story_target = false
	elif tr == "bounty":
		var tb = _tracked_bounty()
		has_marker = not tb.is_empty()
		if not has_marker:
			Game.profile["track"] = ""
			return
		# 2026-12-14 kullanıcı: "ok kaçağı gösteriyor ama o orada değil" — ok tahmini bölgenin ortasına (gerçek yerden 650 m'ye
		# kadar sapık) gidiyordu, kaçak ise yalnız gerçek saklanma yerinde çıkar: ok gerçek yeri / sahnedeyse kişinin kendisini gösterir
		var tsp = _bb_spawned.get(int(tb["id"]))
		if tsp != null and not (tsp as Array).is_empty() and is_instance_valid(tsp[0]) and not tsp[0].dead:
			target_marker = tsp[0].global_position
		else:
			# 2026-12-30 kullanıcı: "adam nerede bilinmesin, peşine düşülsün": ok aranan bölgeye götürür, oradaki iz sonrakini verir
			target_marker = LazyFx.g("HaberAgi").iz_nokta("bb:%d" % int(tb["id"]), Game.from_map(Vector2(tb["hide"][0], tb["hide"][1])), float(tb["known"]))
		target_name = Lang.f("missions_wanted_2", {"alias": tb["alias"]})
		story_target = false
	elif tr == "waypoint":
		var wp = Game.profile.get("waypoint")
		if not (wp is Array and wp.size() >= 4):
			Game.profile["track"] = ""
			return
		var wv = Vector3(wp[0], wp[1], wp[2])
		if wp.size() >= 5 and String(wp[4]).begins_with("beast:") and TailedBeasts.beast_state(String(wp[4]).substr(6)) == "host" and not TailedBeasts.host_of(String(wp[4]).substr(6)).get("rogue", false):
			LazyFx.g("HaberAgi").ogren(String(wp[4]).substr(6))   # taşıyıcısı olan hedef: son bilinen yerden iz sürülür
			wp[4] = "iz:" + String(wp[4]).substr(6)
		if wp.size() >= 5 and String(wp[4]).begins_with("iz:"):
			var iw: Vector3 = LazyFx.g("HaberAgi").hedef(String(wp[4]).substr(3))
			if iw == Vector3.INF:
				Game.profile.erase("waypoint")
				Game.profile["track"] = ""
				Hud.msg("$missions_trail_ends_here_one_seek_no$", Color(1, 0.75, 0.5))
				return
			wp[0] = iw.x; wp[1] = iw.y; wp[2] = iw.z
			has_marker = true; target_marker = iw; target_name = String(wp[3]); story_target = false
			_track_base = base
			_track_applied = [has_marker, target_marker, target_name]
			return
		if wp.size() >= 5 and String(wp[4]).begins_with("beast:"):
			# canavar hedefi: ok canavarın şimdiki yerini izler (inden çıktı, taşıyıcıya geçti, kaçak taşıyıcı saklanıyor...)
			var bw: Vector3 = TailedBeasts.where_is(String(wp[4]).substr(6))
			if bw == Vector3.INF:
				Game.profile.erase("waypoint")
				Game.profile["track"] = ""
				if not String(wp[4]).substr(6) in TailedBeasts.jarred():   # kendi kabına aldıysan söylenecek bir şey yok
					Hud.msg("$missions_targeted_beast_no_longer_there$", Color(1, 0.75, 0.5))
				return
			wv = bw
			wp[0] = bw.x; wp[1] = bw.y; wp[2] = bw.z
			has_marker = true; target_marker = wv; target_name = String(wp[3]); story_target = false
			_track_base = base
			_track_applied = [has_marker, target_marker, target_name]
			return
		if Game.player and not (wp.size() >= 5 and String(wp[4]) == "keep") and Vector2(wv.x - Game.player.global_position.x, wv.z - Game.player.global_position.z).length() < 8.0:   # "keep": yol antrenmanı hedefi, varınca silinmez (antrenman kendisi kaldırır)
			Game.profile.erase("waypoint")
			Game.profile["track"] = ""
			Hud.msg(Lang.f("missions_arrived", {"text": wp[3]}), Color(0.7, 1, 0.7))
			return
		has_marker = true; target_marker = wv; target_name = String(wp[3]); story_target = false
	_track_base = base
	_track_applied = [has_marker, target_marker, target_name]


func _process_steps(dt: float) -> void:
	if Game.profile.is_empty():
		has_marker = false
		return
	_bingo_tick(dt)
	var m = active()
	if m.is_empty() and Game.profile.has("bekleyen_gorev") and Game.player != null and not Game.ui_open and not Game.paused and not Hud.dialog_open() and not quiet():
		_bekleyeni_ac()
		m = active()
	if m.is_empty():
		var tb = _tracked_bounty()
		if not tb.is_empty():
			story_target = false
			has_marker = true
			target_marker = Game.from_map(Vector2(tb["area"][0], tb["area"][1]))
			target_name = Lang.f("missions_wanted_m", {"alias": tb["alias"], "known": int(tb["known"])})
			return
		# haritadan seçilen yer (dükkân, hastane...) varsa önce onu göster; varınca silinir
		var wp = Game.profile.get("waypoint")
		if wp is Array and wp.size() >= 4 and Game.player:
			var wv = Vector3(wp[0], wp[1], wp[2])
			if not (wp.size() >= 5 and (String(wp[4]) == "keep" or String(wp[4]).begins_with("iz:"))) and Vector2(wv.x - Game.player.global_position.x, wv.z - Game.player.global_position.z).length() < 8.0:
				Game.profile.erase("waypoint")
				Hud.msg(Lang.f("missions_arrived", {"text": wp[3]}), Color(0.7, 1, 0.7))
			else:
				story_target = false
				has_marker = true
				target_marker = wv
				target_name = String(wp[3])
				return
		# görev yoksa hikâye adımının hedefini göster
		var t = story_target_for(Progress.story())
		story_target = not t.is_empty()
		has_marker = story_target
		if story_target:
			target_marker = t["pos"]
			target_name = t["name"]
		return
	story_target = false
	if m.get("type", "") != "quest":
		_process_legacy(m)
		return
	has_marker = true
	if Game.paused or Game.player == null:
		return
	var s = _cur()
	if s.is_empty():
		return
	var pl = Game.player
	st["t"] = float(st.get("t", 0.0)) + dt
	_resettle(s, pl)
	match s["kind"]:
		"goto":
			var tp = _goto_yeri(s)
			target_marker = tp
			if pl.global_position.distance_to(tp) < float(s.get("r", 8.0)) or _makamda(s):
				if s.get("followers", false):
					for k in npcs:
						var n = npcs[k]
						if is_instance_valid(n) and n.mode == "follow" and n.global_position.distance_to(pl.global_position) > 16.0:
							Hud.objective_progress("$missions_wait_for_follower$")
							return
				if s.has("say") and s["say"] is Array and String(s["say"][1]) != "":
					Hud.dialog(s["say"][0], s["say"][1], [])
				if s.has("boom"):
					var b = _w(s["boom"])
					if is_instance_valid(MissionWork.inst) and not MissionWork.inst.tagged.is_empty():
						MissionWork.inst.blow()   # mühürlü yığınlar sırayla patlar
					else:
						FX.explosion(b + Vector3.UP, 3.0)
					Sfx.play("boom", b, 0.7)
					Hud.banner("BOOM!", "$missions_supply_camp_has_been_blown$", Color(1, 0.6, 0.2))
				_next_step()
		"talk":
			var id = s.get("npc_id", s.get("npc", {}).get("id", ""))
			var nn = npcs.get(id)
			# konuşulacak kişi kaybolduysa (yükleme, bina içine/zemin altına düşme, ölüm) yeniden yerine koy
			if nn != null and is_instance_valid(nn) and not nn.dead and not nn.has_meta("lair_in"):
				var gh = Game.ground_height(nn.global_position.x, nn.global_position.z)
				if nn.global_position.y < gh - 3.0 or (s.has("at") and Game.to_map(nn.global_position).distance_to(Vector2(s["at"][0], s["at"][1])) > 60.0):
					nn.queue_free()
					npcs.erase(id)
					nn = null
			if nn == null or not is_instance_valid(nn) or nn.dead:
				npcs.erase(id)
				nn = _ensure_npc(s)
				if nn:
					_work_npc(nn, s)
					if s.has("at"):
						# kişi açık zemine (sur dışına vb.) kaydıysa adımın yeri de orası: "uzaklaştı" sanılıp her kare yeniden doğmasın
						var nm = Game.to_map(nn.global_position)
						s["at"] = [nm.x, nm.y]
					if s.get("cart", false):
						MissionWork.I().cart_begin(nn)
			if nn:
				_unstick_npc(nn, s, pl)
				target_marker = nn.global_position
				target_name = nn.display
				if nn.has_meta("lair_in") and nn.has_meta("lair_out") and not (Interiors.inst and Interiors.inst.inside != ""):
					target_marker = nn.get_meta("lair_out")   # rehine inde: işaret mağara ağzını gösterir
		"collect":
			var best = 1e9
			for pk in step_nodes:
				if is_instance_valid(pk) and pk is Pickup:
					var d: float = pk.global_position.distance_to(pl.global_position)
					if d < 120.0 and not pk.has_meta("og"):
						# yakında binaların/ağaçların çarpışması yüklü: yerleşimi bir kez daha doğrula
						pk.set_meta("og", true)
						pk.global_position = open_ground(pk.global_position, 12.0)
						d = pk.global_position.distance_to(pl.global_position)
					if d < best:
						best = d; target_marker = pk.global_position
		"escort":
			_tick_escort(s)
		"tail":
			_tick_tail(dt, s)
		"stealth", "points":
			if st.has("guards"):
				_tick_stealth(dt, s)
			if st.get("vip") != null and is_instance_valid(st["vip"]) and not st["vip"].dead:
				target_marker = st["vip"].global_position
			if String(s.get("work", "")) == "hunt" and is_instance_valid(MissionWork.inst):
				target_marker = MissionWork.inst.hunt_marker(_w(s["at"]))
		"chase":
			_tick_chase(s)
		"defend":
			_tick_defend(dt, s)
		"track":
			_tick_track(s)
		"babysit":
			_tick_babysit(dt, s)
		"cat":
			if st.has("cat") and is_instance_valid(st["cat"]):
				target_marker = st["cat"].global_position
		"kill":
			_tick_flee()
			_tick_kill_guard(dt, s)
			_dostca_bak(s)


## Kamp düşmanları oyuncu gelmeden başka düşmanlarla (olay NPC'leri, hayvanlar) dövüşüp ölebiliyor ya da kamptan
## uzaklaşabiliyordu: bölge işaretli ama orada kimse yok. Oyuncu yaklaşınca eksik düşmanlar kampa yeniden konur,
## uzaklaşanlar geri çağrılır.
## Dostça düelloyu (Kage adaylığı) kaybetmek: rakip öldürmez, canın dibe inince düello biter ve adaylık düşer
func _dostca_bak(s: Dictionary) -> void:
	var b = s.get("boss")
	if not b is Dictionary or not b.get("dostca", false) or Game.player == null or Game.player.hp > Game.player.max_hp * 0.1:
		return
	for e in step_nodes:
		if is_instance_valid(e) and e.has_meta("duel_rival"):
			e.team = "neutral"
			e.target = null
			e.remove_meta("duel_rival")
			fail(Lang.tf("missions_won_duel", {"display_name": String(e.display_name)}))
			return


func _tick_kill_guard(dt: float, s: Dictionary) -> void:
	st["kg"] = float(st.get("kg", 0.0)) - dt
	if float(st["kg"]) > 0.0 or Game.player == null:
		return
	if String(st.get("lair", "")) in INLER:
		return   # iç mekân inleri: düşman mağarada (Interiors.lair_room)
	st["kg"] = 1.5
	var c = _w(s["at"])
	var alive = []
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not Combat.out(e) and e.get_meta("q", "") == _key():
			alive.append(e)
	var need = int(s["n"]) - int(st.get("n", 0))
	var pp = Game.player.global_position
	var near = pp.distance_to(c) < 90.0
	var at_camp = pp.distance_to(c) < 30.0
	for e in alive:
		var far_camp = e.global_position.distance_to(c) > 120.0
		var far_pl = e.global_position.distance_to(pp) > 60.0
		# oyuncuyu kovalayıp yolda takılan / izini kaybeden düşman: oyuncu kampa dönünce (ya da kimseyle dövüşmüyorsa) kampa geri
		if (far_camp and e.target != Game.player) or (at_camp and far_pl and e.global_position.distance_to(c) > 40.0):
			e.global_position = open_ground(c + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 30.0)
			e.home = e.global_position
			e.wander_to = e.global_position
			e.target = null
	# işaretçi: kampta kimse yoksa en yakın canlı görev düşmanını göster (boş kampı gösterip duruyordu)
	# ok kampın ortasını değil sana en yakın canlı görev düşmanını gösterir (indeki düşman hariç: orada ok in ağzında kalır)
	var seen = alive.filter(func(e): return e.global_position.distance_to(c) < 300.0)
	if not seen.is_empty():
		var best = seen[0]
		for e in seen:
			if e.global_position.distance_to(pp) < best.global_position.distance_to(pp):
				best = e
		target_marker = best.global_position
	else:
		target_marker = c
	if near and alive.size() < need:
		var es = _spawn(s["enemy"], c, need - alive.size(), 14.0, s.get("ename", ""))
		if not es.is_empty():
			Hud.msg(Lang.f("missions_more_came_out_camp", {"n": es.size()}), Color(1, 0.6, 0.4))


## Düz yolun bedeli: suyun içinden geçen her metre 15 metre yürümeye denk (kıvrımlı kıyıda bütünüyle kuru yol olmayabilir)
func _yol_bedel(a: Vector3, b: Vector3) -> float:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var k := maxi(1, int(L / 3.0))
	var su := 0
	for i in range(1, k + 1):
		var q := a.lerp(b, float(i) / k)
		if Game.islak(q.x, q.z):
			su += 1
	return L * (1.0 + 15.0 * su / k)


## Tüccar / elçi dereyi suyun üstünden geçmez: önündeki yol suyu kesiyorsa yakındaki köprünün iki ucu yola eklenir
## (oyuncu bildirimi: "arabalar takılıyor"; yol hedefe düz çizgiydi, araba dik kıyıda kalıyordu)
var _ek_t := 0
func _eskort_kopru(npc: QuestNPC) -> void:
	if Time.get_ticks_msec() < _ek_t or npc.path_i >= npc.path.size() or npc.path_i < int(npc.get_meta("kopru_i", 0)):
		return
	_ek_t = Time.get_ticks_msec() + 1000
	var i := npc.path_i
	while i < npc.path.size() - 1 and Game.islak(npc.path[i].x, npc.path[i].z):   # suyun içine düşen ara nokta atlanır
		i += 1
	var a: Vector3 = npc.global_position
	var b: Vector3 = npc.path[i]
	var NV = LazyFx.g("NpcNav")
	if NV.kuru(a, b):
		return
	var en := _yol_bedel(a, b)
	var sec := []
	for t in Game.tabliyeler(a, 200.0):
		for yon in 2:
			var u: Vector3 = t[yon]
			var v: Vector3 = t[1 - yon]
			var d := (v - u).normalized()
			var u2 := u - d * 4.0
			var v2 := v + d * 4.0
			if a.distance_to(u2) + u.distance_to(v) + v2.distance_to(b) >= en:
				continue
			var yol := _yol_bedel(a, u2) + u.distance_to(v) + _yol_bedel(v2, b)
			if yol < en:
				en = yol
				sec = [u2, u, v, v2]
	if sec.is_empty():
		return
	npc.path = sec + npc.path.slice(i)
	npc.path_i = 0
	npc.set_meta("kopru_i", 4)
	NV.reset(npc)


func _tick_escort(s: Dictionary) -> void:
	var npc: QuestNPC = npcs.get(s["npc_id"])
	if npc == null or not is_instance_valid(npc):
		return
	target_marker = npc.global_position
	if _escort_route_tick(s, npc):
		npc.wait = 0.2
	_eskort_kopru(npc)
	var n = npc.path.size()
	var frac = _escort_frac(npc)
	var amb: Array = s.get("ambush", [])
	var ai = int(st.get("amb", 0))
	if ai < amb.size() and frac >= float(amb[ai][0]):
		st["amb"] = ai + 1
		var ahead = npc.path[mini(npc.path_i + 2, n - 1)]
		_spawn(amb[ai][1], ahead, int(amb[ai][2]), 8.0, amb[ai][3] if amb[ai].size() > 3 else "")
		Hud.banner("$missions_ambush$", "$missions_protect_escort$", Color(1, 0.4, 0.3))
	# düşman yakındayken tüccar siner
	# Uzun süredir sinmiş bekliyorsa (düşman yapının içinde / ulaşılamaz yerde kalmış, kimse dövüşmüyor) yalnız dibindeki
	# düşman durdurur: yoksa eskort sonsuza dek yerinde kalıyordu.
	var now = Time.get_ticks_msec() / 1000.0
	var long_wait = now - float(st.get("dng_t0", now)) > 12.0
	var danger = false
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not Combat.out(e) and e.global_position.distance_to(npc.global_position) < (7.0 if long_wait else 22.0):
			danger = true
	if danger:
		npc.wait = 0.4
		if not st.has("dng_t0"):
			st["dng_t0"] = now
	elif not long_wait or now - float(st.get("dng_t0", now)) > 40.0:
		st.erase("dng_t0")
	npc.speed = 3.0 if danger else 5.6   # tehlike yokken adımını sıklaştırır (oyuncular: eskort görevleri çok uzun)
	if is_instance_valid(MissionWork.inst):
		MissionWork.inst.cower(npc, danger)
	Hud.objective_progress(Lang.f("missions_route_health", {"display": npc.display, "frac": int(frac * 100), "npc": int(npc.hp)}))
	if npc.path_i >= n:
		# yol bitti ama hedefe varılmadı (takılınca atlanan noktalar yolu erken tüketiyordu: eskort ormanın ortasında durup
		# kalıyordu, Discord 2026-12-22): kalan yolu bulunduğu yerden hedefe yeniden kur
		var hedef: Vector3 = _w(s["to"])
		if Vector2(npc.global_position.x - hedef.x, npc.global_position.z - hedef.z).length() > 30.0 and int(st.get("yeniden", 0)) < 6:
			st["yeniden"] = int(st.get("yeniden", 0)) + 1
			npc.path = _path(npc.global_position, hedef, 30.0)
			for pi in npc.path.size():
				npc.path[pi] = open_ground(npc.path[pi], 12.0)
			npc.path_i = 0
			return
		npc.mode = "idle"
		if Game.player:
			npc.look_at(Vector3(Game.player.global_position.x, npc.global_position.y, Game.player.global_position.z), Vector3.UP, true)
		Hud.banner("$missions_arrived_2$", Lang.f("missions_talk_complete_delivery", {"display": npc.display}), Color(0.5, 0.9, 0.5))
		_next_step()


func _tick_stealth(dt: float, s: Dictionary) -> void:
	var pl = Game.player
	var gs: Array = st["guards"]
	var cones: Array = st["cones"]
	var night = Game.world and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
	var rng = (11.0 if night else 15.0) * maxf(0.4, 1.0 - LazyFx.g("Stats").skill(Game.profile, "stealth"))
	var seen = 0.0
	for i in gs.size():
		var e = gs[i]
		var cone: MeshInstance3D = cones[i] if i < cones.size() else null
		if not is_instance_valid(e) or e.dead:
			if cone and is_instance_valid(cone):
				cone.visible = false
			continue
		if cone and is_instance_valid(cone):
			cone.visible = not st["alarm"]
			cone.global_transform = Transform3D(Basis(Vector3.UP, e.facing).scaled(Vector3(rng, 1, rng)), e.global_position + Vector3(0, 0.15, 0))
		if st["alarm"]:
			continue
		var to = pl.global_position - e.global_position
		var d = to.length()
		# 2026-12-10: ortak kademeli algı (Awareness): görüş açısı + duvar ardı, ses, gece, Lay Low, kıyafet, chakra izi, gizlilik ustalığı.
		# Vurulan / sessiz suikastten sağ çıkan nöbetçi alarm verir.
		if not e.hit_times.is_empty() or float(e.get_meta("aw", 0.0)) >= 1.0:
			seen = 10.0
		elif absf(to.y) < 6.0:
			seen = maxf(seen, LazyFx.g("Awareness").rate(e, pl, d, rng * 1.6) * 1.2)
	if st["alarm"]:
		return
	if seen > 0.0:
		st["detect"] = float(st["detect"]) + dt * seen
	else:
		st["detect"] = maxf(0.0, float(st["detect"]) - dt * 0.4)
	var bars = int(clampf(st["detect"], 0.0, 1.0) * 10)
	Hud.objective_progress(Lang.f("missions_detection", {"bars": "█".repeat(bars), "bars2": "·".repeat(10 - bars)}) if st["detect"] > 0.01 else "$missions_youre_hidden$")
	if float(st["detect"]) >= 1.0:
		st["alarm"] = true
		active()["flags"]["detected"] = true
		Hud.banner("ALARM!", "$missions_youve_been_spotted_fight_or$", Color(1, 0.3, 0.25))
		Sfx.play("roar", pl.global_position, 1.5, 0.5)
		for e in gs:
			if is_instance_valid(e) and not e.dead:
				e.blind_t = 0.0
				e.target = pl
				e.state = "chase"
				e.home = pl.global_position


## GÖLGE TAKİBİ (ANBU, 2026-12-10): şüpheli buluşma yerine yürür, ara ara durup arkasına bakar. 70 m'den uzak kalırsan izini
## kaybedersin, fark edilirsen (kademeli algı, Awareness) kaçar ve kovalamaca olur. Varınca bağlantısını görürsün: sonraki adım.
func _setup_tail(s: Dictionary) -> void:
	var a: Vector3 = _w(s["at"])
	var e: Enemy = _spawn_boss(s["suspect"], String(s.get("enemy", "rogue")), open_ground(a, 40.0))
	e.blind_t = 1e9
	e.state = "tail"   # kendi durum makinesi yok: bu adım yürütür
	e.set_meta("q", _key())
	e.set_meta("no_stealth", true)
	step_nodes.append(e)
	st["suspect"] = e
	_escort_route(s, e)
	st["look_t"] = randf_range(9.0, 14.0)
	st["looking"] = 0.0
	st["far_t"] = 0.0
	st["seen"] = false
	e.set_meta("aw", 0.0)
	target_marker = e.global_position


func _tick_tail(dt: float, s: Dictionary) -> void:
	var e = st.get("suspect")
	var pl = Game.player
	if e == null or not is_instance_valid(e) or e.dead or pl == null:
		return
	target_marker = e.global_position
	target_name = e.display_name
	if bool(st["seen"]):
		return   # fark etti: kaçıyor / dövüşüyor (kill sayacı adımı bitirir)
	var searching := _escort_route_tick(s, e)   # dağ / yapı kesiyorsa çevresinden yol aranır, bu sırada durur
	var to_d := Vector3.ZERO
	while e.path_i < e.path.size():
		to_d = e.path[e.path_i] - e.global_position
		to_d.y = 0.0
		if to_d.length() > 3.0:
			break
		e.path_i += 1
		LazyFx.g("NpcNav").reset(e)
	var d: float = e.global_position.distance_to(pl.global_position)
	# arkasına bakma: durur, döner, 2 sn bakar (anime: takip edilen sezip arkasını kollar)
	st["look_t"] = float(st["look_t"]) - dt
	if float(st["looking"]) > 0.0:
		st["looking"] = float(st["looking"]) - dt
		var bk: Vector3 = pl.global_position - e.global_position
		e.facing = lerp_angle(e.facing, atan2(-bk.x, -bk.z) if float(st["looking"]) > 0.4 else atan2(-to_d.x, -to_d.z), minf(1.0, dt * 4.0))
		e.model.rotation.y = e.facing
		e.step_move(Vector3.ZERO, dt)
		e.model.play("idle", 0.25)
	elif searching:
		e.step_move(Vector3.ZERO, dt)
		e.model.play("idle", 0.25)
	elif e.path_i < e.path.size():
		var mv: Vector3 = LazyFx.g("NpcNav").steer(e, to_d.normalized(), dt)
		e.facing = lerp_angle(e.facing, atan2(-mv.x, -mv.z), minf(1.0, dt * 6.0))
		e.model.rotation.y = e.facing
		e.step_move(mv * e.speed, dt)
		e.model.play("walk", 0.2)
		if LazyFx.g("NpcNav").stuck(e, e.path[e.path_i], dt):
			_tail_stuck(e, to_d.length())
		if float(st["look_t"]) <= 0.0:
			st["look_t"] = randf_range(9.0, 15.0)
			st["looking"] = 2.4
			Combat.popup_text(e.global_position + Vector3.UP * 2.4, "...", Color(0.85, 0.85, 0.75))
	else:
		Hud.msg("$missions_suspect_reached_meeting_place_saw$", Color(0.7, 1, 0.7))
		LazyFx.g("Mastery").gain(Game.profile, "gizlilik", 2.5)
		e.state = "idle"
		e.blind_t = 0.0
		_next_step()
		return
	var aw: float = float(e.get_meta("aw", 0.0)) + LazyFx.g("Awareness").rate(e, pl, d, 45.0) * dt
	aw = maxf(0.0, aw - (0.0 if LazyFx.g("Awareness").rate(e, pl, d, 45.0) > 0.0 else dt * 0.1))
	e.set_meta("aw", aw)
	if d > 70.0:
		st["far_t"] = float(st["far_t"]) + dt
	else:
		st["far_t"] = 0.0
	var bars = int(clampf(aw, 0.0, 1.0) * 10)
	Hud.objective_progress((Lang.f("missions_detection_2", {"bars": "█".repeat(bars), "bars2": "·".repeat(10 - bars)})) + (Lang.f("missions_distance_m", {"n": int(d)})) + ("$missions_youre_losing_trail$" if float(st["far_t"]) > 0.0 else ""))
	if aw >= 1.0 or not e.hit_times.is_empty():
		st["seen"] = true
		active()["flags"]["detected"] = true
		Combat.popup_text(e.global_position + Vector3.UP * 2.4, "!", Color(1, 0.3, 0.2))
		Hud.banner("$missions_spotted_2$", "$missions_suspect_realised_theyre_being_followed$", Color(1, 0.4, 0.3))
		e.blind_t = 0.0
		e.target = pl
		e.state = "flee"
		e.state_t = 0.0
		e.set_meta("flee", true)
	elif float(st["far_t"]) > 12.0:
		fail("$missions_lost_sight_suspect$")


## Şüpheli takıldı: eskorttaki sıra (yakınsa sıradaki nokta, değilse çevresinden yeni yol, o da olmazsa denetlenmiş açık noktaya geç)
func _tail_stuck(e: Enemy, left: float) -> void:
	st["stk"] = int(st.get("stk", 0)) + 1
	if int(st["stk"]) < 2:
		return
	st["stk"] = 0
	if left < 14.0:
		e.path_i += 1
	elif int(st.get("rr_i", -1)) != e.path_i:
		st["rr_i"] = e.path_i
		e.reroute = true
	else:
		st["rr_i"] = -1
		e.global_position = open_ground(e.path[e.path_i], 6.0)
		e.velocity = Vector3.ZERO
	LazyFx.g("NpcNav").reset(e)


func _tick_chase(s: Dictionary) -> void:
	var e = st.get("thief")
	if e == null or not is_instance_valid(e) or e.dead:
		return
	var pl = Game.player
	target_marker = e.global_position
	target_name = e.display_name
	var d = e.global_position.distance_to(pl.global_position)
	var left = float(s["time"]) - float(st["t"])
	if not st["caught"]:
		e.target = pl
		e.blind_t = 0.0
		e.state = "flee"
		e.state_t = 0.0
		Hud.objective_progress(Lang.f("missions_thief_m_ahead", {"n": int(d), "left": int(left)}))
		if d < 2.6 or e.hp < e.max_hp * 0.85:
			st["caught"] = true
			e.home = e.global_position
			e.state = "chase"
			Hud.msg("$missions_cornered_them_thief_fighting_back$", Color(1, 0.8, 0.4))
		elif left <= 0.0 or d > 140.0:
			fail("$missions_thief_escaped$")


func _tick_defend(dt: float, s: Dictionary) -> void:
	var c = _w(s["at"])
	var waves: Array = s["waves"]
	var alive = (st["alive"] as Array).filter(func(e): return not Combat.out(e))
	st["alive"] = alive
	if alive.is_empty():
		st["next_t"] = float(st["next_t"]) - dt
		if int(st["wave"]) + 1 >= waves.size():
			if int(st["wave"]) >= 0:
				MissionWork.I().cheer(st.get("hid", []))
				_next_step()
			return
		if float(st["next_t"]) <= 0.0:
			st["wave"] = int(st["wave"]) + 1
			var w = int(st["wave"])
			var a = randf() * TAU
			var from = c + Vector3(cos(a), 0, sin(a)) * 45.0
			var es = []
			# eski hali (kullanıcı isteği): her dalga dalga sayısı kadar düşman grubu; son dalgada (B+) grubun başında komutan
			es = _spawn(s["enemy"], from, int(waves[w]), 8.0, s.get("ename", ""), false)
			if w == waves.size() - 1 and RANK_IDX.get(active()["rank"], 0) >= 3:
				es.append(_spawn_boss({"name": "$missions_vanguard_commander$", "hp": 700.0, "level": 26, "power": 2.4}, s["enemy"], from))
			for e in es:
				e.home = c
				e.wander_to = c
			st["alive"] = es
			st["next_t"] = 3.0
			Hud.banner(Lang.f("missions_wave", {"n": w + 1, "waves": waves.size()}), "$missions_enemies_incoming$", Color(1, 0.5, 0.3))
			target_marker = from
	else:
		target_marker = alive[0].global_position
		# takılan düşman (kaya/duvar içinde kıpırdayamıyor): 12 sn yerinden oynamazsa açık zemine ışınlanır
		for e in alive:
			var lp: Vector3 = e.get_meta("stk_p", e.global_position)
			if e.global_position.distance_to(lp) < 0.5 and e.hp >= e.max_hp * 0.999:
				e.set_meta("stk_t", float(e.get_meta("stk_t", 0.0)) + dt)
				if float(e.get_meta("stk_t")) > 12.0:
					e.set_meta("stk_t", 0.0)
					e.global_position = open_ground(c + Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)), 30.0)
					e.velocity = Vector3.ZERO
			else:
				e.set_meta("stk_t", 0.0)
			e.set_meta("stk_p", e.global_position)
		Hud.objective_progress(Lang.f("missions_wave_enemies_left", {"wave": int(st["wave"]) + 1, "waves": waves.size(), "alive": alive.size()}))


func _tick_track(s: Dictionary) -> void:
	var searching := _track_route_tick(s)
	var prints: Array = st["prints"]
	var idx = int(st["idx"])
	var pl = Game.player
	# sıradaki birkaç izi göster (yol aranırken hattın son izi bekler: yönü belli değil)
	while int(st["shown"]) < mini(idx + 10, prints.size() - int(searching)):
		var i = int(st["shown"])
		var fp := Node3D.new()
		get_tree().current_scene.add_child(fp)
		MissionWork.gv("gv_ayak_iz", fp).scale.x = 1.0 if i % 2 == 0 else -1.0   # çamurlu sandal izi (yolu köpek gösterir)
		var p: Vector3 = prints[i]
		var nxt: Vector3 = prints[mini(i + 1, prints.size() - 1)]
		fp.global_position = p + Vector3(0, 0.02, 0)
		if nxt.distance_to(p) > 0.1:
			fp.look_at(Vector3(nxt.x, p.y + 0.02, nxt.z), Vector3.UP)
		step_nodes.append(fp)
		st["shown"] = i + 1
	if idx < prints.size():
		target_marker = prints[idx]
		# yatay mesafe, birkaç iz ilerisine atlayabilir (kaya/duvar yüzünden tam üstünden geçilemeyen iz takılmasın);
		# izin sonuna yaklaşan oyuncu doğrudan tamamlar
		var pp = Vector2(pl.global_position.x, pl.global_position.z)
		for k in range(mini(idx + 10, prints.size()) - 1, idx - 1, -1):
			var q: Vector3 = prints[k]
			if pp.distance_to(Vector2(q.x, q.z)) < 12.0:
				st["idx"] = k + 1
				break
		var last: Vector3 = prints[prints.size() - 1]
		if searching:
			st["idx"] = mini(int(st["idx"]), prints.size() - 1)   # hattın sonu henüz belli değil
			return
		if pp.distance_to(Vector2(last.x, last.z)) < 25.0:
			st["idx"] = prints.size()
		Hud.objective_progress(Lang.f("missions_tracks", {"idx": int(st["idx"]), "prints": prints.size()}))
	else:
		_next_step()


func _tick_babysit(dt: float, s: Dictionary) -> void:
	var kid: QuestNPC = npcs.get(s["npc"]["id"])
	if kid == null or not is_instance_valid(kid):
		return
	target_marker = kid.global_position
	var d = kid.global_position.distance_to(Game.player.global_position)
	if d < 14.0:
		st["t"] = float(st["t"])
		st["lost"] = 0.0
	else:
		st["t"] = float(st["t"]) - dt  # yakında değilsen süre ilerlemez
		st["lost"] = float(st["lost"]) + dt
		if float(st["lost"]) > 8.0:
			st["t"] = maxf(0.0, float(st["t"]) - 10.0)
			st["lost"] = 0.0
			Hud.msg(Lang.tf("missions_lost_sight_child_waiting_10_s", {"display": LazyFx.g("Lang").t(kid.display)}), Color(1, 0.6, 0.4))
	var left = float(s["time"]) - float(st["t"])
	Hud.objective_progress(Lang.f("missions_babysitting_left", {"left": int(maxf(0, left)), "text": "$missions_stay_close$" if d >= 14.0 else ""}))
	if left <= 0.0:
		kid.mode = "idle"
		_next_step()


## Kaçabilen boss: canı %30'un altına inince bir kez duman bombasıyla uzaklaşır
func _tick_flee() -> void:
	for e in step_nodes:
		if is_instance_valid(e) and e is Enemy and not e.dead and e.get_meta("flee", false) and not e.get_meta("fled", false) and e.hp < e.max_hp * 0.3:
			_flee(e)


func _flee(e: Enemy) -> void:
	e.set_meta("fled", true)
	FX.smoke_puff(e.global_position + Vector3.UP, 1.4, 20)
	Sfx.play("poof", e.global_position)
	var a = randf() * TAU
	var p = e.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(35, 50)
	p.y = Game.ground_height(p.x, p.z)
	e.global_position = p
	e.home = p
	e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.1)
	Hud.banner("$missions_fleeing$", Lang.f("missions_escaped_with_smoke_bomb_go", {"display_name": e.display_name}), Color(1, 0.6, 0.3))
	target_marker = p


# ------------------------------------------------------------------ eski tip görevler (kayıt uyumu)
func _setup_legacy(m: Dictionary) -> void:
	var root = get_tree().current_scene
	has_marker = true
	match m.get("type", ""):
		"cat":
			var c = LazyFx.g("CatNPC").new()
			root.add_child(c)
			c.global_position = _vpos(Progress.home(), randf_range(-150, 150), randf_range(-150, 150))
			pickups.append(c)
			target_marker = c.global_position
		"boss":
			if not m.has("at"):
				m["at"] = _spot(m["near"], 250, 600)
			var c = open_ground(_w(m["at"]), 40.0)
			var b = Boss.new()
			b.setup(Boss.make(m["boss"]))
			root.add_child(b)
			b.global_position = c
			b.home = c
			pickups.append(b)
			target_marker = c
		_:
			# eski görev türü artık yok: görevi temizle
			if m.get("type", "") != "story":
				Game.profile["active_mission"] = {}
				has_marker = false


func _legacy_advance(n := 1) -> void:
	var m = active()
	m["progress"] = int(m.get("progress", 0)) + n
	if int(m["progress"]) >= int(m.get("count", 1)):
		# normal tamamlama: rütbe sayacı (Chūnin/Jōnin şartları), takım/dost, itibar, ödül — eskiden yalnız para veriliyordu, görev sayılmıyordu
		complete()


func _process_legacy(m: Dictionary) -> void:
	has_marker = true
	target_name = m.get("title", "$missions_mission_target$")
	if m.get("type", "") == "story" and target_marker == Vector3.ZERO:
		var vid = "forest_death" if Lang.src(String(m.get("title", ""))).contains("Orman") else "bandit_camp"
		if not Game.village(vid).is_empty():
			target_marker = _vpos(vid)
	if m.get("type", "") == "cat" and not pickups.is_empty() and is_instance_valid(pickups[0]):
		target_marker = pickups[0].global_position


# ------------------------------------------------------------------ hikâye
## Hikâye adımının dünyadaki hedefi: {pos, name} (yoksa boş). Oyuncunun köyündeki noktalar tercih edilir.
func story_target_for(s: int) -> Dictionary:
	if Game.profile.get("orphan_start", false) and LazyFx.g("OrphanPath").active():
		return LazyFx.g("OrphanPath").target()   # Ame yetimi: akademi yerine yetim yolunun o anki nesnesi
	# serbest oyun: sabit hikâye yok; ok oyuncunun seçtiği ilk hedefi gösterir (seçmediyse hiçbir şeyi)
	if s >= LazyFx.g("Journal").FREE:
		return LazyFx.g("Journal").primary_target() if Game.player else {}
	var home = Progress.home()
	# Akademi geçildiyse adım 3'ün hedefi antrenman alanı (Zil Testi)
	if s == 3 and Game.profile.get("flags", {}).get("academy_passed", false):
		var tp = Exams.find_point(["training"])
		return {"pos": tp, "name": "$missions_training_ground_team_test$"}
	var ck = "%s|%d" % [home, s]
	if _story_cache.has(ck):
		var c0: Dictionary = _story_cache[ck]
		if c0.has("it"):   # nokta canlı okunur: köy kurulurken kapılar eski yerden gerçek binaya taşınır (2026-12-27: Suna'da ok akademiden 444 m uzakta boş araziyi gösteriyordu)
			c0["pos"] = c0["it"]["pos"]
		return c0
	var spec = STORY_TARGETS.get(s)
	var res = {}
	if spec != null:
		var hv = Game.village(home)
		var hc = Vector2(float(hv.get("x", 0)), float(hv.get("y", 0)))
		if spec[0] == "village":
			if not Game.village(spec[1]).is_empty():
				res = {"pos": _vpos(spec[1]), "name": spec[2]}
		elif spec[0] == "story_camp":
			res = {"pos": story_camp_pos(), "name": spec[2]}
		else:
			# önce oyuncunun köyündeki nokta; köy-dışı tekil yerler (stadyum, şelale) için en yakını
			var limit = float(hv.get("r", 300)) * 1.6 if spec[0] in ["academy", "training", "lookout", "mission_board", "anbu"] else 1e12
			var best = limit
			for it in Interact.items:
				if it.get("interior", false) or (it["kind"] != spec[0] and it.get("alias", "") != spec[0]):
					continue
				var d = Game.to_map(it["pos"]).distance_to(hc)
				if d < best:
					best = d
					res = {"pos": it["pos"], "name": spec[2], "it": it}
			if s in [6, 7, 12] and not res.is_empty():
				res["name"] = Lang.f("missions_tower", {"title": Progress.kage_title(home)}) if s == 7 else spec[2]
			if res.is_empty() and limit < 1e11:
				# köy henüz akışla yüklenmedi: köy merkezine yönlendir (önbelleğe alma)
				return {"pos": Game.from_map(hc), "name": "%s — %s" % [hv.get("name", home), spec[2]]}
	if not res.is_empty():
		_story_cache[ck] = res
	return res


## Yasak Parşömen hikâyesinin haydut kampı: Konoha'da eski kamp, diğer köylerde köyün dışında sabit bir nokta
func story_camp_pos() -> Vector3:
	var home = Progress.home()
	if home == "konoha" and not Game.village("bandit_camp").is_empty():
		return _vpos("bandit_camp")
	var v = Game.village(home)
	var a = float(hash(home) % 360) * PI / 180.0
	var r = float(v.get("r", 250)) + 260.0
	for i in 12:
		var q = Vector2(float(v["x"]) + cos(a) * r, float(v["y"]) + sin(a) * r)
		if Game.terrain_height(q.x, -q.y) > 0.8:
			return Game.from_map(q)
		a += 0.5
	return _vpos(home, r, 0)


# ------------------------------------------------------------------ BINGO KİTABI (Aranıyor listesi)
const BB_GIVEN := ["Raizen", "Kurogiri", "Tsubame", "Gendo", "Hisame", "Akagane", "Somaru", "Kagenari", "Yatsume", "Onibi", "Garyu",
	"Fuyuki", "Benizuru", "Takuro", "Nokaze", "Hagane", "Isaburo", "Kurotetsu", "Shimon", "Ugetsu", "Zanpa", "Rokuro", "Sazame", "Tobimaru"]
const BB_FAMILY := ["Mizoguchi", "Kaneda", "Arashiyama", "Kurobane", "Hoshigane", "Kirisame", "Shirakawa", "Tsukiyama", "Iwakura", "Raimon", "Sunagawa",
	"Kagemura", "Onizuka", "Yamikawa", "Fujimaki", "Kurokage", "Aikawa", "Akashi", "Akiyama", "Amano", "Aoki", "Arai", "Asakura", "Ayase",
	"Chiba", "Daimon", "Ebina", "Endō", "Fujikawa", "Fujimura", "Fujita", "Fukuda", "Furukawa", "Goda", "Hamada", "Hanazawa", "Harada",
	"Hasegawa", "Hattori", "Hayakawa", "Hirano", "Hiraoka", "Honda", "Hori", "Ichikawa", "Ide", "Iida", "Ikeda", "Imai", "Inoue", "Ishida",
	"Iwasaki", "Kagawa", "Kamiya", "Kanzaki", "Katagiri", "Kawakami", "Kawamura", "Kikuchi", "Kimura", "Kinoshita", "Kitagawa", "Kobayashi",
	"Kodama", "Komatsu", "Kondō", "Kubo", "Kudō", "Kuroda", "Kuwabara", "Maeda", "Makino", "Maruyama", "Masuda", "Matsuda", "Matsumura",
	"Minami", "Miura", "Miyazaki", "Mochizuki", "Morikawa", "Morita", "Murakami", "Nagai", "Nakagawa", "Nakamura", "Nakano", "Narita",
	"Nishida", "Nishimura", "Noguchi", "Nomura", "Ogawa", "Okada", "Okamoto", "Ōno", "Ōta", "Saeki", "Saitō", "Sakai", "Sakamoto", "Sano",
	"Sasaki", "Satō", "Segawa", "Shibata", "Shimizu", "Shinohara", "Sugawara", "Sugimoto", "Suzuki", "Tachikawa", "Takagi", "Takahashi",
	"Takeda", "Tamura", "Tanabe", "Tani", "Terada", "Tokunaga", "Toyama", "Tsuchiya", "Uchida", "Ueda", "Umeda", "Wada", "Watanabe", "Yagi",
	"Yamada", "Yamaguchi", "Yamamoto", "Yamashita", "Yasuda", "Yokoyama", "Yoshida", "Abe", "Adachi", "Agawa", "Aihara", "Aizawa", "Akagi",
	"Akamatsu", "Akasaka", "Akita", "Amada", "Amemiya", "Anzai", "Aoyama", "Arakawa", "Araki", "Arima", "Asada", "Asai", "Asano", "Ashida",
	"Awaji", "Baba", "Bandō", "Chikamatsu", "Chō", "Daidōji", "Daigo", "Doi", "Ebara", "Egawa", "Eguchi", "Enomoto", "Fujii", "Fujimoto",
	"Fujinami", "Fujioka", "Fujisawa", "Fujishima", "Fujiwara", "Fukazawa", "Fukui", "Fukumoto", "Fukunaga", "Fukushima", "Funabashi",
	"Furuta", "Futaba", "Gotō", "Hagiwara", "Hamaguchi", "Hamano", "Hanada", "Hara", "Haruta", "Hashimoto", "Hata", "Hatano", "Hayama",
	"Hayashi", "Higa", "Higuchi", "Hino", "Hirai", "Hirata", "Hirose", "Hōjō", "Hongō", "Horie", "Horikawa", "Horiuchi", "Hosokawa", "Hosoya",
	"Ichihara", "Ichinose", "Iguchi", "Ihara", "Ikegami", "Ikeuchi", "Imamura", "Inaba", "Inagaki", "Ino", "Inoguchi", "Irie", "Isayama",
	"Ishibashi", "Ishiguro", "Ishii", "Ishimaru", "Ishiwata", "Isobe", "Itō", "Iwai", "Iwamoto", "Iwata", "Izumi", "Izumida", "Jinbo", "Jōno",
	"Kaga", "Kajiwara", "Kakimoto", "Kamata", "Kameda", "Kamei", "Kamio", "Kanai", "Kanazawa", "Kaneko", "Kanemoto", "Kano", "Karasawa",
	"Kasai", "Kashiwagi", "Katayama", "Katō", "Kawabata", "Kawada", "Kawaguchi", "Kawahara", "Kawai", "Kawano", "Kawashima", "Kayama",
	"Kazama", "Kido", "Kijima", "Kinugasa", "Kirishima", "Kishi", "Kishimoto", "Kita", "Kitamura", "Kitano", "Kiyohara", "Kobori", "Koga",
	"Koike", "Koizumi", "Kojima", "Komori", "Kōno", "Kosaka", "Koyama", "Kubota", "Kumagai", "Kurata", "Kurihara", "Kurokawa", "Kusakabe",
	"Kusano", "Machida", "Maki", "Mamiya", "Marui", "Masaki", "Mashiba", "Matsubara", "Matsui", "Matsukawa", "Matsunaga", "Matsuoka",
	"Matsushita", "Mikami", "Mimura", "Minamoto", "Mishima", "Mitsui", "Miwa", "Miyagi", "Miyahara", "Miyake", "Miyamoto", "Miyata", "Miyoshi",
	"Mizuno", "Mori", "Morimoto", "Morioka", "Morishita", "Motoyama", "Mukai", "Murai", "Murata", "Muto", "Nagano", "Nagase", "Nagata",
	"Naitō", "Nakai", "Nakajima", "Nakama", "Nakanishi", "Nakata", "Nakazawa", "Namba", "Narumi", "Natsume", "Negishi", "Niimi", "Ninomiya",
	"Nishikawa", "Nishino", "Nishiyama", "Niwa", "Noda", "Nogami", "Nonaka", "Nozaki", "Obara", "Ochiai", "Oda", "Ōhashi", "Ōishi", "Ōkawa",
	"Okazaki", "Ōki", "Okubo", "Ōmori", "Ōnishi", "Onodera", "Ōsawa", "Ōshima", "Ōtani", "Ōtsuka", "Ozaki", "Ozawa", "Sakaguchi", "Sakata",
	"Sakuma", "Sakurai", "Sanada", "Sawada", "Sawamura", "Seki", "Sekiguchi", "Sena", "Serizawa", "Shibuya", "Shiga", "Shimada", "Shimamura",
	"Shimazu", "Shinoda", "Shiota", "Shiraishi", "Sōma", "Sonoda", "Sudō", "Sugano", "Sugiura", "Sugiyama", "Sumida", "Suwa", "Tachibana",
	"Tada", "Tagawa", "Taguchi", "Takada", "Takai", "Takamura", "Takano", "Takasaki", "Takayama", "Takei", "Takemura", "Takeuchi", "Taki",
	"Tamaki", "Tanaka", "Taniguchi", "Tashiro", "Tateishi", "Terashima", "Tōdō", "Togashi", "Tokita", "Tominaga", "Tomita", "Toyoda", "Tsuda",
	"Tsujimura", "Tsukamoto", "Tsutsumi", "Uchiyama", "Uehara", "Ueno", "Umemura", "Uno", "Urakawa", "Usui", "Wakabayashi", "Washio", "Yabuki",
	"Yagami", "Yamagishi", "Yamaji", "Yamane", "Yamanouchi", "Yamazaki", "Yanagi", "Yasui", "Yokota", "Yonezawa", "Yoshii", "Yoshinaga",
	"Yuasa", "Akatani", "Aokawa", "Asagiri", "Fujinomiya", "Fuyutsuki", "Hanamura", "Haruyama", "Hayasaka", "Hikawa", "Ichijō", "Ishizuka",
	"Kamishiro", "Kasumigaoka", "Kazamatsuri", "Kirigaya", "Kitazawa", "Kotobuki", "Kuramochi", "Kusanagi", "Kuze", "Matsukaze", "Mikazuki",
	"Minazuki", "Mizusawa", "Momose", "Morisaki", "Murasame", "Nanase", "Narukami", "Nijō", "Oboro", "Ōkami", "Otonashi", "Rikudō", "Saotome",
	"Sasamori", "Shiina", "Shinonome", "Shiraki", "Sōda", "Suzumiya", "Takatsuki", "Tōjō", "Tsukishima", "Tsukumo", "Ukita", "Yagyū",
	"Yashiro", "Yukimura", "Yumemi", "Akechi", "Asahina", "Furuya", "Hanabusa", "Hisakawa", "Jūmonji", "Mogami", "Murakumo"]
const BB_ALIAS := ["$missions_red_fox$", "$missions_silent_hammer$", "$gear_mist_phantom$", "$missions_bonebreaker$", "$missions_night_crow$", "$missions_sand_scorpion$", "$missions_storm_fang$", "$missions_poison_rose$",
	"$missions_black_hook$", "$missions_burnt_face$", "$missions_iron_spider$", "$missions_blind_wolf$", "$missions_twin_blades$", "$missions_ash_demon$", "$missions_smiling_executioner$", "$missions_silent_snake$", "$missions_blood_rain$", "$missions_stone_heart$"]
const BB_CRIMES := ["$missions_robbed_village_treasury$", "$missions_ambushed_daimyos_caravan$", "$missions_stole_forbidden_scroll$", "$missions_burned_down_border_post$",
	"$missions_killed_three_chunin$", "$missions_fled_their_village_sold_secret$", "$missions_runs_smuggling_ring$", "$missions_kidnaps_merchants_for_ransom$",
	"$missions_poisoned_well_water$", "$missions_looted_temple$", "$missions_wounded_kages_bodyguard$", "$missions_lures_genin_into_traps_with$"]
const BB_RANKS := {"C": [500, 900, 35, 60, 2, "bandit"], "B": [1500, 2800, 70, 110, 3, "rogue"], "A": [4000, 7000, 120, 160, 3, "rogue"], "S": [12000, 20000, 180, 220, 4, "rogue"]}   # 2026-12-03 Discord: oyun sonunda para çok kolaydı (S av = görevin 10-15 katı) -> görevin 2-3 katı   # 2026-11-08 kullanıcı: "Bingo ezik" — S = Kage seviyesi, A/B/C buna göre   # dünya ölçeği: Güç 60 oyunun başı-ortası   # güç üst sınırı yok: S-rank'ın bir kısmı efsanevi (_bb_new)
const BB_VILLAGES := ["konoha", "suna", "kiri", "kumo", "iwa", "ame", "kusa", "taki", "oto"]
var _bb_spawned := {}   # id -> [boss, escorts..., camp]
var _bb_t := 0.0


func _bingo() -> Dictionary:
	var pr = Game.profile
	if not pr.has("bingo") or not pr["bingo"] is Dictionary:
		pr["bingo"] = {"list": [], "next": 1, "refresh": 900.0}
	return pr["bingo"]


func _bb_ranks() -> Array:
	return ["C", "C", "C", "C", "C", "C", "C", "B", "B", "B", "B", "B", "B", "A", "A", "A", "A", "S", "S", "S"]   # dünyanın dağılımı (oyuncu rütbesinden bağımsız)


func _bb_new(force_rank := "") -> Dictionary:
	var bb = _bingo()
	var rank: String = _bb_ranks().pick_random() if force_rank == "" else force_rank
	var rd: Array = BB_RANKS[rank]
	var vid: String = BB_VILLAGES.filter(func(x): return not Game.village(x).is_empty()).pick_random()
	var near: String = Game.world_info["villages"].pick_random()["id"]
	var hide = _spot(near, 250, 1100)
	var area = [hide[0] + randf_range(-300, 300), hide[1] + randf_range(-300, 300)]
	var crimes = BB_CRIMES.duplicate()
	crimes.shuffle()
	var lv = randi_range(int(rd[2]), int(rd[3]))
	if rank == "S" and randf() < 0.15:
		lv = randi_range(200, 350)   # efsanevi kaçak: oyuncu gücünden bağımsız, çok güçlü
	var e = {
		"id": int(bb["next"]), "name": "%s %s" % [BB_FAMILY.pick_random(), BB_GIVEN.pick_random()], "alias": BB_ALIAS.pick_random(),
		"village": vid, "rank": rank, "bounty": int(randi_range(int(rd[0]), int(rd[1])) / 50) * 50, "crimes": crimes.slice(0, 2 if rank in ["C", "B"] else 3),
		"element": ["katon", "suiton", "fuuton", "doton", "raiton"].pick_random(), "hide": hide, "area": area, "known": Kage.iz_alani(), "status": "alive", "tracked": false,   # element: 5 doğa eşit
		"level": lv, "hp": 260.0 + lv * 24.0, "power": LazyFx.g("Stats").npc_power(lv), "escorts": int(rd[4]), "escort_kind": rd[5],
		"look": {"gender": ["m", "m", "f"].pick_random(), "hair_style": ["uzun", "dağınık", "diken", "kısa", "atkuyruğu"].pick_random(),
			"hair": _hex([Color(0.08, 0.08, 0.1), Color(0.6, 0.6, 0.62), Color(0.55, 0.15, 0.12), Color(0.2, 0.25, 0.4)].pick_random()),
			"top": _hex([Color(0.2, 0.2, 0.24), Color(0.35, 0.15, 0.15), Color(0.25, 0.3, 0.25), Color(0.4, 0.35, 0.3)].pick_random()),
			"top2": _hex(Color(0.12, 0.12, 0.14)), "pants": _hex(Color(0.18, 0.18, 0.2)), "top_style": ["yakali", "uzun", "ceket"].pick_random(),
			"village": vid, "band": _hex(Color(0.2, 0.2, 0.25)), "band_style": "slashed", "mask": ["cloth", null, null].pick_random(),
			"face_mark": ["burun yarası", "yanak çizgisi", "yok"].pick_random(), "age": "adult"},
	}
	# kaçak ninja kıyafet seti: yırtık pelerin, eski yelek, çizik bant, yıpranmışlık
	e["look"].merge(LazyFx.g("Outfits").roll_hex("rogue", vid), true)
	e["look"]["band_style"] = "slashed"
	# S-rank: bazen içinde kuyruklu canavar taşıyan kaçak jinchūriki (canavarın kendi teknikleriyle savaşır)
	# (dinamik jinchūriki: canavar gerçekten o kişide — köyünden kaçan taşıyıcı; yenilince canavar serbest kalır)
	if rank == "S" and force_rank == "" and randf() < 0.35:
		var rh = TailedBeasts.take_rogue_host()
		if not rh.is_empty():
			_bb_host(e, String(rh["id"]), rh["host"])
	ClanWorld.decorate_bingo(e)   # bazen bir klanın kaçağı (gözleri alınabilir)
	if rank == "S" and not e.has("clan") and not e.has("beast") and randf() < 0.3:
		ClanWorld.legend_pack(e)   # nadir: efsanevi imza teknikleri (Rinnegan, Jinton, Kuroi Kaminari...)
	_bb_dress(e)
	bb["next"] = int(bb["next"]) + 1
	return e


## Kalıp kaçak da karakterine uyan gerçek bir set giyer (klan / doğa / köy); dünyadan gelen kişilerinki WorldPeople.rogue_dress
func _bb_dress(e: Dictionary) -> void:
	if e.has("set") or e.has("person_id") or e.has("legend") or e.has("beast") or e.has("self"):
		return
	var sid = LazyFx.g("Outfits").rogue_set(String(e.get("clan", "")), String(e["village"]), [String(e.get("element", ""))], e.get("nat", []), String(e["look"].get("gender", "m")) == "f", String(e["name"]))
	e["set"] = sid
	if sid == "":
		return
	var lk = _bb_look(e)
	lk.erase("keep_hair")
	var nl = ClanWorld._hexlook(LazyFx.g("Outfits").wear_set(lk, sid))
	nl["band_style"] = "slashed"
	e["look"] = nl


func _bb_host(e: Dictionary, id: String, h: Dictionary) -> void:
	e["beast"] = id
	e["name"] = String(h["name"])
	e["village"] = String(h["village"])
	e["level"] = maxi(maxi(int(e["level"]), int(h.get("level", 100))), 100)   # kaçak jinchūriki de en az Güç 100
	e["hp"] = 260.0 + int(e["level"]) * 24.0
	e["power"] = LazyFx.g("Stats").npc_power(int(e["level"]))
	e["look"]["gender"] = String(h.get("gender", "m"))
	e["look"]["village"] = e["village"]
	e["crimes"].append(Lang.f("missions_carries_tailed_beast_inside", {"info": Lang.head(String(LazyFx.g("BeastModels").INFO[id]["name"]), " — ")}))
	e["crimes"].append(Lang.f("friends_fled_from", {"who": Game.village(e["village"]).get("name", e["village"])}))


## Dünya olayı: köy taşıyıcısı kaçtı → S-rank Bingo girdisi
func add_rogue_jinchuriki(id: String, h: Dictionary) -> void:
	h["rogue"] = true
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id:
			return
	var e = _bb_new("S")
	e.erase("clan")
	_bb_host(e, id, h)
	_bingo()["list"].append(e)


func remove_rogue_jinchuriki(id: String) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id:
			x["status"] = "dead"
			x["tracked"] = false


## Sis'in kaçak kılıç ustası → Bingo girdisi (kılıç elinde; yenilince kılıç oyuncuya geçer)
func add_swordsman(id: String, h: Dictionary) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id:
			return
	var lv = int(h.get("level", 45))
	var e = _bb_new("S" if lv >= 46 else "A")
	e.erase("clan")
	e.erase("beast")
	e["mist_sword"] = id
	e["name"] = String(h.get("name", e["name"]))
	e["alias"] = (LazyFx.g("Swordsmen").INFO[id]["alias"] as Array).pick_random()
	e["village"] = "kiri"
	e["element"] = String(LazyFx.g("Swordsmen").INFO[id]["el"])
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = 1.3 + lv * 0.038
	e["bounty"] = int(lv * 90 / 50) * 50
	_bb_fit_rank(e)   # güç + ödül listeye girerken birlikte (kitap = sahne = yeniden yükleme, #84)
	e["look"]["village"] = "kiri"
	e["crimes"] = ["$missions_one_seven_swordsmen_mist_fled$", Lang.f("missions_carries_sword", {"sword_name": LazyFx.g("Swordsmen").sword_name(id)}), String(LazyFx.g("Swordsmen").INFO[id]["tech"])]
	_bingo()["list"].append(e)


## Efsane silah sahibi (WeaponHolders) → Bingo girdisi: silah elinde, silahın kombosuyla dövüşür; yenilince silah düşer
func add_weapon_holder(id: String, h: Dictionary) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("legend_weapon", "")) == id:
			return
	var lv = int(h.get("level", 45))
	var e = _bb_new("S" if lv >= 48 else "A")
	e.erase("clan")
	e.erase("beast")
	e.erase("mist_sword")
	for k in ["legend", "jutsu", "eye", "style", "nat", "wander"]:   # rastgele imza paketi silah sahibine karışmasın
		e.erase(k)
	e["legend_weapon"] = id
	e["name"] = String(h.get("name", e["name"]))
	e["alias"] = String(h.get("alias", e["alias"]))
	e["village"] = String(h.get("village", e["village"]))
	var el = String(WH.INFO[id]["el"])
	if el != "":
		e["element"] = el
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = 1.3 + lv * 0.038
	e["bounty"] = int(lv * 90 / 50) * 50
	_bb_fit_rank(e)   # güç + ödül listeye girerken birlikte (kitap = sahne = yeniden yükleme, #84)
	e["look"]["village"] = e["village"]
	e["look"]["gender"] = String(h.get("gender", "m"))
	for k in (WH.INFO[id].get("look", {}) as Dictionary):   # silahın tarzına uygun görünüş (Uchiha yakası, Kiri kimonosu...)
		e["look"][k] = WH.INFO[id]["look"][k]
	if WH.INFO[id].has("clan"):
		e["clan"] = String(WH.INFO[id]["clan"])
	e["crimes"] = [Lang.f("missions_rogue_from", {"who": Game.village(e["village"]).get("name", e["village"])}), Lang.f("missions_carries_weapon", {"weapon_name": WH.weapon_name(id)}), String(WH.INFO[id]["tech"])]
	_bingo()["list"].append(e)


func remove_swordsman(id: String) -> void:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id:
			x["status"] = "dead"
			x["tracked"] = false


func swordsman_spawned(id: String) -> bool:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("mist_sword", "")) == id and _bb_spawned.has(int(x["id"])):
			return true
	return false


## Kaçak taşıyıcı şu an oyuncunun yakınında mı (o sırada dünya olayıyla silinmesin)
func bingo_host_spawned(id: String) -> bool:
	for x in _bingo()["list"]:
		if x["status"] == "alive" and String(x.get("beast", "")) == id and _bb_spawned.has(int(x["id"])):
			return true
	return false



func _bingo_tick(dt: float) -> void:
	var bb = _bingo()
	LazyFx.g("Swordsmen").world_tick(dt)
	WH.state()   # efsane silah sahipleri (oyun başına bir kez üretilir)
	var lst: Array = bb["list"]
	_bb_spared_fix(lst)
	_bb_level_fix(bb)
	var alive = lst.filter(func(x): return x["status"] == "alive")
	bb["refresh"] = float(bb.get("refresh", 900.0)) - dt
	if alive.size() < 6 or float(bb["refresh"]) <= 0.0:
		if float(bb["refresh"]) <= 0.0:
			bb["refresh"] = 900.0
		if alive.size() < 8:
			# önce zaten kaçmış gerçek kişiler; liste boşaldı diye köylü ZORLA kaçırılmaz (eskiden her eksikte biri kaçıyordu: kaçış seli)
			var we = WorldPeople.bingo_from_world("", false)
			if we.is_empty():
				lst.append(_bb_new())
	if Game.player == null or Game.paused:
		return
	_bb_t -= dt
	if _bb_t > 0.0:
		return
	_bb_t = 0.5
	_bb_prune()
	var pp = Game.player.global_position
	for e in alive:
		var hp = Game.from_map(Vector2(e["hide"][0], e["hide"][1]))
		var d = Vector2(pp.x, pp.z).distance_to(Vector2(hp.x, hp.z))
		var sp = _bb_spawned.get(int(e["id"]))
		if sp != null and d > 450.0:
			# inceleme #80: eski saklanma noktasından değil canlı düşmanın yerinden ve dövüş durumundan karar ver (oyuncunun yanında
			# dövüşen kaçak, saklandığı yerden uzaklaştı diye silinmesin)
			var bl = sp[0] if (sp as Array).size() > 0 else null
			if is_instance_valid(bl) and not bl.dead:
				var dl = Vector2(pp.x, pp.z).distance_to(Vector2(bl.global_position.x, bl.global_position.z))
				if dl < 450.0 or (bl.target == Game.player and String(bl.state) != "idle" and dl < 900.0):
					d = 0.0
		if sp == null and d < 220.0:
			_bb_spawn(e, hp)
		elif sp != null and d > 450.0:
			for n in sp:
				if is_instance_valid(n):
					n.queue_free()
			_bb_spawned.erase(int(e["id"]))
		elif sp != null:
			var boss = sp[0]
			if is_instance_valid(boss) and not boss.dead:
				if not boss.get_meta("fled", false) and boss.hp < boss.max_hp * 0.3 and e["rank"] in ["B", "A", "S"]:
					_flee(boss)
				if boss.global_position.distance_to(pp) < 45.0:
					if Hud.boss == null or not is_instance_valid(Hud.boss):
						Hud.boss_bar(boss)
				if e.get("tracked", false):
					e["area"] = [Game.to_map(boss.global_position).x, Game.to_map(boss.global_position).y]
					e["known"] = 20.0


## Canlı av kaydı (_bb_spawned) yalnız "alive" girdiler ve geçerli düğümler için tutulur (inceleme #78/#79): hedef öldü / teslim
## edildi / bağışlandı / dışarıdan durumu değişti ya da düğümleri silindiyse (ana menü, sahne değişimi) anahtar düşer — quiet()
## sonsuza dek açık kalmaz, yeni oturumda yeniden doğar. Ceset / eskort düğümlerine dokunulmaz (ceset etkileşimi kalır).
func _bb_prune() -> void:
	if _bb_spawned.is_empty():
		return
	var live := {}
	for x in _bingo()["list"]:
		if String(x.get("status", "")) == "alive":
			live[int(x["id"])] = true
	for k in _bb_spawned.keys():
		var arr = _bb_spawned[k]
		var any_ok := false
		if arr is Array:
			for n in arr:
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					any_ok = true
					break
		if not live.has(int(k)) or not any_ok:
			_bb_spawned.erase(k)
		elif not is_instance_valid(arr[0]) or arr[0].is_queued_for_deletion():
			for n in arr:   # hedefin kendisi silinmiş, eskortlar kalmış: yaşayan hedef yeniden doğunca çift kopya olmasın
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					n.queue_free()
			_bb_spawned.erase(k)


## Oturum bitti (ana menü / kayıt yükleme): sahnedeki av düğümleri gidiyor, tablo boşalır
func bb_session_end() -> void:
	for k in _bb_spawned:
		var arr = _bb_spawned[k]
		if arr is Array:
			for n in arr:
				if is_instance_valid(n) and not n.is_queued_for_deletion():
					n.queue_free()
	_bb_spawned.clear()


## Kaydı rütbesinin güç aralığına çeker; güç, can ve ödül birlikte belirlenir (inceleme #84: kitapta Güç 50 / 4500 Ryō görünen S-rank
## silah sahibi doğarken Güç 200 oluyordu). Zaten aralıktaysa dokunmaz.
func _bb_fit_rank(e: Dictionary) -> void:
	var rr: Array = BB_RANKS.get(String(e.get("rank", "")), [])
	if rr.is_empty() or int(e["level"]) >= int(rr[2]):
		return
	var lv := randi_range(int(rr[2]), int(rr[3]))
	e["level"] = lv
	e["hp"] = 300.0 + lv * 28.0
	e["power"] = LazyFx.g("Stats").npc_power(lv)
	e["bounty"] = maxi(int(e.get("bounty", 0)), int(randi_range(int(rr[0]), int(rr[1])) / 50) * 50)


## Eski kayıt: rütbe aralığının altında kalan canlı kaçaklar BİR KEZ (sürüm bayrağıyla) rütbesine çekilir; sonradan eklenen girdiler
## (intikam katili vb. kendi gerçek gücüyle) dönüştürülmez
const BB_LV_V := 2
func _bb_level_fix(bb: Dictionary) -> void:
	if int(bb.get("lv_v", 0)) >= BB_LV_V:
		return
	bb["lv_v"] = BB_LV_V
	for x in bb["list"]:
		if String(x.get("status", "")) == "alive" and not x.get("org", false) and not x.get("self", false):
			_bb_fit_rank(x)


## Bağışlanıp dost olan kaçak (kampı olan dost kaydı) Bingo'da "alive" kalmışsa (eski kayıt): "spared" yap,
## sahadaki düşman kopyasını sil — aynı kişinin dost + düşman iki kopyası olmasın
func _bb_spared_fix(lst: Array) -> void:
	for x in lst:
		var fid = String(x.get("friend_id", ""))
		if x["status"] != "alive" or fid == "" or not LazyFx.g("Friends").all().get(fid, {}).has("lair"):
			continue
		x["status"] = "spared"
		x["tracked"] = false
		for n in _bb_spawned.get(int(x["id"]), []):
			if is_instance_valid(n):
				n.queue_free()
		_bb_spawned.erase(int(x["id"]))


func _bb_look(e: Dictionary) -> Dictionary:
	var lk = CharacterModel.default_look()
	for k in e["look"]:
		var v = e["look"][k]
		lk[k] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
	lk["keep_hair"] = true   # Bingo portresiyle sahadaki kişi aynı saçta
	return lk


func _bb_spawn(e: Dictionary, at: Vector3) -> void:
	var nodes = []
	var root = get_tree().current_scene
	nodes.append(null)
	# Bingo kaçağı YALNIZ dolaşır: kamp kurmaz, eskortu yoktur
	var a = Enemy.archetype("rogue", 0)
	a["respawn"] = false
	a["name"] = Lang.f("missions_alias_name", {"alias": e["alias"], "who": Lang.who(e)})
	var bb_rank = String(e.get("rank", "B"))
	# eski kayıt dönüşümü artık doğuşta değil, bir kez kitapta yapılır (_bb_level_fix): güç kitapta / sahnede / yüklemede aynı (#84)
	LazyFx.g("Stats").npc_ninja(a, int(e["level"]), {"C": 1.3, "B": 1.6, "A": 2.0, "S": 2.6}.get(bb_rank, 1.6))   # Bingo kaçağı = elit: rütbe çarpanı (S = Kage canı)
	if bb_rank in ["S", "A"]:
		a["power"] = LazyFx.g("Stats").npc_power(int(e["level"]))   # Kage gibi: rol yalnız cana, vuruş aynı Güç'teki ninjanınki (yoksa A, S'den sert vuruyordu)
	a["guard"] = 0.55
	a["sub"] = 0.4
	a["xp"] = int(e["level"]) * 30
	a["ryo"] = 0
	a["element"] = e["element"]
	a["jutsu"] = {"suiton": ["suiton_suikoudan", "suiton_suiryuudan"], "doton": ["doton_doryuusou", "doton_doryuheki"], "raiton": ["raiton_nagashi", "raiton_chidori"],
		"katon": ["katon_goukakyuu", "katon_housenka"], "fuuton": ["fuuton_shinkuu", "fuuton_daitoppa"]}.get(e["element"], [])
	# seviyesine uygun tam jutsu listesi (yol ninjaları gibi; eskiden yalnız iki temel jutsu biliyordu)
	for jid in Enemy.auto_jutsu("rogue", String(e["element"]), int(e["level"])):
		if not jid in a["jutsu"]:
			a["jutsu"].append(jid)
	a["skill"] = clampf(0.18 + int(e["level"]) * 0.0045, 0.3, 0.85)   # elit: aynı seviyedeki yol ninjasından biraz usta (A ~0.6, S ~0.8)
	a["look"] = _bb_look(e)
	if e.has("beast"):
		a["beast"] = e["beast"]
		a["name"] = Lang.f("missions_alias_name_extra", {"alias": e["alias"], "who": Lang.who(e), "extra": "Jinchūriki"})
		a["hp"] = (180.0 + int(e["level"]) * 18.0) * 1.8
	if e.has("mist_sword"):
		# Sis'in kılıç ustası: kılıcı elinde, kılıca özgü tekniklerle (Swordsmen.tick)
		LazyFx.g("BossStyles").dress(a, String(e.get("rank", "A")), int(e["id"]) * 7919, "kenjutsu")
		a["name"] = Lang.f("missions_swordsman_mist", {"alias": e["alias"], "who": Lang.who(e)})
		LazyFx.g("Swordsmen").dress(a, String(e["mist_sword"]))
	elif e.has("legend_weapon"):
		# efsane silah sahibi: silah elinde, silahın kombosuyla (KeyedCombos: AI aynı kombo)
		var wid = String(e["legend_weapon"])
		LazyFx.g("BossStyles").dress(a, String(e.get("rank", "A")), int(e["id"]) * 7919, "kenjutsu")
		a["name"] = Lang.f("missions_alias_name_extra", {"alias": e["alias"], "who": Lang.who(e), "extra": WH.weapon_name(wid)})
		var hlook = _bb_look({"look": WH.INFO[wid].get("look", {})})
		for k in (WH.INFO[wid].get("look", {}) as Dictionary):   # kıyafet stili silahın tarzını ezmesin
			a["look"][k] = hlook[k]
		if WH.INFO[wid].has("clan"):
			a["clan"] = String(WH.INFO[wid]["clan"])
		else:
			a["no_clan"] = true   # rastgele klan (Hoshigaki vb.) eklenmesin
		a["look"]["weapon_r"] = wid
		var wset: Array = WH.INFO[wid].get("set", [])
		if not wset.is_empty():   # hazine takımı: teknikleri sahip olduğu araçlarla (oyuncuyla aynı "own:" şartı)
			a["owns"] = wset.duplicate()
			var js: Array = a.get("jutsu", [])
			for x in ["kokinjo_shibari", "benihisago_kiroku", "kohaku_yobikake"]:
				if not x in js:
					js.append(x)
			a["jutsu"] = js
		if not wid in CharacterModel.ARM_WEAR:   # kolluk: eller boş, yumruk dövüşü (kılıç duruşu yok)
			a["kind_anim"] = "sword"
		a["guard"] = 0.45
	else:
		ClanWorld.bingo_arch(e, a)   # klan / efsane jutsuları
		if e.has("person_id"):
			a["skill"] = maxf(float(a.get("skill", 0.0)), float(LazyFx.g("BossStyles").RANK_SKILL.get(String(e.get("rank", "B")), 0.55)))   # dünyadan gerçek biri: kendi öğrendikleriyle dövüşür
		elif not e.has("beast") and String(a.get("clan", "")) == "":
			LazyFx.g("BossStyles").dress(a, String(e.get("rank", "B")), int(e["id"]) * 7919, String(e.get("style", "")))
		else:
			a["skill"] = maxf(float(a.get("skill", 0.0)), float(LazyFx.g("BossStyles").RANK_SKILL.get(String(e.get("rank", "B")), 0.55)))
	if String(a.get("clan", "")) == "":
		a["no_clan"] = true   # bingo kaydı kalıcı kimlik: doğarken rastgele klan (saç/isim) zarlanmasın — kitaptaki adam neyse o
	var b = Enemy.new()
	b.setup(a)
	b.set_meta("bingo_id", int(e["id"]))
	if String(e.get("rank", "")) in ["S", "A"]:
		b.set_meta("elite_boss", String(e.get("rank", "")))   # KageArts: klan modu + yarı canda kararlılık; S jutsu yağmurunda kilitlenmez
		if not e.has("beast") and not e.has("mist_sword") and not e.has("legend_weapon"):
			var vj = LazyFx.g("KageArts").village_jutsu(String(e.get("village", "konoha")), 4 if String(e["rank"]) == "S" else 2)
			for j in vj:
				if not j in b.arch["jutsu"]:
					(b.arch["jutsu"] as Array).push_front(j)
	root.add_child(b)
	if e.has("calinti"):   # ölen yakınından çaldığı gözler yüzünde: yenince geri alınır
		b.set_meta("calinti", e["calinti"])
		if (e["calinti"] as Dictionary).has("eye"):
			Eyes.give_enemy_eyes(b, int(e["calinti"]["eye"][0]), int(e["calinti"]["eye"][1]))
	var p = open_ground(at, 30.0)
	b.global_position = p
	b.home = p
	nodes[0] = b
	ClanWorld.after_bingo_spawn(e, b)
	_bb_spawned[int(e["id"])] = nodes
	Hud.msg(Lang.f("missions_bingo_book_somewhere_around_here", {"alias": e["alias"]}), Color(1, 0.75, 0.5))


func _bingo_killed(boss: Node) -> void:
	var id = int(boss.get_meta("bingo_id"))
	for e in _bingo()["list"]:
		if int(e["id"]) == id and e["status"] == "alive":
			e["status"] = "dead"
			e["tracked"] = false
			_bb_spawned.erase(id)   # canlı av bitti (ceset sahnede kalır); quiet() ve dünya olayları yeniden işler (#78)
			# pay (#85): oyuncu / çağırdığı / takım arkadaşı ödülü alır; bağımsız biri öldürdüyse ödül, ganimet, "oyuncu öldürdü" kaydı
			# ve ailenin öç zinciri yok (teslim / infaz yolları kill_credit koymaz: oyuncunundur)
			var credit := String(boss.get_meta("kill_credit", "player"))
			if credit == "npc":
				_bingo_died_elsewhere(e, boss)
				return
			Hud.banner("$missions_wanted_target_neutralized$", Lang.f("missions_ryo_bounty", {"alias": e["alias"], "who": Lang.who(e), "bounty": int(e["bounty"])}), Color(1, 0.8, 0.3))
			if not boss.has_meta("gave_up") or e.has("beast"):   # savaşı bırakan ölmez, yalnız ödülü kapanır
				WorldPeople.on_bingo_killed(e)
			LazyFx.g("KinDrama").on_bingo_killed(e)   # yakınının katiliyse: intikam
			if e.has("mist_sword"):   # kılıç ustası yenildi: kılıç oyuncuya geçer
				LazyFx.g("Swordsmen").claim(String(e["mist_sword"]))
			if e.has("legend_weapon"):   # efsane silah sahibi yenildi: silah düşer
				WH.claim(String(e["legend_weapon"]))
			if e.has("beast"):   # taşıyıcı yenildi: canavar bedeninden fışkırır
				var bid = String(e["beast"])
				var at = boss.global_position
				TailedBeasts.release_from_host_later(bid, at)   # kayıt ödülle birlikte şimdi, yalnız fışkırma 2.5 sn sonra (#66)
			if WorldAkatsuki.player_in():
				# kanon (Kakuzu'nun kasası): Akatsuki üyesinin ödül avı örgütü besler; yarısı kasaya, yarısı sana
				var cut := int(e["bounty"]) / 2
				var ad: Dictionary = WorldAkatsuki.D()
				ad["funds"] = int(ad.get("funds", 0)) + int(e["bounty"]) - cut
				Progress.add_ryo(cut)
				Hud.msg(Lang.f("missions_ryo_akatsuki_coffers_coffers_ryo", {"bounty": int(e["bounty"]) - cut, "funds": int(ad["funds"]), "cut": cut}), Color(0.9, 0.4, 0.4))
			else:
				Progress.add_ryo(int(e["bounty"]))
			var gid = LazyFx.g("Gear").random_legendary() if e["rank"] == "S" or (e["rank"] == "A" and randf() < 0.4) else LazyFx.g("Gear").random_reward(RANK_IDX.get(e["rank"], 1) + 1)
			if gid != "" and not LazyFx.g("Gear").item(gid).is_empty():
				LazyFx.g("Gear").grant(Game.profile, gid)
				Hud.msg(Lang.f("missions_loot_tab_equipment", {"gid": LazyFx.g("Gear").item(gid)["name"]}), Color(0.7, 0.9, 1.0))
			_rep(Progress.home(), REP_GAIN.get(e["rank"], 5) * 2)
			Game.save_soon()


## Bingo hedefini oyuncu tarafı dışında biri öldürdü: kayıt kapanır, taşıdığı canavar / silah dünyada kalır (oyuncuya geçmez)
func _bingo_died_elsewhere(e: Dictionary, boss: Node) -> void:
	Hud.msg(Lang.f("missions_died_at_someone_elses_hands", {"alias": e["alias"], "who": Lang.who(e)}), Color(0.85, 0.8, 0.7), 5.0)
	var pid := String(e.get("person_id", ""))
	if pid != "" and WorldPeople.all().has(pid) and WorldPeople.alive(WorldPeople.all()[pid]):
		WorldPeople._die(WorldPeople.all()[pid], "$missions_died_at_hands_another_ninja$")   # slain_by_player yok: ailesi oyuncudan öç peşine düşmez
	LazyFx.g("KinDrama").on_bingo_killed(e, false)   # yakınının katili öldü (senin elinle değil)
	if e.has("mist_sword"):   # kılıç Kirigakure'ye döner, yeni sahibiyle (avcı ninjaların yakaladığı kaçak gibi)
		var ss: Dictionary = LazyFx.g("Swordsmen").state()
		var sid := String(e["mist_sword"])
		if ss.has(sid):
			ss[sid] = {"state": "kiri", "name": LazyFx.g("Swordsmen")._name(), "level": randi_range(34, 58)}
	if e.has("legend_weapon"):   # efsane silah kaybolmaz: onu alan yeni bir sahip Bingo'ya girer
		var ws: Dictionary = WH.state()
		var wid := String(e["legend_weapon"])
		if ws.has(wid) and String(ws[wid].get("state", "")) == "holder":
			ws[wid] = WH._new_holder(wid)
			add_weapon_holder(wid, ws[wid])
	if e.has("beast"):
		TailedBeasts.release_from_host_later(String(e["beast"]), boss.global_position)
	Game.save_soon()


func _tracked_bounty() -> Dictionary:
	for e in _bingo()["list"]:
		if e.get("tracked", false) and e["status"] == "alive":
			return e
	return {}


## Bingo Kitabı girdileri (menü/diyalog için): look Color'a çevrilmiş kopyalar
func bingo_entries() -> Array:
	var own = Orgs.own_bingo_entry() if has_node("/root/Orgs") else {}
	var aka = Orgs.ro_bingo_entries() if has_node("/root/Orgs") else []
	if not own.is_empty():
		return [own] + _bingo_entries_raw() + aka
	return _bingo_entries_raw() + aka


func _bingo_entries_raw() -> Array:
	var out = []
	for e in _bingo()["list"]:
		_bb_dress(e)   # eski kayıttaki kaçak: seti yoksa şimdi giyer
		var x = e.duplicate(true)
		x["look"] = _bb_look(e)
		x["village_name"] = Game.village(e["village"]).get("name", e["village"])
		x["region"] = Game.region_name(Game.from_map(Vector2(e["area"][0], e["area"][1])))
		out.append(x)
	out.sort_custom(func(a, b): return (a["status"] == "alive") and not (b["status"] == "alive") or (a["status"] == b["status"] and int(a["bounty"]) > int(b["bounty"])))
	return out


## Kitaptaki bu kayıt izlenebilir mi: gerçek Bingo listesinde, canlı, örgüt / oyuncunun kendi kaydı değil (inceleme #81: kitapta
## oyuncunun kendi ödülü ve Akatsuki üyeleri eksi kimlikle görünüyor; track_bounty(-1) mevcut takibi siliyordu)
func bounty_trackable(id: int) -> bool:
	if id < 0:
		return false
	for e in _bingo()["list"]:
		if int(e["id"]) == id:
			return String(e.get("status", "")) == "alive" and not e.get("org", false) and not e.get("self", false)
	return false


## Takibi tek yerden değiştir (#88): tam olarak bir hedef işaretlenir, ok ona döner. Geçersiz hedefte mevcut takip bozulmaz.
func set_tracked(id: int) -> bool:
	if not bounty_trackable(id):
		return false
	for e in _bingo()["list"]:
		e["tracked"] = int(e["id"]) == id
	Game.profile["track"] = "bounty"   # aktif görev varken de ok kaçağı göstersin (L ile değiştirilir)
	return true


## Bir arananı haritada takip et (yalnız biri takip edilir)
func track_bounty(id: int) -> void:
	if not set_tracked(id):
		Hud.msg("$missions_this_entry_cant_be_tracked$", Color(1, 0.6, 0.45))
		return
	var t = _tracked_bounty()
	if not t.is_empty():
		Hud.msg(Lang.f("missions_tracking_estimated_area_map_l", {"alias": t["alias"]}), Color(1, 0.8, 0.5))


## Muhbirin bu kayıt için verebileceği (inceleme #82/#83): ok zaten gerçek saklanma yerini / kişiyi gösterir; muhbir yalnız haritadaki
## arama alanını daraltır. Kaçak sahnedeyse (yeri canlı biliniyor) ya da alan daha fazla daralmıyorsa ücret alınmaz.
## {"ok", "cost", "why" (olmuyorsa neden), "to" (yeni alan m)}
func informant_info(id: int) -> Dictionary:
	for e in _bingo()["list"]:
		if int(e["id"]) != id:
			continue
		var cost = maxi(50, int(int(e["bounty"]) * 0.05))
		if not bounty_trackable(id):
			return {"ok": false, "cost": cost, "why": "$missions_informant_knows_nothing_about_this$"}
		if _bb_spawned.has(id):
			return {"ok": false, "cost": cost, "why": "$missions_rogue_nearby_right_now_their$"}
		var nk := maxf(40.0, float(e["known"]) * 0.5)
		var na := Vector2(lerpf(e["area"][0], e["hide"][0], 0.55), lerpf(e["area"][1], e["hide"][1], 0.55))
		if float(e["known"]) - nk < 1.0 and Vector2(float(e["area"][0]), float(e["area"][1])).distance_to(na) < 5.0:
			return {"ok": false, "cost": cost, "why": Lang.f("missions_informant_knows_nothing_more_area", {"known": int(e["known"])})}
		return {"ok": true, "cost": cost, "why": "", "to": int(nk), "from": int(e["known"])}
	return {"ok": false, "cost": 0, "why": "$missions_entry_not_found$"}


## Muhbire sor: haritadaki arama alanı daralır ve gerçek saklanma yerine yaklaşır (ok değişmez)
func ask_informant(id: int) -> void:
	var inf := informant_info(id)   # ödeme anında yeniden: hedef ölmüş / kapanmış / yeri belli olabilir
	if not bool(inf["ok"]):
		Hud.msg(String(inf["why"]), Color(1, 0.7, 0.45))
		return
	for e in _bingo()["list"]:
		if int(e["id"]) != id:
			continue
		var cost := int(inf["cost"])
		if int(Game.profile["ryo"]) < cost:
			Hud.msg(Lang.f("missions_need_ryo_for_informant", {"cost": cost}), Color(1, 0.5, 0.4))
			return
		Progress.add_ryo(-cost)
		e["known"] = maxf(40.0, float(e["known"]) * 0.5)
		e["area"] = [lerpf(e["area"][0], e["hide"][0], 0.55), lerpf(e["area"][1], e["hide"][1], 0.55)]
		Hud.dialog("$missions_informant_2$", Lang.f("missions_was_last_seen_around_search", {"alias": e["alias"], "area": Game.region_name(Game.from_map(Vector2(e["area"][0], e["area"][1]))), "known": int(e["known"])}), [])
		return


## Muhbir düğmesinin yazısı: ne vereceği satın almadan önce açık (#83)
func informant_label(id: int) -> String:
	var inf := informant_info(id)
	if not bool(inf["ok"]):
		return Lang.f("missions_informant", {"why": String(inf["why"])})
	return Lang.f("missions_informant_ryo_map_area_m", {"cost": int(inf["cost"]), "from": int(inf["from"]), "to": int(inf["to"])})


## Aranıyor panosu / ninja menüsü için bağımsız Bingo Kitabı diyaloğu
func open_bingo_dialog() -> void:
	var ms = load("res://scripts/ui/menus.gd")
	if _script_has(ms, "bingo_book"):
		ms.call("bingo_book", get_tree().current_scene)
		return
	var opts = []
	for e in bingo_entries():
		if e["status"] != "alive":
			continue
		opts.append({"label": "[%s] «%s» %s — %d Ryō%s" % [e["rank"], e["alias"], e["name"], int(e["bounty"]), "$missions_tracking_2$" if e["tracked"] else ""],
			"cb": _bingo_detail.bind(int(e["id"])), "tip": ", ".join(WorldPeople.rank_crimes(e["crimes"]))})
	var dead = bingo_entries().filter(func(x): return x["status"] != "alive").size()
	Hud.dialog("$missions_bingo_book_wanted$", Lang.f("missions_rogue_ninja_criminals_with_bounties", {"dead": dead}), opts)


func _bingo_detail(id: int) -> void:
	for e in bingo_entries():
		if int(e["id"]) != id:
			continue
		var txt = Lang.f("missions_alias_village_rogue_threat_rank", {"alias": e["alias"], "village_name": e["village_name"], "rank": e["rank"], "level": int(e["level"]), "element": e["element"], "crimes": ", ".join(WorldPeople.rank_crimes(e["crimes"])), "region": e["region"], "known": int(e["known"]), "bounty": int(e["bounty"]), "rank2": "$missions_warning_tries_flee_when_about$" if e["rank"] in ["B", "A", "S"] else ""})
		if e.get("org", false) or e.get("self", false) or not bounty_trackable(id):
			# Akatsuki / kendi kaydın: izlenemez
			Hud.dialog("%s" % e["name"], txt + "\n\n" + "$missions_red_clouds_cannot_be_tracked$", [{"label": "$missions_back_list$", "cb": open_bingo_dialog}])
			return
		Hud.dialog("%s" % e["name"], txt, [
			{"label": "$missions_track_mark_map$", "cb": func(): track_bounty(id)},
			{"label": informant_label(id), "cb": func(): ask_informant(id)},
			{"label": "$missions_back_list$", "cb": open_bingo_dialog}])
