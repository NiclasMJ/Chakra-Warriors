class_name PupilSquad
extends Node
## Jōnin hoca olarak kendi genin takımın (kanon: Kakashi - Takım 7, Asuma - Takım 10). Jōnin olunca köy sana üç genin verir.
## Öğrencilerin kalıcı Friends kaydıdır (pu_0..pu_2): köyde görünürler, sohbet/hediye/idman (Friends sistemi) — rolleri "pupil".
## - Göreve götür: D/C/B görevlerinde peşinden gelir, yanında savaşırlar (GeninSquad'ın eşlik mantığı).
## - Gelişim: kendi seviyeleri (pupil_lv) birikir — görev (D+0.6, C+1.2, B+2), idman maçı (+0.8), öğrettiğin teknikler.
## - Teknik öğret: bildiğin, öğretilebilir (klan/göz/yasak/yol değil) ve onların seviyesine uygun bir tekniği verirsin; savaşta kullanırlar.
## - Seviye 22'yi geçen öğrenci Chūnin olur (rütbesi değişir, yelek giyer).

const MISSION_GAIN := {"D": 0.6, "C": 1.2, "B": 2.0}
const SPAR_GAIN := 0.8
const CHUNIN_LV := 22.0
const RETURN_T := 40.0

var members: Array = []    # [{"id": "pu_0", "node": Enemy, "down": float}]
var t := 0.0
var _mkey := ""
var _mdone := 0


static func pr() -> Dictionary:
	return Game.profile


static func data() -> Dictionary:
	return pr().get("pupils", {}) if not pr().is_empty() else {}


static func ids() -> Array:
	var d = data()
	return (d.get("ids", ["pu_0", "pu_1", "pu_2"]) as Array) if d is Dictionary else ["pu_0", "pu_1", "pu_2"]


## Takımda hâlâ öğrenci olan (genin, yaşayan, köyde) üye mi
static func _in_team(f: Dictionary) -> bool:
	return not f.is_empty() and f.get("pupil", false) and int(f.get("rank", 0)) < 1 and String(f.get("status", "")) == ""


## Chūnin olan öğrenci takımdan ayrılır (kanon: Takım 7 / Takım 10 chūnin olunca dağılır); hepsi ayrılınca köy hocaya yeni üç genin verir.
## 2026-12-10 Discord: üç genin chūnin olduktan sonra da D/C görevlerine takım olarak gelmeye devam ediyordu
static func _check_grad() -> void:
	var d = data()
	if d.is_empty() or String(d.get("state", "")) != "active":
		return
	var fs: Dictionary = LazyFx.g("Friends").all()
	var left := 0
	for id in ids():
		var f: Dictionary = fs.get(id, {})
		if not f.is_empty() and f.get("pupil", false) and int(f.get("rank", 0)) >= 1:
			f["pupil"] = false
			f["ex_pupil"] = true
			f["title"] = "$misc_former_student_chunin$"
		if _in_team(f):
			left += 1
	if left == 0:
		d["state"] = "graduated"
		d["gen"] = int(d.get("gen", 0)) + 1
		form(true)


## Şu an yanında öğrenci takımı var mı
static func active_team() -> bool:
	return not data().is_empty() and String(data().get("state", "")) == "active"


## Takımı bırak: öğrenciler köyde kalır, göreve gelmez; Kage'den ya da mezuniyetten yeni takım alınabilir
static func release() -> void:
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in ids():
		var f: Dictionary = fs.get(id, {})
		if f.get("pupil", false):
			f["pupil"] = false
			f["student"] = false
			f["ex_pupil"] = true
			f["title"] = "$misc_former_student$"
	pr()["sensei"] = false
	if not data().is_empty():
		data()["state"] = "released"


## Akademiden alınan mezunlar takımın olur (Friends._take_team): göreve gelen takım tek, eskisi ayrılır
static func adopt(nids: Array) -> void:
	if active_team():
		release()
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in nids:
		var f: Dictionary = fs[id]
		f["pupil"] = true
		f["role"] = "spar"
		if not f.has("pupil_lv"):
			f["pupil_lv"] = 6.0 + randf() * 2.0
		if not f.has("taught"):
			f["taught"] = []
	pr()["pupils"] = {"state": "active", "follow": true, "missions": 0, "ids": nids.duplicate(), "gen": int(data().get("gen", 0))}
	pr()["sensei"] = true


