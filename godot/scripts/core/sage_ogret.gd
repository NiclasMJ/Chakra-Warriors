extends Node
## Öğrenciye / çocuğa Sennin modu öğretme (2026-12-31 oyuncu Nid): kanondaki gibi yalnız bilen öğretir, büyük chakra rezervi ister,
## fazla doğa enerjisi taşa çevirir (hoca omzuna vurup uyandırır: Fukasaku - Naruto). Yer: Şelale Ülkesi'ndeki Gizli Şelale ya da
## sözleşme diyarı. Oyuncunun kendi eğitimiyle aynı ölçü: %85-100 arasında denge, üç kez.

const HIZ := 0.11             # oyuncunun kendi eğitimindeki hız
const TAS_HAK := 3            # bir oturumda bu kadar taşlaşma: beden dinlenmek ister
const DINLEN_S := 600.0
const RENK := Color(1.0, 0.8, 0.3)

static var inst: Node = null

var id := ""
var tur := "kurbağa"
var n: Villager = null
var e := 0.0
var tas := 0.0
var tas_n := 0
var dalga := 2.0      # sonraki / süren nefes dalgası
var dalgada := false
var bitis := -1.0
var isaret := false
var tutuyor := false


static func T(s: String) -> String: return LazyFx.g("Lang").t(s)


static func guc_sarti() -> int:
	return int(LazyFx.g("Modes").POWER_NEED["sage"])


## Oyuncunun öğretebileceği bilgelik ("" = kendisi bilmiyor)
static func bilgim(istenen := "") -> String:
	if Game.player == null or Game.player.combat == null or Game.player.combat.modes == null:
		return ""
	var l: Array = Game.player.combat.modes.sage_contracts()
	if l.is_empty():
		return ""
	return istenen if istenen in l else String(l[0])


static func ogrenci_mi(f: Dictionary) -> bool:
	return (f.get("pupil", false) or f.get("ex_pupil", false) or f.get("child", false)) and String(f.get("status", "")) == ""


## İlişkiler penceresindeki seçenek
static func options(fid: String) -> Array:
	var f: Dictionary = Friends.all().get(fid, {})
	if not ogrenci_mi(f) or bilgim() == "" or f.has("sage"):
		return []
	if f.get("sage_yol", false):
		return [{"label": Lang.tf("misc_sage_training_well_meet_falls_3", {"n": int(f.get("sage_deneme", 0))}), "cb": func():
			Hud.dialog(String(f["name"]), "$misc_ill_waiting_hidden_falls_talk_sage$", [])}]
	return [{"label": "$misc_let_teach_sage_mode$", "cb": func(): _teklif(fid)}]


static func _teklif(fid: String) -> void:
	var f: Dictionary = Friends.all()[fid]
	var g := int(float(f.get("pupil_lv", 6.0)))
	if g < guc_sarti():
		Hud.dialog(String(f["name"]), Lang.tf("misc_natural_energy_would_crush_small_chakra", {"n": guc_sarti(), "n2": g}), [])
		return
	f["sage_yol"] = true
	Game.save_soon()
	Hud.dialog(String(f["name"]), "$misc_natural_energy_im_ready_lets_meet$", [])


## Bilgenin konuşma seçenekleri: eğitime söz vermiş her öğrenci
static func bilge_opts(istenen := "") -> Array:
	var out := []
	var k := bilgim(istenen)
	if k == "" or (istenen != "" and k != istenen) or inst != null:
		return out
	for fid in Friends.all():
		var f: Dictionary = Friends.all()[fid]
		if not f.get("sage_yol", false) or f.has("sage") or not ogrenci_mi(f):
			continue
		out.append({"label": Lang.tf("misc_meditate_together_3", {"who": f["name"], "n": int(f.get("sage_deneme", 0))}), "cb": func(): basla(fid, k)})
	return out


static func basla(fid: String, k: String) -> void:
	if inst != null or Game.player == null:
		return
	var f: Dictionary = Friends.all()[fid]
	var kal := float(f.get("sage_dinlen", 0.0)) - Time.get_unix_time_from_system()
	if kal > 0.0:
		Hud.msg(Lang.tf("misc_still_worn_out_their_body_needs", {"who": f["name"], "n": ceili(kal / 60.0)}), Color(1, 0.8, 0.6), 5.0)
		return
	var me = load("res://scripts/core/sage_ogret.gd").new()
	me.id = fid
	me.tur = k
	inst = me
	Game.player.get_tree().current_scene.add_child(me)


