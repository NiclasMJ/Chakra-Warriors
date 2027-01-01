class_name WorldKin
extends ScenePoser
## Dünya ninjalarının aile hayatı (WorldPeople üstünde; hepsi yaşanan veriden, kalıp yok).
## · Evlenirler (aynı köy), çocukları olur; çocuk büyüyünce akademiden mezun olup GERÇEK bir dünya ninjası olur
##   (klanı, saçı, gözü, doğası anne-babasından) — köyün yeni nesli artık bu çocuklardır.
## · Ölüm aileye dokunur: eş, çocuk, anne-baba, kardeş yas tutar (yas: kaçış / uyanış sistemlerini besler).
## · İntikam: bir dünya ninjasını SEN öldürürsen yakınları bunu unutmaz; biri köy dışında karşına çıkar.
## · Köyde görünür: evli çiftler çocuklarıyla gezer (durup konuşur, çocuğun saçını okşar, çocuk etraflarında koşar);
##   konuşursan kendi hayatlarını anlatırlar. Mezarlıkta yakınını kaybeden biri mezar başında diz çöker.

const KID_GROW := 12.0 * Aging.YEAR      # sn (oyun süresi): doğumdan mezuniyete
const KID_WALK := 1200.0      # bu yaştan sonra anne-babasıyla gezmeye çıkar

static var walk: WorldKin
static var mourner: WorldKin
static var _av_t := 0.0
static var _walk_t := 6.0
static var auto := true        # test: döngüyü elle sürmek için kapatılır
static var force_moment := -1

var mode := ""            # "walk" | "mourn"
var vid := ""
var a: Node3D
var b: Node3D
var kid: Node3D
var pa := {}
var pb := {}
var busy := false
var _alive := true


static func D() -> Dictionary:
	var d = WorldPeople.data()
	if not d.has("kids"):
		d["kids"] = {}
		d["kid_seq"] = 0
		d["avengers"] = []
	return d


static func P(id) -> Dictionary:
	return WorldPeople.get_p(String(id))


static func _ok(p: Dictionary) -> bool:
	return not p.is_empty() and WorldPeople.alive(p) and not WorldPeople.is_rogue(p) and not p.get("missing", false)


static func spouse_of(p: Dictionary) -> Dictionary:
	return P(p.get("spouse", ""))


static func kids_of(p: Dictionary) -> Array:
	var o = []
	for k in D()["kids"].values():
		if String(k["fa"]) == String(p["id"]) or String(k["mo"]) == String(p["id"]):
			o.append(k)
	return o


## Yakınlar: [[kişi, "eşi" / "oğlu" / "kızı" / "babası" / "annesi" / "kardeşi"], ...] (ölenin gözünden)
static func relatives(p: Dictionary) -> Array:
	var o = []
	var sp = spouse_of(p)
	if not sp.is_empty():
		o.append([sp, "eşi"])
	for cid in p.get("children", []):
		var c = P(cid)
		if not c.is_empty():
			o.append([c, "kızı" if c["female"] else "oğlu"])
	var pars: Array = p.get("parents", [])
	for i in pars.size():
		var q = P(pars[i])
		if not q.is_empty():
			o.append([q, "annesi" if q["female"] else "babası"])
			for sid in q.get("children", []):
				var s = P(sid)
				if not s.is_empty() and String(s["id"]) != String(p["id"]) and not o.any(func(x): return String(x[0]["id"]) == String(s["id"])):
					o.append([s, "kardeşi"])
	return o


# ====================================================================== hayat (WorldPeople._life çağırır)
static func life(p: Dictionary) -> void:
	if not _ok(p) or String(p.get("spouse", "")).begins_with("fam:"):   # senin soyundan biriyle evli (Lineage)
		return
	var sp = spouse_of(p)
	if not sp.is_empty() and not WorldPeople.alive(sp):
		p["spouse"] = ""
		p["widow"] = true
		sp = {}
	if sp.is_empty():
		if int(p["rank"]) >= 1 and randf() < (0.12 if p.get("widow", false) else 0.5):
			_marry(p)
	elif _ok(sp) and p["female"] and kids_of(p).size() + (p.get("children", []) as Array).size() < 3 and randf() < 0.5:
		_birth(sp, p)