## Eski kayıt: akademiden alınıp boşta kalan son üç öğrenci takıma bağlanır (yalnız tanıdık listesine giriyorlardı)
static func _heal_old() -> void:
	var d := data()
	if d.is_empty() or d.has("bag") or not pr().get("sensei", false):
		return
	d["bag"] = true
	var fs: Dictionary = LazyFx.g("Friends").all()
	var bos := []
	for id in fs:
		var f: Dictionary = fs[id]
		if f.get("student", false) and not f.get("pupil", false) and int(f.get("rank", 0)) < 1 and String(f.get("status", "")) == "" and Lang.src(String(f.get("title", ""))) == "Öğrencin":
			bos.append(id)
	if bos.size() >= 3:
		adopt(bos.slice(bos.size() - 3))
		data()["bag"] = true


## Takımı kur (Jōnin olunca; eski kayıtta Jōnin ama takımı yoksa yüklemede sessizce)
static func form(announce: bool) -> void:
	var p = pr()
	if p.is_empty() or int(p.get("rank", 0)) < 3 or Orgs.is_rogue():
		return
	var prev: Dictionary = p.get("pupils", {})
	if not prev.is_empty() and String(prev.get("state", "")) != "graduated":
		return
	var gen := int(prev.get("gen", 0))
	var nids: Array = ["pu_0", "pu_1", "pu_2"] if gen == 0 else ["pu_%d_0" % gen, "pu_%d_1" % gen, "pu_%d_2" % gen]
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	var hairs = [Color(0.3, 0.2, 0.12), Color(0.08, 0.08, 0.1), Color(0.95, 0.8, 0.25), Color(0.75, 0.25, 0.15), Color(0.9, 0.55, 0.7), Color(0.2, 0.3, 0.6), Color(0.85, 0.85, 0.88)]
	var tops = [Color(0.3, 0.45, 0.35), Color(0.6, 0.25, 0.2), Color(0.2, 0.3, 0.55), Color(0.85, 0.55, 0.2), Color(0.45, 0.3, 0.55), Color(0.2, 0.2, 0.22)]
	var styles = ["kısa", "uzun", "kase", "dağınık", "topuz", "diken", "atkuyruğu"]
	var els = ["katon", "suiton", "fuuton", "doton", "raiton"]
	els.shuffle()
	var vid = Progress.home()
	var clans = []
	for cc in Data.clans:
		if cc != "none" and not cc in Progress.UNPLAYABLE_CLANS and vid in Data.clans[cc].get("villages", []) and not WorldPeople.clan_extinct(String(cc), vid):
			clans.append(cc)
	var fs = LazyFx.g("Friends").all()
	var names = []
	for i in 3:
		var female = rng.randf() < 0.45
		var nm = ChuninExam.gen_name(female, rng)
		var clan = String(clans[rng.randi() % clans.size()]) if not clans.is_empty() and rng.randf() < 0.5 else ""
		var look = {"gender": "f" if female else "m", "hair_style": styles[rng.randi() % styles.size()], "hair": hairs[rng.randi() % hairs.size()], "top": tops[rng.randi() % tops.size()], "age": "teen"}
		fs[nids[i]] = {"name": nm.split(" ")[-1], "role": "spar", "ninja": true, "look": LazyFx.g("Friends")._ser(look), "bond": 15, "village": vid, "party": false,
			"last_talk": 0.0, "element": els[i], "clan": clan, "eye": [0, 0], "rank": 0, "family": LazyFx.g("Friends")._family(clan, female, 0), "status": "", "log": [],
			"news": "", "title": "$friends_student$", "pupil": true, "pupil_lv": 6.0 + rng.randf_range(0.0, 2.0), "taught": []}
		names.append(nm.split(" ")[-1])
	p["pupils"] = {"state": "active", "follow": bool(prev.get("follow", true)), "missions": 0, "ids": nids, "gen": gen}
	if announce and gen > 0:
		Hud.dialog(Kage.sozcu(), Lang.f("misc_all_students_now_wear_chunin", names), [])
	elif announce:
		Hud.dialog(Kage.sozcu(), Lang.f("misc_jonin_now_im_giving_three", names), [])
	else:
		Hud.msg(Lang.f("misc_genin_team_can_take_them", names), Color(0.7, 0.95, 0.7), 7.0)