func _ready() -> void:
	name = "SageOgret"
	var f: Dictionary = Friends.all()[id]
	var pl = Game.player
	var yan: Vector3 = pl.face_dir().cross(Vector3.UP).normalized()
	var q: Vector3 = pl.global_position + yan * 1.7
	var g := Game.ground_height(q.x, q.z)
	if absf(g - pl.global_position.y) > 1.2:   # o yan uçurum / su: öteki yan
		q = pl.global_position - yan * 1.7
		g = Game.ground_height(q.x, q.z)
	q.y = g if absf(g - pl.global_position.y) <= 1.2 else pl.global_position.y
	n = Villager.new()
	n.role = "sitter"
	n.floor_sit = true
	n.display_override = String(f["name"])
	n.look_extra = Friends.look_of(f)
	n.set_meta("friend_id", id)
	n.set_meta("no_talk", true)
	get_parent().add_child(n)
	n.global_position = q
	n.home = q
	n.goal = q
	n.wander_r = 0.0
	n.fixed_face = true
	n.facing = atan2(-pl.face_dir().x, -pl.face_dir().z)
	n.stand_face = n.facing
	if n.model:
		n.model.rotation.y = n.facing
	Hud.banner("$misc_meditating_together$", Lang.tf("misc_hold_stay_still_gathers_natural_energy", {"who": f["name"]}), RENK)
	n.say("$misc_become_one_nature_im_listening_sensei$" if not f.get("child", false) else "$misc_breathing_together_im_ready$", 4.0)


func _exit_tree() -> void:
	if inst == self:
		inst = null
	if is_instance_valid(n):
		n.queue_free()


func _process(dt: float) -> void:
	if Game.paused:
		return
	var pl = Game.player
	if pl == null or not is_instance_valid(n) or not Friends.all().has(id):
		queue_free()
		return
	var f: Dictionary = Friends.all()[id]
	if bitis >= 0.0:
		bitis -= dt
		if bitis <= 0.0:
			FX.smoke_puff(n.global_position + Vector3.UP, 0.8, 10)
			queue_free()
		return
	if pl.global_position.distance_to(n.global_position) > 14.0 or pl.is_dead():
		Hud.msg(Lang.tf("misc_meditation_cut_short_talk_sage_continue", {"who": f["name"]}), Color(1, 0.8, 0.6), 5.0)
		if tas > 0.0: tas_yap(n.model, false)
		bitis = 0.01
		return
	if tas > 0.0:
		tas -= dt
		if tas <= 0.0:
			_uyandir(f)
		return
	var dur: bool = pl.velocity.length() < 0.5
	var basili: bool = Input.is_action_pressed("charge")
	var birakti: bool = tutuyor and not basili
	tutuyor = basili
	if basili and dur:
		_dalga(dt, f)
		e += dt * HIZ * (2.4 if dalgada else 1.0)
		if e >= 0.6 and not isaret:   # dengeye yaklaşınca bilge izi belirir
			isaret = true
			n.model.set_sage(_iz())
		var cubuk := ""
		for i in 20:
			cubuk += "▮" if i < int(e * 20.0 / 1.2) else "▯"
		Hud.objective_progress(Lang.tf("misc_natural_energy", {"who": f["name"], "n": int(e * 100.0), "cubuk": cubuk, "dalgada": "  " + T("$misc_breathing_wavers$") if dalgada else ""}))
		if e > 1.0:
			_tasa_don(f)
	elif birakti and e > 0.05:
		if e >= 0.85:
			_denge(f)
		else:
			Hud.msg(Lang.tf("misc_not_enough_natural_energy_try_again", {"n": int(e * 100.0)}), Color(0.9, 0.8, 0.6))
		_sifir()
	elif not dur:
		e = maxf(0.0, e - dt * 0.4)


func _iz() -> int:
	return int(Game.player.combat.modes.SAGE_FX[tur]["visual"])


func _sifir() -> void:
	e = 0.0
	isaret = false
	dalgada = false
	dalga = 2.0
	n.model.set_sage(0)