static func _marry(p: Dictionary) -> void:
	var pars: Array = p.get("parents", [])
	var c = WorldPeople.all().values().filter(func(q): return _ok(q) and String(q["village"]) == String(p["village"]) and bool(q["female"]) != bool(p["female"]) 		and String(q.get("spouse", "")) == "" and String(q["id"]) != String(p["id"]) and not String(q["id"]) in pars and not String(p["id"]) in (q.get("parents", []) as Array) 		and (pars.is_empty() or pars != (q.get("parents", []) as Array)))
	if c.is_empty():
		return
	var q: Dictionary = c.pick_random()
	p["spouse"] = String(q["id"])
	q["spouse"] = String(p["id"])
	p.erase("widow")
	q.erase("widow")
	WorldPeople.log_event(p, Lang.f("friends_married_2", {"text": Lang.who(q)}))
	WorldPeople.log_event(q, Lang.f("friends_married_2", {"text": Lang.who(p)}))


static func _birth(fa: Dictionary, mo: Dictionary) -> void:
	var d = D()
	d["kid_seq"] = int(d["kid_seq"]) + 1
	var fem = randf() < 0.5
	var dom: Dictionary = fa if randf() < 0.55 else mo
	var oth: Dictionary = mo if is_same(dom, fa) else fa
	var clan = String(dom["clan"]) if String(dom["clan"]) != "" else String(oth["clan"])
	var sur = String(fa["name"]).split(" ")[0] if clan == "" else ""
	var nm = WorldPeople.fresh_name(clan, fem, sur)
	var dl: Dictionary = dom.get("look", {})
	var ol: Dictionary = oth.get("look", {})
	var lk = {}
	for key in ["hair", "eye", "skin"]:
		lk[key] = (dl if randf() < 0.6 else ol).get(key, dl.get(key))
	var fpar: Dictionary = dl if randf() < 0.5 else ol   # yüz hatları anne ya da babadan
	lk["face_cut"] = CharacterModel.face_cut_of(fpar)
	var k = {"id": "k%d" % int(d["kid_seq"]), "name": nm, "female": fem, "fa": String(fa["id"]), "mo": String(mo["id"]), "village": String(mo["village"]),
		"clan": clan, "age": 0.0, "el": String(((dom["els"] as Array) + (oth["els"] as Array)).pick_random()), "look": lk}
	d["kids"][k["id"]] = k
	WorldPeople.log_event(fa, Lang.f("friends_had_named", {"text": nm, "text2": "kızı" if fem else "oğlu"}))
	WorldPeople.log_event(mo, Lang.f("friends_had_named", {"text": nm, "text2": "kızı" if fem else "oğlu"}))


## Dünya turu (90 sn'de bir): çocuklar büyür; mezun olan gerçek bir genin olur
static func world_tick(dt: float) -> void:
	var d = D()
	for kid_id in d["kids"].keys():
		var k: Dictionary = d["kids"][kid_id]
		k["age"] = float(k.get("age", 0.0)) + dt
		if float(k["age"]) >= KID_GROW:
			d["kids"].erase(kid_id)
			_graduate(k)


static func _graduate(k: Dictionary) -> void:
	var vid2 = String(k["village"])
	if Game.village(vid2).is_empty():
		return
	var p = WorldPeople.new_person(vid2, 0)
	Aging.set_years(p, 12.0)
	p["female"] = bool(k["female"])
	p["clan"] = "" if (WorldPeople.clan_extinct(String(k["clan"]), vid2) or LazyFx.g("VillageFall").siege(vid2)) else String(k["clan"])   # yok olmuş klan geri gelmez
	p["name"] = String(k["name"])
	p["els"] = [String(k["el"])]
	p["nat"] = []
	p["level"] = randi_range(12, 26)
	p["parents"] = [String(k["fa"]), String(k["mo"])]
	var ek = int(ClanWorld.EYE_KIND.get(String(p["clan"]), 0))
	p["eye"] = [ek, 1] if ek == 2 or ek == 3 or (ek == 1 and randf() < 0.3) else [0, 0]
	var lk = WorldPeople._make_look(p)
	for key in ["hair", "eye", "skin", "face_cut"]:
		if (k.get("look", {}) as Dictionary).get(key) != null:
			lk[key] = k["look"][key]
	p["look"] = lk
	p["jutsu"] = []
	WorldPeople._learn(p)
	p["log"] = []
	WorldPeople.log_event(p, "$family_graduated_from_academy_2$")
	for par_id in p["parents"]:
		var q = P(par_id)
		if q.is_empty():
			continue
		if not q.has("children"):
			q["children"] = []
		q["children"].append(String(p["id"]))
		if WorldPeople.alive(q):
			WorldPeople.log_event(q, Lang.f("family_graduated_from_academy", {"female": "Kızı" if p["female"] else "Oğlu", "who": Lang.who(p)}))