# ------------------------------------------------------------------ dost menüsü seçenekleri (Friends._friend_opts çağırır)
static func options(id: String) -> Array:
	var f: Dictionary = LazyFx.g("Friends").all().get(id, {})
	if not f.get("pupil", false) or String(f.get("status", "")) != "":
		return []
	var d = data()
	var opts = []
	var fol = bool(d.get("follow", true))
	opts.append({"label": "$misc_team_from_now_come_with$" if not fol else "$misc_team_ill_go_missions_alone$", "cb": func():
		d["follow"] = not fol
		Hud.msg(Lang.f("misc_students", {"fol": ("$misc_will_come_with_d_c$" if not fol else "$misc_will_stay_village$")}), Color(0.7, 0.95, 0.7))})
	opts.append({"label": "$misc_im_letting_team_go$", "cb": func():
		release()
		Hud.dialog(String(f["name"]), "$misc_we_wont_forget_what_taught_us$", [])})
	opts.append({"label": "$misc_let_me_teach_technique$", "cb": func(): _teach_menu(id)})
	opts.append({"label": Lang.f("misc_how_progress_power_techniques", {"pupil_lv": int(f.get("pupil_lv", 6)), "taught": (f.get("taught", []) as Array).size()}), "cb": func():
		Hud.dialog(String(f["name"]), Lang.f("misc_my_power_thanks_i_get", {"pupil_lv": int(f.get("pupil_lv", 6)), "pupil_lv2": ("$misc_i_became_chunin$" if int(f.get("rank", 0)) >= 1 else Lang.f("misc_im_power_away_from_becoming", {"pupil_lv": maxi(0, int(CHUNIN_LV) - int(f.get("pupil_lv", 6)))}))}), [])})
	return opts


static func _teach_menu(id: String) -> void:
	var f: Dictionary = LazyFx.g("Friends").all()[id]
	var taught: Array = f.get("taught", [])
	var lv = float(f.get("pupil_lv", 6.0))
	var opts = []
	for jid in pr().get("learned", []):
		if jid in taught or not LazyFx.g("GeninSquad")._teachable(String(jid)):
			continue
		var j: Dictionary = Data.jutsu.get(jid, {})
		if j.is_empty() or int(j.get("level", 1)) > int(lv) + 6:
			continue   # öğrencinin seviyesinin çok üstü: henüz kaldıramaz
		var jel = String(j.get("element", ""))
		if jel != "" and jel != String(f.get("element", "")):
			continue   # kendi doğası olmayan ninjutsu öğrenemez
		opts.append({"label": "%s [%s]" % [String(j["name"]), String(j.get("canon_rank", "?"))], "tip": String(j.get("desc", "")), "cb": func():
			taught.append(jid)
			f["taught"] = taught
			f["pupil_lv"] = lv + 0.3
			LazyFx.g("Friends").add_bond(id, 3, true)
			LazyFx.g("Journal").add(Lang.f("misc_taught_technique", {"who": Lang.who(f), "who2": Lang.head(String(j["name"]), " (")}), "milestone")
			Hud.dialog(String(f["name"]), "$misc_i_watched_teacher_once_more$", [])})
		if opts.size() >= 8:
			break
	if opts.is_empty():
		Hud.dialog(String(f["name"]), Lang.f("misc_theres_nothing_can_teach_right", {"element": LazyFx.g("Elements").NAMES.get(String(f.get("element", "")), "—"), "level": int(lv)}), [])
		return
	opts.append({"label": "$akatsuki_later$", "cb": func(): pass})
	Hud.dialog(String(f["name"]), "$misc_which_technique_will_show_teacher$", opts)