## Öğrencinin nefesi ara ara dalgalanır: o an enerji hızlı dolar. Güçlü öğrencide dalga daha seyrek
func _dalga(dt: float, f: Dictionary) -> void:
	dalga -= dt
	if dalga > 0.0:
		return
	dalgada = not dalgada
	if dalgada:
		dalga = randf_range(0.4, 0.8)
		Sfx.play("chakra", n.global_position, 0.5, 1.3)
	else:
		dalga = randf_range(1.6, 3.2) * clampf(float(f.get("pupil_lv", 60.0)) / 80.0, 0.75, 1.6)


func _tasa_don(f: Dictionary) -> void:
	tas = 4.0
	tas_n += 1
	_sifir()
	tas_yap(n.model, true)
	Hud.banner(Lang.tf("misc_turning_stone", {"who": LazyFx.g("Lang").upper(String(f["name"]))}), "$misc_absorbed_too_much_natural_energy$", Color(0.6, 0.6, 0.58))
	Sfx.play("earth", n.global_position, 0.6)


func _uyandir(f: Dictionary) -> void:
	tas_yap(n.model, false)
	Game.player.model.play("interact", 0.1, 1.2, true)
	Sfx.play("hit", n.global_position, 0.6)
	Hud.msg(Lang.tf("misc_struck_their_shoulder_stone_broke", {"n": tas_n, "n2": TAS_HAK}), Color(0.85, 0.85, 0.8), 4.0)
	Friends.add_bond(id, -1, true)
	if tas_n >= TAS_HAK:
		f["sage_dinlen"] = Time.get_unix_time_from_system() + DINLEN_S
		n.say("$misc_body_feels_heavy_as_stone_thats$", 4.0)
		bitis = 4.0
	else:
		n.say("$misc_close_lets_try_again$", 3.0)


func _denge(f: Dictionary) -> void:
	var d := int(f.get("sage_deneme", 0)) + 1
	f["sage_deneme"] = d
	Friends.add_bond(id, 2, true)
	Sfx.play("seal", n.global_position, 1.2)
	if d < 3:
		Hud.msg(Lang.tf("misc_found_balance_3", {"who": f["name"], "n": d}), Color(0.6, 1, 0.6), 4.0)
		n.say("$misc_felt_trees_water_stone$", 3.0)
		Game.save_soon()
		return
	f["sage"] = tur
	f.erase("sage_yol")
	var ad := String(LazyFx.g("Contracts").DEFS[tur]["sage_name"])
	LazyFx.g("Journal").add(Lang.tf("misc_taught_sage_mode", {"who": f["name"], "who2": T(ad)}), "milestone")
	Hud.banner(Lang.tf("misc_became_sage", {"who": LazyFx.g("Lang").upper(String(f["name"]))}), Lang.tf("misc_they_will_enter_their_own_battle", {"who": T(ad)}), RENK)
	Sfx.play("levelup")
	Friends.add_bond(id, 8, true)
	n.say("$misc_nature_breathes_now_thank$" if f.get("child", false) else "$misc_gave_sensei_wont_waste$", 6.0)
	Game.save_soon()
	bitis = 8.0
	(func(): if is_instance_valid(n): n.model.set_sage(_iz())).call_deferred()


## Beden taş rengine döner / çözülür (oyuncunun eğitimi de bunu kullanır)
static func tas_yap(m: Node, on: bool) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.55, 0.52)
	mat.roughness = 1.0
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if on:
			mi.set_meta("pre_stone", mi.material_override)
			mi.material_override = mat
		elif mi.has_meta("pre_stone"):
			mi.material_override = mi.get_meta("pre_stone")
			mi.remove_meta("pre_stone")
	if on:
		m.anim.pause()
	else:
		m.anim.play()


## Dövüşçü olarak kurulurken: modu bilir (Friends.arch)
static func donat(f: Dictionary, a: Dictionary) -> void:
	if not f.has("sage"):
		return
	var js: Array = (a.get("jutsu", []) as Array).filter(func(k): return k != "sennin_modo")
	js.push_front("sennin_modo")
	a["jutsu"] = js.slice(0, 5)
	a["sage_kind"] = String(f["sage"])
	a.erase("auto_jutsu")