## Ölüm (WorldPeople._die çağırır): aile yas tutar; seni sorumlu tutarlarsa intikam yemini
static func on_death(p: Dictionary) -> void:
	var by_player = p.get("slain_by_player", false)
	for r in relatives(p):
		var q: Dictionary = r[0]
		if not WorldPeople.alive(q):
			continue
		if p.get("natural", false):   # yaşlılık: yalnız kayda geçer
			WorldPeople.log_event(q, Lang.f("family_died_2", {"inverse": _inverse(r[1], p), "who": Lang.who(p)}))
			continue
		q["grief"] = true
		# yasın ağırlığı (2026-11-25): çocuğunu kaybeden en ağır, kardeş / eş, sonra ebeveynini kaybeden
		var gw = float({"babası": 1.0, "annesi": 1.0, "kardeşi": 0.9, "eşi": 0.9, "oğlu": 0.8, "kızı": 0.8}.get(String(r[1]), 0.7))
		q["grief_w"] = maxf(float(q.get("grief_w", 0.0)), gw)
		# kanon: Uchiha'nın gözü büyük kaybın acısıyla uyanır / güçlenir (yalnız "en yakını" değil, bütün aile)
		if String(q.get("clan", "")) == "uchiha":
			var qe: Array = q.get("eye", [0, 0])
			if int(qe[0]) == 0 and randf() < gw:
				q["eye"] = [1, 1]
				WorldPeople.log_event(q, Lang.f("family_awakened_sharingan_pain_death", {"who": Lang.who(p)}))
				WorldPeople._learn(q)
			elif int(qe[0]) == 1 and int(qe[1]) < 3 and gw >= 0.9:
				q["eye"] = [1, int(qe[1]) + 1]
				WorldPeople.log_event(q, Lang.f("family_grief_death_strengthened_their_sharingan", {"who": Lang.who(p)}))
		# r[1] ölenin gözünden ("oğlu"): yakının kaydına tersinden yazılır
		WorldPeople.log_event(q, Lang.f("family_died_2", {"inverse": _inverse(r[1], p), "who": Lang.who(p)}))
		if by_player and not String(q["id"]) in D()["avengers"]:
			q["vendetta"] = String(p["name"])
			q["vendetta_rel"] = _inverse(r[1], p)
			D()["avengers"].append(String(q["id"]))
	if String(p.get("spouse", "")) != "":
		var sp = spouse_of(p)
		if not sp.is_empty():
			sp["spouse"] = ""
			sp["widow"] = true
			sp["late"] = String(p["id"])   # rahmetli eşi: mezarı başında onu anar
	# küçük çocuklar: öbür ebeveynle kalır (ikisi de öldüyse köy büyütür; kayıt sürer)


## "oğlu" (ölenin oğlu) -> yakının ağzından ölen kim: "Babası" / "Annesi"
static func _inverse(rel: String, dead: Dictionary) -> String:
	match rel:
		"eşi": return "Eşi"
		"oğlu", "kızı": return "Annesi" if dead["female"] else "Babası"
		"babası", "annesi": return "Kızı" if dead["female"] else "Oğlu"
	return "Kardeşi"


## Yakının ağzından, sana: "babamı", "eşimi"...
static func _my(rel: String) -> String:
	return {"Eşi": "$world_my_spouse$", "Annesi": "annemi", "Babası": "$family_my_father$", "Kızı": "$world_my_daughter$", "Oğlu": "$world_my_son$", "Kardeşi": "$world_my_sibling$"}.get(rel, "$world_my_loved_one$")


# ====================================================================== her kare (WorldPeople._process çağırır)
static func tick(dt: float) -> void:
	if Game.player == null or Game.profile.is_empty():
		return
	_avenger_tick(dt)
	_walk_t -= dt
	if _walk_t <= 0.0:
		_walk_t = 4.0
		_walk_tick()