## İdman maçı bitti (Friends._spar_end): öğrenci gelişir
static func on_spar(id: String, player_won: bool) -> void:
	var f: Dictionary = LazyFx.g("Friends").all().get(id, {})
	if not f.get("pupil", false) and not f.get("child", false) and not f.get("ex_pupil", false):   # eski öğrencin de idmanla gelişir
		return
	_grow(f, SPAR_GAIN + (0.2 if not player_won else 0.0))


static func _grow(f: Dictionary, amt: float) -> void:
	var before = float(f.get("pupil_lv", 6.0))
	var nv = before + amt
	f["pupil_lv"] = nv
	var every := 5.0 if Game.has_meta("time_skip") else 1.0   # zaman atlamada konsol dolmasın: 5 Güçte bir
	if int(nv / every) > int(before / every):
		Hud.msg(Lang.f("misc_improved_power", {"who": Lang.who(f), "n": int(nv)}), Color(0.7, 0.95, 0.7))
	chunin_check(f)


## Güç 22'yi NASIL geçtiyse geçsin Chūnin olur. Eskiden yalnız görev / idman anında bakılıyordu: teknik öğretirken geçen, ya da
## akademiden 22 üstü mezun olan çocuk 70 Güç'te bile Genin kalıyordu (2026-12-23 Discord). Eski kayıtlar da düzelir.
static func chunin_check(f: Dictionary) -> void:
	if not f.get("pupil", false) and not f.get("child", false):
		return
	if float(f.get("pupil_lv", 6.0)) >= CHUNIN_LV and int(f.get("rank", 0)) < 1 and String(f.get("status", "")) == "":
		f["rank"] = 1
		f["title"] = "$misc_student_chunin$" if not f.get("child", false) else String(f.get("title", "")) + " (Chūnin)"
		Hud.banner(Lang.f("misc_became_chunin", {"who": String(f["name"]).to_upper()}), "$misc_student_put_chunin_vest$" if not f.get("child", false) else "$misc_child_put_chunin_vest$", Color(0.7, 0.95, 0.7))
		LazyFx.g("Journal").add(Lang.f("misc_my_student_became_chunin", {"who": Lang.who(f)}), "milestone")


## Savaşçı arketipi: Friends.arch öğrencinin kendi seviyesini (pupil_lv) ve öğrendiği teknikleri kullanır (idman maçıyla aynı)
static func arch_of(f: Dictionary) -> Dictionary:
	return LazyFx.g("Friends").arch(f)


## Emrinde bir genin takımı var mı (jōnin ve üstü, kaçak değil)
static func has_team() -> bool:
	return String(data().get("state", "")) == "active" and int(pr().get("rank", 0)) >= 3 and not Orgs.is_rogue()


## Takım bu rütbedeki göreve gelir mi: yalnız D/C/B (öğrencileri A/S'ye götürmezsin)
static func comes_on(rank: String) -> bool:
	return has_team() and bool(data().get("follow", true)) and rank in MISSION_GAIN


## Birlikte bitirilen görevin öğrencilere kazandırdığı. mul: tecrübe payı (zaman atlamada kısa süren görev daha az öğretir)
static func reward(rank: String, mul := 1.0) -> void:
	for id in ids():
		var f: Dictionary = LazyFx.g("Friends").all().get(id, {})
		if _in_team(f):
			_grow(f, float(MISSION_GAIN.get(rank, 0.6)) * mul)
			if mul >= 1.0 or randf() < mul:
				LazyFx.g("Friends").add_bond(id, 3, true)
	data()["missions"] = int(data().get("missions", 0)) + 1


# ------------------------------------------------------------------ dünyada eşlik
func _active() -> bool:
	if Game.player == null or not is_instance_valid(Game.player):
		return false
	var m = Missions.active()
	if m.is_empty() or not comes_on(String(m.get("rank", ""))):
		return false
	if Exams.cur != "" or int(ChuninExam.stage) != 0:
		return false
	if Interiors.inst and Interiors.inst.inside != "":
		return false
	return true