static func _village_at(pos: Vector3) -> String:
	var m = Game.to_map(pos)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) * 0.92:
			return String(v["id"])
	return ""


# ------------------------------------------------------------------ intikam
static func _avenger_tick(dt: float) -> void:
	var av: Array = D()["avengers"]
	if av.is_empty():
		return
	_av_t += dt
	if _av_t < float(D().get("av_next", 300.0)):
		return
	var pl = Game.player
	if Missions.quiet() or pl.hp <= 0.0 or pl.get("scene_hold") or Interiors.inst == null or Interiors.inst.inside != "" or _village_at(pl.global_position) != "":
		return
	_av_t = 0.0
	D()["av_next"] = randf_range(900.0, 1500.0)
	var id = String(av[0])
	av.remove_at(0)
	var q = P(id)
	if q.is_empty() or not WorldPeople.alive(q):
		return
	spawn_avenger(q)


static func spawn_avenger(q: Dictionary) -> Node:
	var pl = Game.player
	var at = Missions.open_ground(pl.global_position + pl.face_dir() * 26.0, 14.0)
	var ar = WorldPeople.arch_of(q, "rogue" if WorldPeople.is_rogue(q) else ("jonin" if int(q["rank"]) >= 2 else "chunin"))
	var e = Enemy.new()
	e.setup(ar)
	Game.player.get_tree().current_scene.add_child(e)
	WorldPeople.after_spawn(e, q)
	e.global_position = at
	e.home = at
	e.team = "enemy"
	var who = String(q.get("vendetta", "birini"))
	var rel = String(q.get("vendetta_rel", ""))
	Combat.popup_text(at + Vector3.UP * 2.3, Lang.f("family_took_from_me_today_youll", {"who": String(Game.profile.get("name", "")), "rel": Lang.cap(_my(rel))}), Color(1.0, 0.5, 0.45))
	Hud.msg(Lang.f("family_stood_before_killed_was_their", {"who": Lang.who(q), "who2": who, "annesiydi": {"Eşi": "$family_spouse_3$", "Annesi": "annesiydi", "Babası": "$family_father$", "Kızı": "$family_daughter_3$", "Oğlu": "$family_son_3$", "Kardeşi": "$family_sibling$"}.get(rel, "$family_relative$")}), Color(1.0, 0.6, 0.5), 8.0)
	WorldPeople.log_event(q, Lang.f("family_settle_accounts_for_came_before", {"who": who, "who2": String(Game.profile.get("name", ""))}))
	return e


# ------------------------------------------------------------------ köyde gezen aile
static func _walk_tick() -> void:
	var pl = Game.player
	var vid2 = _village_at(pl.global_position)
	var day = not HomeLife.night()
	if is_instance_valid(walk):
		if walk.vid != vid2 or not day or not _ok(walk.pa) or not _ok(walk.pb) or (is_instance_valid(walk.a) and walk.a.global_position.distance_to(pl.global_position) > 95.0):
			walk.leave()
		return
	if vid2 == "" or not day or Interiors.inst == null or Interiors.inst.inside != "" or Missions.quiet():
		return
	var cp = couple_in(vid2)
	if cp.is_empty():
		return
	start_walk(cp[0], cp[1], vid2)


## Köyde evli, sağ bir çift (çocuğu gezecek yaşta olan önce)
static func couple_in(vid2: String) -> Array:
	var best = []
	var plain = []
	# yürüyecek yaşta çocuğu olan ebeveynler bir kez çıkarılır (2026-12-17 ölçüm: her adayda bütün çocuk listesi taranıyordu,
	# köyde 4 sn'de bir 130-150 ms donma)
	var walk_par := {}
	for k in D()["kids"].values():
		if float(k["age"]) >= KID_WALK:
			walk_par[String(k["fa"])] = true
			walk_par[String(k["mo"])] = true
	for p in WorldPeople.all().values():
		if String(p["village"]) != vid2 or p["female"] or not _ok(p):
			continue
		var sp = spouse_of(p)
		if not _ok(sp):
			continue
		if WorldDay.away(p) or WorldDay.hurt(p) or WorldDay.away(sp) or WorldDay.hurt(sp) or WorldDay.staged(String(p["id"])) != null or WorldDay.staged(String(sp["id"])) != null:
			continue   # biri görevde / hastanede / köyde başka işte
		if walk_par.has(String(p["id"])):
			best.append([p, sp])
		else:
			plain.append([p, sp])
	if not best.is_empty():
		return best.pick_random()
	return plain.pick_random() if not plain.is_empty() else []


static func start_walk(p1: Dictionary, p2: Dictionary, vid2: String, at = null) -> WorldKin:
	var s = WorldKin.new()
	s.mode = "walk"
	s.vid = vid2
	s.pa = p1
	s.pb = p2
	walk = s
	Game.player.get_tree().current_scene.add_child(s)
	s._spawn_family(at)
	return s


static func _villager(p: Dictionary, at: Vector3, lines: Array) -> Villager:
	var m = Villager.new()
	m.role = "walker"
	var lk = WorldPeople.look_of(p)
	lk["age"] = "adult"
	m.look_extra = lk
	m.display_override = String(p["name"])
	m.lines_override = lines
	# model sahne dışında aşamalı kurulur (2026-12-17 ölçüm: gezinen aile her doğuşta 134-152 ms donduruyordu)
	await _staged(m)
	if Game.player == null or not is_instance_valid(Game.player):
		m.free()
		return null
	Game.player.get_tree().current_scene.add_child(m)
	at.y = Game.ground_height(at.x, at.z)
	m.global_position = at
	m.home = at
	m.goal = at
	m.set_physics_process(false)
	WorldDay.on_stage(p, m, "takim")   # aynı kişi köyde ikinci kez doğmasın; tanışılabilir
	return m


## Kişinin modelini arka planda / karelere yayarak kurar (klan sakinleriyle aynı yol: CharacterModel.staged_model)
static func _staged(m: Villager) -> void:
	m.plan_look()
	if Game.player == null or not is_instance_valid(Game.player):
		return
	var pm = await CharacterModel.staged_model(Game.player, m.look)
	if pm != null:
		m.model = pm


## Kendi hayatından cümleler (kayıttan)
static func lines_of(p: Dictionary) -> Array:
	var o = []
	var sp = spouse_of(p)
	if not sp.is_empty():
		o.append(Lang.f("family_i_married_walking_like_this", {"who": Lang.who(sp, true)}))
	for k in kids_of(p):
		var kn = String(k["name"]).split(" ")[-1]
		if float(k["age"]) < KID_WALK:
			o.append(Lang.f("family_still_very_small_today_theyre", {"text": Lang.who(k, true)}))
		else:
			o.append(Lang.f("family_starts_academy_next_year_they", {"text": Lang.who(k, true)}))
	for cid in p.get("children", []):
		var c = P(cid)
		if c.is_empty():
			continue
		if WorldPeople.alive(c):
			o.append(Lang.f("family_now_one_feels_proud", {"who": Lang.who(c, true), "rank": Lang.low(WorldPeople.RANK_NAMES[int(c["rank"])])}))
		else:
			o.append(Lang.f("family_didnt_return_from_mission_my", {"who": Lang.who(c, true)}))
	if o.is_empty():
		o.append("$family_village_calm_today_one_must$")
	return o