func _spawn(id: String) -> Node:
	var f: Dictionary = LazyFx.g("Friends").all()[id]
	var e = Enemy.new()
	e.setup(arch_of(f))
	e.team = "player"
	e.set_meta("teammate", true)
	e.set_meta("respawn", false)
	e.set_meta("friend_id", id)
	get_tree().current_scene.add_child(e)
	if e.nameplate:
		e.nameplate.modulate = Color(0.55, 1.0, 0.6)
	var pp = Game.player.global_position
	var back = -Game.player.face_dir() if Game.player.has_method("face_dir") else Vector3.BACK
	var q = pp + back * 4.0 + back.cross(Vector3.UP) * randf_range(-3.0, 3.0)
	q.y = Game.ground_height(q.x, q.z)
	e.global_position = q
	e.home = q
	FX.smoke_puff(q + Vector3.UP, 0.8, 10)
	return e


func _despawn_all() -> void:
	for m in members:
		var n = m.get("node")
		if n != null and is_instance_valid(n):
			n.queue_free()
	members.clear()


func _process(dt: float) -> void:
	if Game.paused or pr().is_empty():
		return
	t -= dt
	if t > 0.0:
		return
	t = 0.4
	if int(pr().get("rank", 0)) >= 3 and not pr().has("pupils"):
		form(false)
	_heal_old()
	_check_grad()
	_mission_end_tick()
	for m0 in members.duplicate():   # chūnin olan / takımdan ayrılan üye görevden çekilir
		if not _in_team(LazyFx.g("Friends").all().get(m0["id"], {})):
			var n0 = m0["node"]
			if n0 != null and is_instance_valid(n0):
				FX.smoke_puff(n0.global_position + Vector3.UP, 0.8, 10)
				n0.queue_free()
			members.erase(m0)
	if not _active():
		if not members.is_empty():
			_despawn_all()
		return
	if members.is_empty():
		for id in ids():
			if _in_team(LazyFx.g("Friends").all().get(id, {})):
				members.append({"id": id, "node": null, "down": 0.0})
	var pp = Game.player.global_position
	var i = 0
	for m in members:
		var n = m["node"]
		if n != null and is_instance_valid(n) and not n.is_dead():
			var off = Vector3(cos(i * 2.1 + 2.4), 0, sin(i * 2.1 + 2.4)) * 3.5
			off = LazyFx.g("TakimDuzen").yer(i, off)
			LazyFx.g("TakimDuzen").adim(n, i)
			n.home = pp + off
			if LazyFx.g("Friends").geride(n, pp):
				var q = pp + off
				q.y = Game.ground_height(q.x, q.z)
				n.global_position = q
				n.target = null
			elif n.target == null:
				n.wander_to = pp + off
		elif n != null and (not is_instance_valid(n) or n.is_dead()):
			m["node"] = null
			m["down"] = RETURN_T
			Hud.msg(Lang.f("misc_was_wounded_fell_back_theyll", {"id": Lang.who(LazyFx.g("Friends").all()[m["id"]])}), Color(1, 0.75, 0.5))
		elif float(m["down"]) > 0.0:
			m["down"] = float(m["down"]) - 0.4
		else:
			m["node"] = _spawn(m["id"])
		i += 1


## Öğrencilerle gidilen görev başarıyla bitince gelişirler (görev sayacı artmışsa başarı)
func _mission_end_tick() -> void:
	var m = Missions.active()
	var tot = 0
	for k in pr().get("missions_done", {}):
		tot += int(pr()["missions_done"][k])
	if not m.is_empty() and not members.is_empty():
		_mkey = String(m.get("rank", ""))
		if _mdone == 0:
			_mdone = tot + 1
		return
	if _mkey != "" and m.is_empty():
		if tot >= _mdone:
			reward(_mkey)
			Hud.msg("$misc_students_returned_from_mission_with$", Color(0.7, 0.95, 0.7), 4.0)
		_mkey = ""
		_mdone = 0