func _spawn_family(at) -> void:
	var pl = Game.player
	var base: Vector3
	if at is Vector3:
		base = at
	else:
		var ang = randf() * TAU
		base = Missions.open_ground(pl.global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(26.0, 38.0), 18.0)
		if _village_at(base) != vid:
			base = Missions.open_ground(pl.global_position + pl.face_dir() * 22.0, 14.0)
	# aile üyeleri ayrı karelerde kurulur (2026-12-02 ölçüm: üç model aynı karede 546 ms donma)
	a = await _villager(pa, base, lines_of(pa))
	if not _alive_ok() or a == null:
		return
	b = await _villager(pb, base + Vector3(0.8, 0, 0), lines_of(pb))
	if not _alive_ok() or b == null:
		return
	var ks = kids_of(pa).filter(func(k): return float(k["age"]) >= KID_WALK)
	if not ks.is_empty():
		await get_tree().process_frame
		if not _alive_ok():
			return
		var k: Dictionary = ks.pick_random()
		kid = Villager.new()
		kid.role = "kid"
		var lk = CharacterModel.default_look()
		lk.merge(Outfits.roll("kid", vid), true)
		var kl: Dictionary = k.get("look", {})
		for key in kl:
			var v = kl[key]
			if v != null:
				lk[key] = Color.html(v) if v is String and v.length() == 6 and v.is_valid_hex_number() else v
		lk["gender"] = "f" if k["female"] else "m"
		lk["hair_style"] = String(ClanWorld.clan_look(String(k["clan"]), "genin", vid, bool(k["female"]), "child").get("hair_style", "diken"))
		if CharacterModel.CLAN_FACE_PAINT.has(String(k["clan"])):
			lk["face_paint"] = CharacterModel.CLAN_FACE_PAINT[String(k["clan"])]
		lk["age"] = "child"
		lk["keep_hair"] = true
		kid.look_extra = lk
		kid.display_override = String(k["name"])
		var par = "$talk_my_father$" if randf() < 0.5 else "$talk_my_mother$"
		kid.lines_override = [Lang.f("family_showed_me_how_hold_kunai", {"par": par}), Lang.f("family_ill_be_ninja_too_like", {"par": par}), "$family_theyll_buy_me_dango_they$"]
		await _staged(kid)
		if not _alive_ok():
			kid.free()
			kid = null
			return
		get_tree().current_scene.add_child(kid)
		kid.global_position = base + Vector3(0.4, 0, 0.9)
		kid.global_position.y = Game.ground_height(kid.global_position.x, kid.global_position.z)
		kid.home = kid.global_position
		kid.goal = kid.global_position
		kid.set_physics_process(false)
	if auto:
		_loop()


func _alive_ok() -> bool:
	return is_inside_tree() and not is_queued_for_deletion()


func leave() -> void:
	_alive = false
	if walk == self:
		walk = null
	if mourner == self:
		mourner = null
	for n in [a, b, kid]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	queue_free()


func _exit_tree() -> void:
	_alive = false
	if walk == self:
		walk = null
	if mourner == self:
		mourner = null


func _process(dt: float) -> void:
	_apply_poses(dt)


func _make(n: Node3D, s: Dictionary) -> Dictionary:
	if String(s["k"]) == "pat":   # çocuğun saçını okşar
		var o: Node3D = s.get("with")
		var arms = []
		if is_instance_valid(o):
			var fd = _fd(n)
			var right = fd.cross(Vector3.UP).normalized()
			var k = smoothstep(0.0, 0.5, float(s["t"]))
			var top = _bone(o, "Head") + Vector3.UP * 0.2 * o.model.age_scale + right * sin(float(s["t"]) * 7.0) * 0.07
			var rest = _bone(n, "RightUpperArm") + Vector3.DOWN * 0.5
			arms = _ik(n, "Right", rest.lerp(top, k), 8.0)
		return {"arms": arms, "fL": HALF, "fR": OPEN, "spine": 10.0, "neck": 18.0}
	return super._make(n, s)


func _ok_nodes() -> bool:
	return _alive and is_instance_valid(a) and is_instance_valid(b)


## Oyuncu yanlarındaysa (konuşuyor olabilir) dururlar
func _player_near() -> bool:
	return is_instance_valid(a) and Game.player.global_position.distance_to(a.global_position) < 3.2


func _loop() -> void:
	await _wait(0.6)
	while _ok_nodes():
		# yürüyüş
		var ang = randf() * TAU
		var tgt = Missions.open_ground(a.global_position + Vector3(cos(ang), 0, sin(ang)) * randf_range(12.0, 22.0), 10.0)
		if _village_at(tgt) != vid:
			await _wait(0.5)
			continue
		await _stroll(tgt)
		if not _ok_nodes():
			return
		# durak: küçük bir an
		await _moment()
		if not _ok_nodes():
			return


func _stroll(tgt: Vector3) -> void:
	var t0 := 0.0
	var hop := 0.0
	while _ok_nodes() and t0 < 40.0:
		var dt = get_process_delta_time()
		var to = tgt - a.global_position
		to.y = 0
		if to.length() < 0.6:
			break
		if _player_near():
			for n in [a, b, kid]:
				if n != null and is_instance_valid(n):
					_oyna(n, "idle", 0.3)
					_look_at(n, Game.player.global_position, 0.1)
			await get_tree().process_frame
			continue
		t0 += dt
		var dir = to.normalized()
		var side = dir.cross(Vector3.UP)
		_turn(a, atan2(-dir.x, -dir.z), dt * 6.0)
		a.global_position += dir * 1.25 * dt
		a.global_position.y = Game.ground_height(a.global_position.x, a.global_position.z)
		_oyna(a, "walk", 0.25, 0.85)
		# eşi yanında
		var want_b = a.global_position + side * 0.75
		var tb = want_b - b.global_position
		tb.y = 0
		_turn(b, atan2(-dir.x, -dir.z), dt * 6.0)
		b.global_position += tb.limit_length(1.6 * dt)
		b.global_position.y = Game.ground_height(b.global_position.x, b.global_position.z)
		_oyna(b, "walk", 0.25, 0.85)
		# çocuk önde koşturur, geri döner
		if kid != null and is_instance_valid(kid):
			hop += dt
			var lead = 1.6 + sin(hop * 0.9) * 1.3
			var want_k = a.global_position + dir * lead + side * (0.35 + sin(hop * 1.7) * 0.9)
			var tk = want_k - kid.global_position
			tk.y = 0
			if tk.length() > 0.15:
				_turn(kid, atan2(-tk.x, -tk.z), dt * 9.0)
				kid.global_position += tk.limit_length(2.6 * dt)
				_oyna(kid, "run" if tk.length() > 0.8 else "walk", 0.2, 0.75)
			kid.global_position.y = Game.ground_height(kid.global_position.x, kid.global_position.z)
		await get_tree().process_frame


func _moment() -> void:
	for n in [a, b, kid]:
		if n != null and is_instance_valid(n):
			_oyna(n, "idle", 0.3)
	var has_kid = kid != null and is_instance_valid(kid)
	var kind = force_moment if force_moment >= 0 else randi() % (4 if has_kid else 2)
	match kind:
		0:   # karı koca yüz yüze konuşur
			_look_at(a, b.global_position)
			_look_at(b, a.global_position)
			_oyna(a, "talk", 0.3)
			_say(a, ["$family_what_should_we_cook_this$", "$family_i_have_guard_duty_tomorrow$", "$family_do_remember_we_met_here$"].pick_random(), 3.0)
			await _wait(3.0)
			if not _ok_nodes():
				return
			_oyna(a, "idle", 0.3)
			_oyna(b, "talk", 0.3)
			_say(b, ["$family_as_like_ill_stop_by$", "$family_guard_duty_again_fine$", "$family_as_if_id_ever_forget$"].pick_random(), 3.0)
			await _wait(3.0)
		1:   # yan yana durup köyü seyrederler
			var fd = _fd(a)
			_look_at(b, b.global_position + fd * 4.0)
			_pose(b, "stretch", {"anim": "idle"})
			await _wait(2.6)
			if not _ok_nodes():
				return
			_clear_pose(b)
			_say(b, ["$family_what_lovely_weather_today$", "$family_village_growing_do_notice$"].pick_random(), 2.8)
			await _wait(2.6)
		2:   # baba çocuğun saçını okşar
			var kp = a.global_position + _fd(a) * 0.55
			await _go_w(kid, kp, 2.4)
			if not _ok_nodes() or not is_instance_valid(kid):
				return
			_look_at(kid, a.global_position)
			_look_at(a, kid.global_position)
			_pose(a, "pat", {"anim": "idle", "with": kid})
			var a_f = a.get("look") is Dictionary and String(a.look.get("gender", "m")) == "f"   # anneyse "Anne!" (eskiden her ebeveyne "Baba!")
			_say(kid, ["$family_mom_put_me_shoulders$" if a_f else "$family_dad_put_me_shoulders$", "$family_i_trained_today_too$"].pick_random(), 2.8)
			await _wait(3.0)
			if not _ok_nodes():
				return
			_clear_pose(a)
			_say(a, ["$family_well_done_but_first_youll$", "$family_slow_down_little_ninja$"].pick_random(), 2.8)
			await _wait(2.6)
		3:   # çocuk etraflarında koşar, anne seslenir
			var c0 = (a.global_position + b.global_position) * 0.5
			_look_at(b, kid.global_position)
			var t0 := 0.0
			var a0 = randf() * TAU
			while t0 < 4.5 and _ok_nodes() and is_instance_valid(kid):
				var dt = get_process_delta_time()
				t0 += dt
				var ang = a0 + t0 * 1.7
				var want = c0 + Vector3(cos(ang), 0, sin(ang)) * 1.9
				var tk = want - kid.global_position
				tk.y = 0
				_turn(kid, atan2(-tk.x, -tk.z), dt * 10.0)
				kid.global_position += tk.limit_length(3.4 * dt)
				kid.global_position.y = Game.ground_height(kid.global_position.x, kid.global_position.z)
				_oyna(kid, "run", 0.2, 0.8)
				_look_at(b, kid.global_position, 0.1)
				if t0 > 1.2 and t0 - dt <= 1.2:
					_pose(b, "wave", {"anim": "idle"})
					_say(b, ["$family_slow_down_youll_fall$", "$family_dont_wander_off_come_here$"].pick_random(), 2.6)
				await get_tree().process_frame
			if not _ok_nodes():
				return
			_clear_pose(b)
			if is_instance_valid(kid):
				_oyna(kid, "idle", 0.3)
				_pose(kid, "cheer", {"anim": "idle"})
				await _wait(1.4)
				if is_instance_valid(kid):
					_clear_pose(kid)
	for n in [a, b]:
		if is_instance_valid(n):
			_clear_pose(n)


# ------------------------------------------------------------------ mezar başında yas tutan yakın
## Yasını tuttuğu ölüler (rahmetli eşi dahil: ölümle evlilik bağı kaydı kapandığı için yakın listesinde görünmez)
static func _lost(p: Dictionary) -> Array:
	var o = relatives(p).filter(func(r): return not WorldPeople.alive(r[0]))
	var lt = P(p.get("late", ""))
	if not lt.is_empty() and not WorldPeople.alive(lt):
		o.append([lt, "eşi"])
	return o


## Mezarlık kurulurken çağrılır: o köyde yakınını kaybetmiş biri varsa onun taşı başında diz çöker (taşta ölenin adı)
static func mourn_at(vid2: String, gy: Node3D) -> void:
	if is_instance_valid(mourner):
		mourner.leave()
	var c = WorldPeople.all().values().filter(func(p): return _ok(p) and String(p["village"]) == vid2 and p.get("grief", false) and not _lost(p).is_empty())
	if c.is_empty():
		return
	var p: Dictionary = c.pick_random()
	var dead: Array = _lost(p).pick_random()
	var s = WorldKin.new()
	s.mode = "mourn"
	s.vid = vid2
	s.pa = p
	mourner = s
	gy.add_child(s)
	var dn = String(dead[0]["name"])
	var slot = gy.global_position + Vector3(9.0, 0, -1.8)   # son sıranın köşe taşı
	var own = (gy.stones as Dictionary).get(String(dead[0]["id"]))   # tanıdığınsa adlı taşı zaten var: onun başında (ikinci taş yok)
	if own is Vector3:
		slot = gy.global_position + own
	var l = Label3D.new()
	l.visible = not own is Vector3
	l.text = dn
	l.font_size = 30
	l.pixel_size = 0.004
	l.outline_size = 6
	l.modulate = Color(0.95, 0.92, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.visibility_range_end = 14.0
	s.add_child(l)
	l.global_position = Vector3(slot.x, Game.ground_height(slot.x, slot.z) + 2.0, slot.z)
	# dead[1] p'nin gözünden ("oğlu" = p'nin oğlu)
	var mine = {"eşi": "$family_my_spouse$", "oğlu": "$talk_my_son$", "kızı": "$talk_my_daughter$", "babası": "$talk_my_father$", "annesi": "$talk_my_mother$", "kardeşi": "$family_my_sibling_2$"}.get(String(dead[1]), "$family_my_relative$")
	var first = Lang.f("family_lies_here", {"mine": mine, "who": dn})
	if String(p.get("vendetta", "")) == dn:
		first += "$family_i_know_took_them_from$"
	s.a = await _villager(p, slot + Vector3(0, 0, 1.05), [first, "$family_i_come_every_week_theres$", "$family_they_say_gravestones_dont_talk$"])
	if s.a == null or not is_instance_valid(s) or not s.is_inside_tree():
		if is_instance_valid(s.a):
			s.a.queue_free()
		return
	s._look_at(s.a, slot + Vector3(0, 0, -0.2))
	s._pose(s.a, "clap", {"anim": "idle", "sit": "seiza"})
