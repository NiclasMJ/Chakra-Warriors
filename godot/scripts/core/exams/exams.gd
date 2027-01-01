extends Node
## Sınavlar ve terfiler (autoload "Exams"):
##  Akademi mezuniyeti (yazılı + sınav odasında Bunshin/Henge + bahçede Kawarimi ve atış), takım sınavı (Parşömen Kapma),
##  Jōnin terfi değerlendirmesi (iki jōnin tavsiyesi + rehine krizi), Tokubetsu Jōnin uzmanlığı, ANBU seçmeleri (+ Kök teklifi).
##  Chūnin sınavı ChuninExam'da (events.gd); arena/takım arkadaşı yardımcıları buradan kullanılır.

signal exam_finished(id: String, passed: bool)

var _bell_greeted := false
var cur := ""            # aktif sınav: academy_written | academy_practical | academy_targets | bell
var data := {}
var nodes: Array = []
var _crisis_t := 0.0
var _spec_applied := false

const ACADEMY_Q := [
	["$progress_what_ninjas_three_basic_academy$", ["Bunshin, Henge, Kawarimi", "Rasengan, Chidori, Shunshin", "Kuchiyose, Katon, Suiton"], 0],
	["$progress_how_many_basic_hand_seals$", ["8", "12", "16"], 1],
	["$progress_shinobi_rule_ninja$", ["$progress_must_always_show_their_emotions$", "$progress_must_not_let_emotions_interfere$", "$progress_must_never_withdraw_from_mission$"], 1],
	["$progress_chakra_combination_which_two_energies$", ["$progress_physical_spiritual_energy$", "$progress_natural_animal_energy$", "$progress_fire_wind$"], 0],
	["$progress_what_matters_most_when_throwing$", ["$progress_wrist_eye_alignment$", "$progress_shouting_as_throw$", "$progress_closing_eyes$"], 0],
	["$progress_what_leader_great_nations_hidden$", ["Daimyō", "Kage", "$progress_jonin_commander$"], 1],
	["$progress_what_substitution_technique_kawarimi_for$", ["$progress_burning_enemy$", "$progress_escaping_attack_by_swapping_places$", "$progress_showing_off_chakra$"], 1],
	["$progress_what_d_rank_missions_usually$", ["$progress_assassination$", "$progress_finding_lost_cats_farm_work$", "$progress_war$"], 1],
	["$progress_nature_transformation_which_element_beats$", ["$combat_earth$", "$combat_fire$", "$combat_lightning$"], 0],
	["$progress_how_team_usually_made_up$", ["$progress_one_jonin_teacher_three_genin$", "$progress_two_chunin$", "$progress_five_genin$"], 0],
	["$progress_what_does_forehead_protector_symbolize$", ["$progress_loyalty_village$", "$progress_wealth$", "$progress_clan_rank$"], 0],
	["$progress_what_purpose_climbing_tree_with$", ["$progress_improving_chakra_control$", "$progress_cutting_tree_down$", "$progress_building_muscle$"], 0],
	["$progress_what_said_ninja_who_abandons$", ["$progress_theyre_hero$", "$progress_theyre_worse_than_one_who$", "$progress_theyre_smart$"], 1],
	["$progress_what_seal_sequence_for_henge$", ["$progress_dog_boar_ram$", "$progress_tiger_snake_dragon$", "$progress_bird_monkey_horse$"], 0],
]

const SPECIALTIES := [
	{"id": "sorgu", "title": "$progress_interrogation_torture_force$", "icon": "eye", "desc": "$progress_mind_reading_interrogation_mastery_bingo$", "mods": {"melee": 1.08}},
	{"id": "bariyer", "title": "$progress_barrier_team$", "icon": "seal", "desc": "$progress_villages_shield_master_barrier_sealing$", "mods": {"jutsu": 1.08}},
	{"id": "sensor", "title": "$progress_sensor_unit$", "icon": "target", "desc": "$progress_chakra_sensing_safe_cheating_written$", "mods": {"reach": 1.1}},
	{"id": "zehir", "title": "$progress_poison_medicine_specialist$", "icon": "potion", "desc": "$progress_coat_weapons_poison_melee_12$", "mods": {"melee": 1.12}},
	{"id": "silah", "title": "$progress_weapons_master$", "icon": "sword", "desc": "$progress_mastery_every_kind_ninja_tool$", "mods": {"melee": 1.1, "speed": 1.04}},
	{"id": "egitmen", "title": "$progress_academy_instructor$", "icon": "book", "desc": "$progress_raise_next_generation_mastery_growth$", "mods": {}},
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func p() -> Dictionary:
	return Game.profile


func flags() -> Dictionary:
	if not p().has("flags"):
		p()["flags"] = {}
	return p()["flags"]


func _clear_nodes() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()


## Ev köyünde türü verilen etkileşim noktası (akademi, antrenman, ANBU ...) — yoksa köy merkezi
func find_point(kinds: Array, vid := "") -> Vector3:
	if vid == "":
		vid = Progress.home()
	var v = Game.village(vid)
	var c = Vector2(float(v.get("x", 0)), float(v.get("y", 0)))
	var best = null
	var bd = 1e12
	for it in Interact.items:
		if not (String(it.get("kind", "")) in kinds or String(it.get("alias", "")) in kinds) or it.get("interior", false):
			continue
		var d = Game.to_map(it["pos"]).distance_to(c)
		if d < bd and d < float(v.get("r", 300)) * 1.6:
			bd = d
			best = it["pos"]
	if best != null:
		return best
	return Game.from_map(c)


# ================================================================== ortak: takım arkadaşları + arena
const TEAMMATE_NAMES := [["Hayato", "m", "diken"], ["Sayuri", "f", "uzun"], ["Kenta", "m", "kase"], ["Mio", "f", "atkuyruğu"], ["Daichi", "m", "kısa"], ["Aoi", "f", "uzun"]]


## Oyuncuyu izleyen ve onunla savaşan iki genin takım arkadaşı
func spawn_teammates(at: Vector3, n := 2, level := 8) -> Array:
	var out = []
	var names = TEAMMATE_NAMES.duplicate()
	names.shuffle()
	var hi = Progress.home_info()
	# Genin takımın varsa (Zil Testi'nden beri) sınava o iki arkadaşınla girersin
	var own = int(p().get("rank", 0)) <= 1 and String(p().get("squad", {}).get("state", "active")) == "active"
	for i in n:
		var e = Enemy.new()
		var a = Enemy.archetype("genin_rival", i)
		var nm: Array = names[i]
		if own and i < 2 and _mate_genin(i):   # chūnin olmuş / ölü / köyde olmayan arkadaş sınava girmez (2026-12-06 Discord): yerine aynı sınıftan genin
			a = LazyFx.g("GeninSquad").mate_arch(i, level)
			nm = [Lang.head(a["name"], " ("), a["look"]["gender"], a["look"]["hair_style"]]
		a["name"] = Lang.f("progress_team", {"who": nm[0]})
		a["respawn"] = false
		a["no_level"] = true
		a["hp"] = (180.0 + level * 18.0)   # ortak NPC eğrisi (güç rakiplerle aynı ayar, aşağıda)
		a["level"] = level
		# takım arkadaşı = rakip genin ile aynı ayar (eskiden sabit 0.9: rakipler 1.3-1.55 vururken arkadaşlar hiçbir şey yapamıyordu)
		var rp = 0.0
		for r in ChuninExam.RIVALS:
			rp += float(r["power"])
		a["power"] = rp / ChuninExam.RIVALS.size() * 0.95
		var js: Array = (a.get("jutsu", []) as Array).duplicate()
		for x in Enemy.auto_jutsu("rogue", String(a.get("element", "")), level):   # rakipler gibi seviyesine göre ek jutsu
			if not x in js and js.size() < 4:
				js.append(x)
		a["jutsu"] = js
		a["aggr"] = maxf(float(a.get("aggr", 0.5)), 0.75)
		a["xp"] = 0
		a["ryo"] = 0
		a["look"]["gender"] = nm[1]
		a["look"]["hair_style"] = nm[2]
		a["look"]["band"] = hi["band"]
		a["look"]["village"] = Progress.home()
		a["look"]["age"] = Aging.player_stage()   # sınav takım arkadaşları oyuncuyla yaşıt
		e.setup(a)
		e.team = "player"
		e.set_meta("teammate", true)
		get_tree().current_scene.add_child(e)
		if e.nameplate:
			e.nameplate.modulate = Color(0.55, 1.0, 0.6)
		var q = _mate_spot(at, Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
		e.global_position = q
		e.home = q
		out.append(e)
		nodes.append(e)
	return out


## Genin takımındaki arkadaş hâlâ genin mi ve köyde mi (rütbesi Friends kaydında: 0 genin)
func _mate_genin(i: int) -> bool:
	var GS = LazyFx.g("GeninSquad")
	var f: Dictionary = LazyFx.g("Friends").all().get(GS.fid("m%d" % i), {})
	if f.is_empty():
		return true
	return int(f.get("rank", 0)) <= 0 and String(f.get("status", "")) == ""


## Arkadaşın duracağı yer: açık havada kaya / ağaç / yapı içine düşmez (kaya dibinde başlayınca arkadaş kayanın içinde doğuyordu)
func _mate_spot(at: Vector3, off: Vector3) -> Vector3:
	var q := at + off
	q.y = Game.ground_height(q.x, q.z)
	if (Interiors.inst and Interiors.inst.inside != "") or absf(at.y - Game.ground_height(at.x, at.z)) > 4.0:
		return q
	return Missions.open_ground(q, 4.0)


## Takım arkadaşlarını oyuncunun yanında tut
func follow_player(team: Array) -> void:
	if Game.player == null:
		return
	var pp = Game.player.global_position
	for i in team.size():
		var e = team[i]
		if not is_instance_valid(e) or e.is_dead():
			continue
		var off = Vector3(cos(i * 2.4) * 3.5, 0, sin(i * 2.4) * 3.5)
		e.home = pp + off
		if LazyFx.g("Friends").geride(e, pp) or (e.target == null and (e.global_position.distance_to(pp) > 40.0 or absf(e.global_position.y - pp.y) > 15.0 and Game.player.is_on_floor())):
			var q: Vector3 = Game.jutsu_floor_at(pp + off + Vector3.UP * 0.5)
			if absf(q.y - pp.y) > 4.0:   # köprüde / sütun kenarında yan nokta boşluk: arkadaş dibe değil yanına gelir
				q = pp + Vector3.UP * 0.2
			e.global_position = q
			e.velocity = Vector3.ZERO
		elif e.target == null:
			e.wander_to = pp + off


## Basit dövüş arenası (stadyumu olmayan köyler / kule): taş zemin, halka duvar, tribün basamakları
func make_arena(center: Vector3, r := 34.0, stands := true) -> Node3D:
	var root = Node3D.new()
	root.name = "ExamArena"
	get_tree().current_scene.add_child(root)
	var g = Game.ground_height(center.x, center.z)
	root.global_position = Vector3(center.x, g, center.z)
	var mb = MB.new()
	mb.add("cyl", Vector3(0, 0.12, 0), Vector3(r * 2.0, 0.3, r * 2.0), Color(0.72, 0.68, 0.58), Vector3.ZERO, 40)
	mb.add("cyl", Vector3(0, 0.3, 0), Vector3(r * 1.2, 0.06, r * 1.2), Color(0.62, 0.58, 0.5), Vector3.ZERO, 40)
	var seg = 36
	for k in seg:
		var a = TAU * k / seg
		var d = Vector3(sin(a), 0, cos(a))
		mb.add("box", d * (r + 1.0) + Vector3(0, 2.2, 0), Vector3(2 * PI * r / seg + 0.3, 4.4, 1.2), Color(0.55, 0.5, 0.42), Vector3(0, rad_to_deg(a), 0))
		if stands:
			for t in 4:
				mb.add("box", d * (r + 3.0 + t * 2.2) + Vector3(0, 4.6 + t * 1.6, 0), Vector3(2 * PI * (r + 3 + t * 2.2) / seg + 0.3, 0.6, 2.0), Color(0.68, 0.6, 0.48), Vector3(0, rad_to_deg(a), 0))
	var mi = MeshInstance3D.new()
	mi.mesh = mb.build(LazyFx.g("Props").toon())
	root.add_child(mi)
	# duvar çarpışması (halka)
	var sb = StaticBody3D.new()
	root.add_child(sb)
	for k in seg:
		var a = TAU * k / seg
		var cs = CollisionShape3D.new()
		var bx = BoxShape3D.new()
		bx.size = Vector3(2 * PI * r / seg + 0.4, 5.0, 1.2)
		cs.shape = bx
		cs.position = Vector3(sin(a), 0, cos(a)) * (r + 1.0) + Vector3(0, 2.5, 0)
		cs.rotation.y = a
		sb.add_child(cs)
	nodes.append(root)
	return root


## Tribünlere oturmuş seyirciler (sayı kadar köylü)
func spawn_audience(center: Vector3, r: float, n := 26, tiered := false) -> void:
	if tiered:   # tribünün kalanını hafif köylüler doldurur (aşağıdaki gerçek köylüler aralarında oturur)
		var kv: String = String(ChuninExam.host) if String(ChuninExam.host) != "" else "konoha"
		nodes.append(load("res://scripts/world/tribun.gd").kur(get_tree().current_scene, center, r + 1.0, 82.0, kv))
	for i in n:
		var a = TAU * i / n + randf_range(-0.05, 0.05)
		var vg = Villager.new()
		vg.role = "sitter"
		vg.stay = true   # tribünde kalır (sahaya inmez)
		get_tree().current_scene.add_child(vg)
		var q = center + Vector3(sin(a), 0, cos(a)) * (r + 4.0 + (i % 3) * 2.2)
		q.y = Game.ground_height(center.x, center.z) + 5.2 + (i % 3) * 1.6
		if tiered:   # Stadium tribün basamakları
			var t = i % 5
			q = center + Vector3(sin(a), 0, cos(a)) * (LazyFx.g("Stadium").R_FIELD + 2.2 + t * 2.4)
			q.y = Game.ground_height(center.x, center.z) + 9.85 + t * 1.6
			if Game.konoha_bl != null and center.distance_to(ChuninExam.stadium_pos("konoha")) < 5.0:   # Konoha arenası: tribün basamakları modelin ölçüsünden
				# kapı ve loca yanında basamak yok: altında basamak bulunana dek tribün boyunca kayar
				var uz: PhysicsDirectSpaceState3D = Game.player.get_world_3d().direct_space_state
				for k in 40:
					q = center + Vector3(sin(a), 0, cos(a)) * (38.5 + t * 1.45)
					q.y = Game.ground_height(center.x, center.z) + 11.05 + t * 0.8
					var alt := uz.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 1.5, q - Vector3.UP * 0.8, 1))
					if not alt.is_empty() and absf(float(alt["position"].y) - q.y) < 0.6:
						q.y = float(alt["position"].y) + 0.03
						break
					a += 0.06
		vg.global_position = q
		vg.home = q
		vg.facing = a   # sahaya dönük
		if vg.model:
			vg.model.rotation.y = a   # oturan köylü gövdesini kendisi çevirmez (tribünün bir yanı sahaya sırtını dönüyordu)
		nodes.append(vg)


# ================================================================== AKADEMİ MEZUNİYETİ
func academy_talk() -> void:
	var pr = p()
	var sensei = Progress.home_info()["s1"]
	var f = flags()
	if f.get("academy_passed", false):
		Hud.dialog(sensei, Lang.f("progress_passed_graduation_exam_but_real", {"sensei_name": LazyFx.g("GeninSquad").sensei_name()}),
			[{"label": "$progress_start_team_test$", "cb": bell_start}])
		return
	if cur.begins_with("academy"):
		Hud.dialog(sensei, "$progress_exam_progress_focus$", [])
		return
	Hud.dialog(sensei, Lang.f("progress_graduation_exam_written_test_answer", {"who": Lang.who(pr)}), [
		{"label": "$progress_im_ready_written_test$", "cb": academy_written},
		{"label": "$progress_let_me_study_bit_more$", "cb": func(): pass}])


func academy_written() -> void:
	cur = "academy_written"
	var pool = ACADEMY_Q.duplicate()
	pool.shuffle()
	data = {"written": 0.0, "practical": 0, "targets": 0}
	LazyFx.g("ExamUI").written({"title": "$progress_academy_graduation_exam_written$", "subtitle": "$progress_8_questions_2_minutes_focus$", "questions": pool.slice(0, 8), "time": 120.0, "cheat": 0}, func(r: Dictionary):
		data["written"] = float(r["correct"]) / float(r["total"])
		_academy_results())   # 2026-11-26: kunai / atış / oda bölümleri kalktı — yazılıdan sonra doğrudan sonuç ve takım sınavı


func academy_practical() -> void:
	cur = "academy_practical"
	data["task"] = "bunshin_no_jutsu"
	data["t"] = 0.0
	if not "bunshin_no_jutsu" in p()["learned"]:
		Progress.learn("bunshin_no_jutsu", false)
	if not "kawarimi_no_jutsu" in p()["learned"]:
		pass
	Hud.banner("$progress_practical_1_3$", "$progress_bunshin_no_jutsu_use_clone$", Color(0.6, 0.85, 1))
	Hud.objective_progress("$progress_use_bunshin_no_jutsu$")


func _practical_next(ok: bool) -> void:
	if ok:
		data["practical"] = int(data.get("practical", 0)) + 1
		Combat.popup_text(Game.player.global_position + Vector3.UP * 2.4, "$progress_success$", LazyFx.g("UI").GOOD)
	else:
		Combat.popup_text(Game.player.global_position + Vector3.UP * 2.4, "$progress_failed$", LazyFx.g("UI").BAD)
	match data["task"]:
		"bunshin_no_jutsu":
			data["task"] = "henge"
			data["t"] = 0.0
			Hud.banner("$progress_practical_2_3$", "$progress_henge_no_jutsu_transform_into$", Color(0.6, 0.85, 1))
			Hud.objective_progress("$progress_use_henge_no_jutsu$")
		"henge":
			academy_yard()
		"kawarimi":
			academy_targets()


## Bahçe bölümü: sınav odasından çıkılır; yardımcı hoca karşıda durur, gerçekten kunai fırlatır (görünür mermi).
## Kunai havadayken Kawarimi yapılırsa yer değiştirme kütüğü vurulur; geç kalınırsa kunai sana saplanır.
func academy_yard() -> void:
	cur = "academy_wait"
	var pl = Game.player
	if Interiors.inst and Interiors.inst.inside != "":
		Hud.banner("$progress_yard$", "$progress_rest_exam_academy_yard$", Color(0.6, 0.85, 1))
		await get_tree().create_timer(1.2).timeout
		await Interiors.inst.exit()
		await get_tree().create_timer(0.5).timeout
	var fw: Vector3 = pl.face_dir()
	var at = Missions.open_ground(pl.global_position + fw * 10.0, 6.0)
	var t = Villager.new()
	t.role = "teacher"
	t.display_override = "$progress_assistant_teacher$"
	t.lines_override = ["$progress_keep_eyes_kunai$"]
	get_tree().current_scene.add_child(t)
	t.global_position = at
	t.home = at
	var dv = pl.global_position - at
	t.facing = atan2(-dv.x, -dv.z)
	t.stand_face = t.facing
	t.fixed_face = true
	nodes.append(t)
	FX.smoke_puff(at + Vector3.UP, 0.7, 8)
	data["task"] = "kawarimi"
	data["teacher"] = t
	data["tries"] = 0
	data["kw_ok"] = 0
	Hud.banner("$progress_practical_3_3_kawarimi$", "$progress_assistant_teacher_will_throw_kunai$", Color(0.6, 0.85, 1))
	Hud.objective_progress("$progress_kawarimi_q_while_kunai_air$")
	cur = "academy_kawarimi"
	await get_tree().create_timer(2.5).timeout
	_kawarimi_throw()


func _kawarimi_throw() -> void:
	var t = data.get("teacher")
	var pl = Game.player
	if cur != "academy_kawarimi" or t == null or not is_instance_valid(t) or pl == null:
		return
	data["tries"] = int(data["tries"]) + 1
	data["flying"] = true
	var dv = pl.global_position - t.global_position
	t.facing = atan2(-dv.x, -dv.z)
	t.model.rotation.y = t.facing
	t.model.play("throw", 0.1)
	await get_tree().create_timer(0.35).timeout   # kolun savrulduğu an kunai çıkar
	if not is_instance_valid(t) or cur != "academy_kawarimi":
		return
	var k = MeshInstance3D.new()
	var b = MB.new()
	b.add("box", Vector3(0, 0, -0.18), Vector3(0.05, 0.02, 0.32), Color(0.6, 0.62, 0.66))
	b.add("cyl", Vector3(0, 0, 0.08), Vector3(0.03, 0.18, 0.03), Color(0.2, 0.2, 0.22), Vector3(90, 0, 0), 6)
	b.add("torus", Vector3(0, 0, 0.2), Vector3(0.08, 0.08, 0.08), Color(0.3, 0.3, 0.32), Vector3(90, 0, 0), 8)
	k.mesh = b.build(LazyFx.g("Props").toon())
	get_tree().current_scene.add_child(k)
	var from: Vector3 = t.global_position + Vector3.UP * 1.4
	var to: Vector3 = pl.global_position + Vector3.UP * 1.1
	k.global_position = from
	k.look_at(to, Vector3.UP)
	Sfx.play("whoosh", from, 1.4)
	data["kunai"] = k
	var tw = k.create_tween()
	tw.tween_property(k, "global_position", to, 0.75)
	tw.tween_callback(func():
		if not data.get("flying", false):
			return
		data["flying"] = false
		if is_instance_valid(k):
			k.queue_free()
		Game.player.hp = maxf(1.0, Game.player.hp - 8.0)
		Combat.damage_number(Game.player.global_position + Vector3.UP * 2.0, 8.0, Color(1, 0.4, 0.35))
		Combat.popup_text(Game.player.global_position + Vector3.UP * 2.4, "$progress_too_late$", LazyFx.g("UI").BAD)
		_kawarimi_after())


func _kawarimi_dodged() -> void:
	data["flying"] = false
	data["kw_ok"] = int(data["kw_ok"]) + 1
	var k = data.get("kunai")
	var pl = Game.player
	# kunai yer değiştirme kütüğüne saplanır (Kawarimi kendi kütüğünü bırakır; kunai orada durur)
	if k != null and is_instance_valid(k):
		var kt = k.create_tween()
		kt.tween_property(k, "global_position", k.global_position.lerp(pl.global_position + Vector3.UP, 0.5), 0.12)
		kt.tween_interval(1.5)
		kt.tween_callback(k.queue_free)
	Combat.popup_text(pl.global_position + Vector3.UP * 2.4, "Kawarimi!", LazyFx.g("UI").GOOD)
	_kawarimi_after()


func _kawarimi_after() -> void:
	if int(data["tries"]) >= 3 or int(data["kw_ok"]) >= 2:
		data["practical"] = int(data["practical"]) + (1 if int(data["kw_ok"]) >= 2 else 0)
		academy_targets()
		return
	Hud.objective_progress(Lang.f("progress_kawarimi_successful_3_throws", {"kw_ok": int(data["kw_ok"]), "tries": int(data["tries"])}))
	await get_tree().create_timer(2.2).timeout
	_kawarimi_throw()


const TARGETS := 3   # akademi atış hedefi sayısı (6 idi; alet bekleme süresiyle yetişmiyordu)


func academy_targets() -> void:
	cur = "academy_wait"
	var pl = Game.player
	# akademi odası dünyanın üstünde kurulu: kuklalar aşağıdaki araziye düşüyordu (görünmez → sınav bitmiyordu).
	# parkur akademinin bahçesinde: önce dışarı çık
	if Interiors.inst and Interiors.inst.inside != "":
		await get_tree().create_timer(1.2).timeout
		await Interiors.inst.exit()
		await get_tree().create_timer(0.4).timeout
	# kanon (akademi atış dersi): hedefler yalnız kunai/shuriken atışıyla düşer; alet çantasına alıştırma kunaileri
	var inv: Dictionary = p()["inventory"]
	inv["kunai"] = maxi(20, int(inv.get("kunai", 0)))   # akademi alıştırma aletini verir
	inv["shuriken"] = maxi(20, int(inv.get("shuriken", 0)))
	cur = "academy_targets"
	data["t"] = 90.0   # atış bekleme süresi yüzünden 60 sn yetmiyordu
	data["broken"] = 0
	var c = pl.global_position
	for i in TARGETS:
		var a = TAU * i / float(TARGETS) + randf_range(-0.3, 0.3)
		var q = Missions.open_ground(c + Vector3(sin(a), 0, cos(a)) * randf_range(8, 14), 10.0)
		var d = LazyFx.g("TrainingDummy").new()
		d.set_meta("exam_target", true)
		d.set_meta("throw_only", true)
		d.position = q
		get_tree().current_scene.add_child(d)
		d.global_position = q
		nodes.append(d)
		FX.smoke_puff(q + Vector3.UP, 0.7, 8)
	Missions.target_marker = nodes.back().global_position if not nodes.is_empty() else c
	Hud.banner("$progress_throwing_targets$", Lang.f("progress_hit_targets_with_kunai_shuriken", {"targets": TARGETS}), Color(1, 0.8, 0.4))


func _academy_results() -> void:
	cur = ""
	_clear_nodes()
	var w = float(data["written"])
	var passed = w >= 0.5
	var rows = [["$world_written_exam$", "%%%d" % int(w * 100), passed]]
	if passed:
		flags()["academy_passed"] = true
		for jid in ["bunshin_no_jutsu", "henge", "kawarimi_no_jutsu"]:   # akademinin temel üç tekniği (eskiden uygulama bölümünde)
			if Data.jutsu.has(jid) and not jid in p()["learned"]:
				Progress.learn(jid, false)
		Progress.add_xp(120)
		LazyFx.g("ExamUI").scorecard("$progress_academy_graduation_exam$", rows, Lang.f("progress_graduated_but_theres_one_more", {"sensei_name": LazyFx.g("GeninSquad").sensei_name()}), true, func():
			Missions.target_marker = find_point(["training"])
			Missions.has_marker = true
			Missions.target_name = "$progress_training_ground_team_test$")
		exam_finished.emit("academy", true)
	else:
		LazyFx.g("ExamUI").scorecard("$progress_academy_graduation_exam$", rows, "$progress_not_this_time_study_bit$", false, func(): pass, "$eyes_ok$")
		exam_finished.emit("academy", false)


# ================================================================== TAKIM SINAVI (Parşömen Kapma)
## Zil Testi Kakashi'ye özgüydü; her jōnin kendi sınavını yapar. Bu hocanın sınavı: antrenman alanındaki kütüğün üstünde mühürlü
## bir parşömen; hoca onu korur (yenilmez). Parşömene 2.5 sn kesintisiz dokunan alır — hoca parşömene yaklaşanı hedefler, yani
## biri hocayı oyalamadan alınamaz (takım arkadaşları hocaya saldırdıkça hoca onlarla uğraşır). Süre ortasında hoca bir arkadaşı
## bağlar: onu çözmeden [F] parşömeni alan sınavı kaybeder ("arkadaşını terk eden ninja"). İsimler eski kayıtlarla uyumlu: bell_*.
func bell_start() -> void:
	Hud.close_dialog()
	_clear_nodes()
	var pl = Game.player
	var at = find_point(["training"])
	if pl.global_position.distance_to(at) > 60.0:
		Missions.target_marker = at
		Missions.has_marker = true
		Missions.target_name = "$progress_training_ground_team_test$"
		Hud.msg("$progress_team_test_at_training_ground$", Color(1, 0.85, 0.5))
		data = {"bell_wait": true}
		cur = "bell_wait"
		return
	cur = "bell"
	var hi = Progress.home_info()
	# parşömen: kütüğün üstünde
	var sp = Missions.open_ground(at + Vector3(0, 0, -12), 6.0)
	var stump = MeshInstance3D.new()
	var b = MB.new()
	b.add("cyl", Vector3(0, 0.35, 0), Vector3(0.55, 0.7, 0.55), Color(0.45, 0.32, 0.2), Vector3.ZERO, 12)
	b.add("cyl", Vector3(0, 0.71, 0), Vector3(0.5, 0.02, 0.5), Color(0.72, 0.58, 0.4), Vector3.ZERO, 12)
	b.add("cyl", Vector3(0, 0.8, 0), Vector3(0.12, 0.42, 0.12), Color(0.92, 0.88, 0.75), Vector3(0, 0, 90), 10)
	b.add("cyl", Vector3(0, 0.8, 0), Vector3(0.13, 0.08, 0.13), Color(0.75, 0.15, 0.12), Vector3(0, 0, 90), 10)
	stump.mesh = b.build(LazyFx.g("Props").toon())
	get_tree().current_scene.add_child(stump)
	stump.global_position = sp
	nodes.append(stump)
	var s = Enemy.new()
	var a = Enemy.archetype("rogue", 0)
	a["name"] = LazyFx.g("GeninSquad").sensei_name()
	a["hp"] = 99999.0
	a["level"] = 40
	a["power"] = 0.25
	a["guard"] = 0.55
	a["sub"] = 0.45
	a["aggr"] = 0.55
	a["respawn"] = false
	a["xp"] = 0
	a["ryo"] = 0
	a["look"]["band_style"] = "head"
	a["look"]["band"] = hi["band"]
	a["look"]["village"] = Progress.home()
	LazyFx.g("Outfits").village_set(a["look"], Progress.home())
	LazyFx.g("GeninSquad").dress_sensei(a["look"])
	s.setup(a)
	s.set_meta("bell_sensei", true)
	get_tree().current_scene.add_child(s)
	var q = sp + Vector3(1.5, 0, 0)
	q.y = Game.ground_height(q.x, q.z)
	s.global_position = q
	s.home = q
	nodes.append(s)
	var team = spawn_teammates(pl.global_position, 2, 6)
	data = {"sensei": s, "team": team, "t": 150.0, "scroll": sp, "grab": 0.0, "bound": null, "bound_at": randf_range(55.0, 80.0), "together": 0.0}
	Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), "$progress_my_test_simple_take_scroll$", [])
	Hud.banner("$progress_team_test$", "$progress_take_scroll_touch_for_2$", Color(1, 0.75, 0.3))
	Missions.target_marker = sp
	Missions.has_marker = true
	Missions.target_name = "$progress_sealed_scroll$"


func _bell_tick(dt: float) -> void:
	var s = data.get("sensei")
	if s == null or not is_instance_valid(s):
		_bell_end()
		return
	s.hp = s.max_hp  # hoca yenilmez
	data["t"] = float(data["t"]) - dt
	var pl = Game.player
	var sp: Vector3 = data["scroll"]
	# hoca parşömenden uzaklaşmaz; parşömene en yakın olanı hedefler (oyalayan arkadaş varsa ona takılır)
	s.home = sp + Vector3(1.5, 0, 0)
	var mates: Array = data["team"].filter(func(e): return is_instance_valid(e) and not e.is_dead())
	var busy_mate = null
	for e in mates:
		if e != data.get("bound") and e.global_position.distance_to(s.global_position) < 5.0:
			busy_mate = e
	if busy_mate != null and pl.global_position.distance_to(sp) < 4.0:
		s.target = busy_mate   # arkadaşın onu oyalıyor
	elif pl.global_position.distance_to(sp) < 8.0:
		s.target = pl
	# arkadaşlar: bağlı olan yerinde, diğerleri hocaya saldırır (oyalama)
	for e in mates:
		if e == data.get("bound"):
			e.velocity = Vector3.ZERO
			continue
		e.target = s
	if pl.global_position.distance_to(s.global_position) < 18.0 and mates.size() > 0:
		data["together"] = float(data["together"]) + dt
	# ortada: hoca bir arkadaşı bağlar
	if data.get("bound") == null and float(data["t"]) < 150.0 - float(data["bound_at"]) and mates.size() > 0:
		var m = mates[0]
		data["bound"] = m
		m.set_physics_process(false)
		FX.smoke_puff(m.global_position + Vector3.UP, 0.6, 8)
		Hud.banner("$progress_teammate_was_tied_up$", Lang.f("progress_was_tied_post_with_wire", {"replace": Lang.head(m.display_name, " (")}), Color(1, 0.5, 0.4))
	var bm = data.get("bound")
	if bm != null and is_instance_valid(bm) and not data.get("freed", false):
		if pl.global_position.distance_to(bm.global_position) < 2.2 and Input.is_action_just_pressed("interact"):
			data["freed"] = true
			bm.set_physics_process(true)
			Combat.popup_text(bm.global_position + Vector3.UP * 2.2, "$progress_freed$", LazyFx.g("UI").GOOD)
	# parşömeni alma: 2.5 sn kesintisiz (vurulursan sıfırlanır — Player.hit_t kullanılmıyor, hp düşüşüyle)
	var hp_now = pl.hp
	if pl.global_position.distance_to(sp) < 1.6:
		if hp_now < float(data.get("last_hp", hp_now)) - 0.5:
			data["grab"] = 0.0
		else:
			data["grab"] = float(data["grab"]) + dt
		if float(data["grab"]) >= 2.5:
			data["got"] = true
			_bell_end()
			return
	else:
		data["grab"] = maxf(0.0, float(data["grab"]) - dt * 2.0)
	data["last_hp"] = hp_now
	var bound_txt = ""
	if bm != null and not data.get("freed", false):
		bound_txt = "$progress_teammate_tied_up$"
	Hud.objective_progress(Lang.f("progress_scroll", {"data": int(data["t"]), "grab": int(float(data["grab"]) / 2.5 * 100.0), "bound_txt": bound_txt}))
	if float(data["t"]) <= 0.0:
		_bell_end()


func _bell_end() -> void:
	cur = "bell_twist"
	var got = data.get("got", false)
	var left_mate = data.get("bound") != null and not data.get("freed", false)
	var gecti: bool = not left_mate and (got or float(data.get("together", 0.0)) >= 40.0)
	var ekip: Array = []
	for e in data.get("team", []):
		if is_instance_valid(e):
			e.set_physics_process(true)
			if gecti and not e.is_dead():   # geçtiniz: takım silinmez, bant törenine seninle gelir (törenin sonunda ayrılırlar)
				ekip.append(e)
				nodes.erase(e)
	_clear_nodes()
	Missions.has_marker = false
	Sfx.play("levelup", null, 1.6, 0.6)
	if got and not left_mate:
		_bell_result(true, "scroll", ekip)
	elif got and left_mate:
		_bell_result(false, "abandon")
	elif not left_mate and float(data.get("together", 0.0)) >= 40.0:
		_bell_result(true, "team", ekip)   # parşömen alınamadı ama takım birlikte savaştı ve kimse geride kalmadı
	else:
		_bell_result(false, "time")


func _bell_result(passed: bool, why: String, ekip := []) -> void:
	cur = ""
	var hi = Progress.home_info()
	if passed:
		var t = "$progress_took_scroll_did_together_pass$" if why == "scroll" else "$progress_didnt_get_scroll_but_none$"
		flags()["bell_passed"] = true
		Progress.add_xp(200)
		Progress.add_ryo(200)
		Progress.set_story(4)
		Missions.has_marker = false
		# mezuniyet töreni: hocan alın koruyucunu uzatır, alnına bağlarsın, takımla hatıra fotoğrafı
		var g_cb = func(): Progress.promote(1)
		var d_cb = func(): Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), t + Lang.f("progress_youre_now_genin_from_now", {"who": String(Game.village(Progress.home()).get("name", "$misc_village$"))}), [])
		Ceremony.start("genin", {"grant": g_cb, "done": d_cb, "ekip": ekip})
		exam_finished.emit("bell", true)
	else:
		var why_t = {"abandon": "$progress_took_scroll_but_left_teammate$",
			"time": "$progress_times_up_each_ran_alone$",
			"dead": "$progress_were_knocked_down_test_over$"}.get(why, "$progress_that_didnt_work$")
		Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), why_t + "$progress_try_again_tomorrow_talk_me$", [])
		exam_finished.emit("bell", false)


# ================================================================== JŌNİN TERFİSİ
func jonin_offer() -> bool:
	var pr = p()
	if int(pr["rank"]) != 2:
		return false
	var lv = int(pr["level"])
	var a = int(pr["missions_done"].get("A", 0))
	var bb = int(pr["missions_done"].get("B", 0))
	var el = (pr["elements"] as Array).size()
	var kage = Progress.home_info()["kage"]
	if lv < 90 or a < 4 or bb < 6 or el < 2:
		Hud.dialog(kage, Lang.f("progress_become_jonin_need_power_90", {"level": lv, "n": bb, "n2": a, "n3": el}), [])
		return true
	if Missions.active().get("hook", "") == "Exams.jonin_done":
		return false
	if not Missions.active().is_empty():   # başvuru süren görevi sessizce silip yerine geçiyordu
		Hud.dialog(kage, "$progress_finish_or_drop_current_mission$", [])
		return true
	Hud.dialog(kage, "$progress_mission_record_impressive_do_want$", [
		{"label": "$progress_begin_review$", "cb": func(): Missions.accept(_jonin_mission())},
		{"label": "$progress_im_not_ready_yet$", "cb": func(): pass}])
	return true


func _jonin_mission() -> Dictionary:
	var vid = Progress.home()
	var j1 = Missions._npc("jonin1", "$progress_senior_jonin_akizuki$", "ninja")
	var j2 = Missions._npc("jonin2", "$progress_jonin_commander_yamagata$", "ninja")
	var host = Missions._npc("rehine", "$progress_chiyo_daimyos_niece$", "vip")
	var camp = Missions._spot(vid, 350, 800)
	var tp = Game.to_map(find_point(["training"]))
	var bp = Game.to_map(find_point(["mission_board"]))
	return {"title": "$progress_jonin_promotion_review$", "rank": "A", "village": vid, "hook": "Exams.jonin_done", "giver": Progress.home_info()["kage"],
		"brief": "$progress_get_recommendations_from_two_senior$",
		"steps": [
			{"kind": "talk", "at": [tp.x + 8, tp.y], "npc": j1, "text": "$progress_talk_senior_jonin_akizuki$", "say": "$progress_mission_have_two_choices_complete$",
				"choices": [{"label": "$progress_i_re_plan_mission_sacrifice$", "ok": true, "vote": 1, "reply": "$progress_good_mission_matters_but_comrades$"},
					{"label": "$progress_mission_comes_before_everything$", "ok": false, "vote": 0, "reply": "$progress_youre_cool_headed_but_jonin$"}]},
			{"kind": "talk", "at": [bp.x + 16, bp.y - 12], "npc": j2, "text": "$progress_talk_jonin_commander_yamagata$", "say": "$progress_chakra_limited_enemy_has_surrounded$",
				"choices": [{"label": "$progress_i_pull_genin_back_hold$", "ok": true, "vote": 1, "reply": "$progress_leader_last_withdraw_im_writing$"},
					{"label": "$progress_we_all_attack_at_once$", "ok": false, "vote": 0, "reply": "$progress_brave_but_reckless_still_take$"}]},
			{"kind": "kill", "at": camp, "enemy": "rogue", "n": 4, "camp": true, "night": true, "hostage": host,
				"boss": {"name": "$progress_kurozame_rogue_jonin$", "hp": 3200.0, "level": 48, "power": 2.8},
				"text": "$progress_crisis_defeat_rogue_jonin_rescue$"},
			{"kind": "talk", "npc_id": "rehine", "text": "$progress_untie_hostage$", "say": "$progress_saved_me_my_uncle_daimyo$", "then": "follow"},
			{"kind": "goto", "at": Missions._inside(vid, 0.0, 0.25), "r": 20.0, "followers": true, "name": "$progress_kage_tower$", "text": "$progress_bring_hostage_village_report$"}]}


func jonin_done(m: Dictionary, ok: bool) -> void:
	_crisis_t = 0.0
	if not ok:
		Hud.dialog(Progress.home_info()["kage"], "$progress_review_failed_rest_recover_apply$", [])
		return
	var votes = int(m.get("flags", {}).get("votes", 0))
	if votes >= 1:
		# terfi töreni: Kage ve kefil iki jōnin; yelek takıldığı an jōnin olursun
		var g_cb = func():
			Progress.promote(3)
		var d_cb = func():
			LazyFx.g("Journal").add("$progress_became_jonin_others_lives_now$", "milestone")
			# oy sayısına göre (tek tavsiyeyle de terfi var; "oybirliği" yalnız iki oyda doğru)
			var vt = "$progress_two_jonin_recommendations_crisis_management$" if votes >= 2 else "$progress_one_jonins_recommendation_crisis_management$"
			Hud.dialog(Progress.home_info()["kage"], LazyFx.g("Lang").t(vt) + " " + LazyFx.g("Lang").t("$progress_from_today_jonin_can_now$"), [])
			exam_finished.emit("jonin", true)
		Ceremony.start("jonin", {"grant": g_cb, "done": d_cb})
	else:
		Hud.dialog(Progress.home_info()["kage"], "$progress_resolved_crisis_but_jonin_arent$", [])
		exam_finished.emit("jonin", false)


# ================================================================== TOKUBETSU JŌNİN UZMANLIĞI
func specialty_offer() -> void:
	if int(p()["rank"]) < 2 or int(p()["level"]) < 70:
		Hud.dialog("$misc_specialty$", "$progress_tokubetsu_jonin_specialty_requires_at$", [])
		return
	if p().get("specialty", "") != "":
		var s = _spec(p()["specialty"])
		Hud.dialog("$misc_specialty$", Lang.f("progress_specialty", {"title": s["title"], "desc": s["desc"]}), [])
		return
	LazyFx.g("ExamUI").choose_cards("$progress_tokubetsu_jonin_specialty$", "$progress_earn_jonin_level_proficiency_single$", SPECIALTIES, func(id):
		Missions.accept(_spec_mission(String(id))))


func _spec(id: String) -> Dictionary:
	for s in SPECIALTIES:
		if s["id"] == id:
			return s
	return SPECIALTIES[0]


func _spec_mission(id: String) -> Dictionary:
	var vid = Progress.home()
	var s = _spec(id)
	var mentor = Missions._npc("usta", Lang.f("progress_chief", {"title": Lang.head(s["title"], " ")}), "ninja")
	var spot = Missions._spot(vid, 250, 700)
	var steps = [{"kind": "talk", "at": Missions._inside(vid, 0.15, 0.4), "npc": mentor, "text": Lang.f("progress_talk_chief", {"title": s["title"]}), "say": "$progress_welcome_specialty_mastery_test_three$"}]
	match id:
		"sorgu":
			var w1 = Missions._npc("tanik1", "$progress_captured_spy$", "civ")
			steps.append({"kind": "talk", "at": Missions._inside(vid, 0.2, 0.5), "npc": w1, "text": "$progress_interrogate_captured_spy$", "say": "$progress_i_dont_know_anything$",
				"choices": [{"label": "$progress_calm_pressure_talk_about_their$", "ok": true, "vote": 1, "reply": "$progress_okay_their_camp_northern_pass$"}, {"label": "$progress_threaten$", "ok": false, "reply": "$progress_i_wont_say_anything_information$"}]})
			steps.append({"kind": "kill", "at": spot, "enemy": "rogue", "n": 4, "camp": true, "text": "$progress_bring_down_spy_network$"})
		"bariyer":
			steps.append({"kind": "defend", "at": spot, "enemy": "rogue", "waves": [3, 4, 4], "text": "$progress_defend_barrier_point_against_waves$"})
			steps.append({"kind": "points", "at": spot, "n": 4, "spread": 12, "label": "$progress_f_place_barrier_seal$", "fx": "tag", "text": "$progress_place_four_barrier_seals$"})
		"sensor":
			steps.append({"kind": "stealth", "at": spot, "enemy": "rogue", "n": 4, "goal": "$progress_secret_report$", "text": "$progress_infiltrate_camp_undetected_take_report$"})
			steps.append({"kind": "kill", "at": Missions._near_spot(spot, 200, 300), "enemy": "rogue", "n": 3, "text": "$progress_catch_ambushers_sensed$"})
		"zehir":
			steps.append({"kind": "collect", "at": spot, "item": "$progress_poisonous_plant$", "n": 5, "spread": 30, "guard": {"enemy": "bandit", "n": 2}, "text": "$progress_gather_poisonous_plants_5$"})
			steps.append({"kind": "kill", "at": Missions._near_spot(spot, 150, 250), "enemy": "bandit", "n": 4, "camp": true, "text": "$progress_neutralize_bandit_camp_test_antidote$"})
		"silah":
			steps.append({"kind": "kill", "at": spot, "enemy": "samurai", "n": 1, "boss": {"name": "$progress_tetsuo_wandering_swordmaster$", "hp": 1400.0, "level": 30, "power": 2.3}, "text": "$progress_defeat_swordmaster_duel$"})
		"egitmen":
			var kid = Missions._npc("cocuk", "$progress_taro_academy_student$", "kid")
			steps.append({"kind": "babysit", "at": Missions._inside(vid, 0.2, 0.4), "npc": kid, "time": 60.0, "text": "$progress_watch_over_academy_students_60$"})
			steps.append({"kind": "talk", "npc_id": "cocuk", "text": "$progress_give_student_final_lesson$", "say": "$progress_sensei_why_does_ninja_fight$",
				"choices": [{"label": "$progress_protect_ones_they_love$", "ok": true, "vote": 1, "reply": "$progress_ill_protect_everyone_too$"}, {"label": "$progress_be_strong$", "ok": false, "reply": "$progress_hmm_why_does_strength_matter$"}]})
	steps.append({"kind": "talk", "npc_id": "usta", "text": "$progress_return_chief$", "say": "$progress_youve_proven_mastery_youve_earned$"})
	return {"title": "Tokubetsu Jōnin: %s" % s["title"], "rank": "A", "village": vid, "hook": "Exams.specialty_done", "spec": id,
		"brief": s["desc"], "giver": s["title"], "steps": steps}


func specialty_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	var id = String(m.get("spec", "sorgu"))
	p()["specialty"] = id
	_spec_applied = false
	_apply_specialty()
	Hud.banner("$progress_tokubetsu_jonin$", _spec(id)["title"], Color(0.9, 0.75, 0.4))
	exam_finished.emit("specialty", true)


func _apply_specialty() -> void:
	var id = String(p().get("specialty", ""))
	if id == "" or _spec_applied:
		return
	_spec_applied = true
	var mods: Dictionary = _spec(id)["mods"]
	if not mods.is_empty():
		Buffs.add("uzmanlik", 1e9, mods)


func xp_mult() -> float:
	return 1.15 if String(p().get("specialty", "")) == "egitmen" else 1.0


# ================================================================== ANBU SEÇMELERİ (+ Kök teklifi)
func anbu_offer() -> void:
	var pr = p()
	if int(pr["rank"]) >= 4:
		Orgs.anbu_hq()
		return
	if int(pr["rank"]) < 3 or int(pr["level"]) < 130 or int(pr["missions_done"].get("S", 0)) < 2 or int(pr["missions_done"].get("A", 0)) < 8:
		Hud.dialog("ANBU", Lang.f("progress_no_unauthorized_entry_only_those", {"level": int(pr["level"]), "missions_done": int(pr["missions_done"].get("A", 0)), "missions_done2": int(pr["missions_done"].get("S", 0))}), [])
		return
	if Missions.active().get("hook", "") == "Exams.anbu_done":
		Hud.dialog("$progress_masked_guard$", "$progress_selection_underway_return_task$", [])
		return
	Hud.dialog("$progress_masked_guard$", "$progress_weve_been_expecting_anbu_selection$", [
		{"label": "$progress_i_accept$", "cb": func(): Missions.accept(_anbu_mission())},
		{"label": "$progress_not_now$", "cb": func(): pass}])


func _anbu_mission() -> Dictionary:
	var vid = Progress.home()
	var camp = Missions._spot(vid, 500, 1000)
	var hq = Game.to_map(find_point(["anbu"]))
	var root_agent = Missions._npc("kok", "$progress_unmasked_man_root$", "ninja")
	root_agent["look"]["face_style"] = "anbu_kus"
	return {"title": "$progress_anbu_selection$", "rank": "S", "village": vid, "hook": "Exams.anbu_done", "giver": "$progress_anbu_command$",
		"brief": "$progress_infiltrate_eliminate_prove_loyalty_anbu$",
		"steps": [
			{"kind": "goto", "at": Missions._near_spot(camp, 80, 100), "r": 10.0, "name": "$progress_target_area$", "night": true, "text": "$progress_when_night_falls_go_target$"},
			{"kind": "stealth", "at": camp, "enemy": "rogue", "n": 5, "goal": "$progress_encrypted_list$", "text": "$progress_take_encrypted_list_without_being$"},
			{"kind": "kill", "at": Missions._near_spot(camp, 160, 240), "enemy": "rogue", "n": 2, "boss": {"name": "$progress_sagiri_traitor_jonin$", "hp": 4200.0, "level": 68, "power": 3.0, "flee": true}, "text": "$progress_neutralize_traitor_list$"},
			{"kind": "talk", "at": [hq.x + 12, hq.y - 6], "npc": root_agent, "text": "$progress_someone_waiting_for_shadow_headquarters$",
				"say": "$progress_passed_selection_but_there_root$",
				"choices": [{"label": "$progress_i_secretly_join_root$", "ok": true, "vote": 100, "reply": "$progress_wise_seal_has_been_etched$"},
					{"label": "$progress_i_refuse_ill_report_this$", "ok": true, "vote": 1, "reply": "$progress_loyalty_so_be_but_shadows$"},
					{"label": "$progress_i_refuse_i_wont_tell$", "ok": true, "vote": 0, "reply": "$progress_silence_answer_too_our_door$"}]},
			{"kind": "goto", "at": [hq.x, hq.y], "r": 14.0, "name": "$progress_anbu_headquarters$", "text": "$progress_return_anbu_headquarters$"}]}


func anbu_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		Hud.dialog("$clans_anbu_commander$", "$progress_failed_selection_may_be_called$", [])
		return
	var votes = int(m.get("flags", {}).get("votes", 0))
	var f = flags()
	if votes >= 100:
		f["root_member"] = true
		LazyFx.g("Gear").grant(p(), "kok_maskesi")
	elif votes >= 1:
		f["root_reported"] = true
		Missions._rep(Progress.home(), 25)
	Progress.promote(4)
	LazyFx.g("Gear").grant(p(), "anbu_kurt")
	var hq = LazyFx.g("Journal").goal_target("anbu")   # karargâhı hemen göster: ok oraya (sonra haritanın yer listesinde hep var)
	if not hq.is_empty():
		var hp3: Vector3 = hq["pos"]
		p()["waypoint"] = [hp3.x, hp3.y, hp3.z, LazyFx.g("Lang").t("$progress_anbu_headquarters$")]
		p()["track"] = "waypoint"
	LazyFx.g("Journal").add("$progress_put_anbu_mask_name_now$", "milestone")
	var t = "$progress_put_mask_youre_anbu_now$"
	if f.get("root_reported", false):
		t += "$progress_because_reported_root_kage_trusts$"
	elif f.get("root_member", false):
		t += "$progress_root_missions_await_shadow_headquarters$"
	Hud.dialog("$clans_anbu_commander$", t, [])
	exam_finished.emit("anbu", true)


# ================================================================== olay kancaları (Progress yönlendirir)
func on_technique(id: String) -> void:
	if cur == "academy_kawarimi" and "kawarimi" in id and data.get("flying", false):
		_kawarimi_dodged()
		return
	if cur == "academy_practical":
		if id == String(data.get("task", "")) or (data.get("task", "") == "bunshin_no_jutsu" and id in ["bunshin_no_jutsu", "bunshin", "oboro_bunshin_no_jutsu"]):
			if data["task"] == "kawarimi" and float(data.get("t", 0.0)) < 0.0:
				return  # kunai gelmeden yapılan kawarimi sayılmaz
			_practical_next(true)


func on_hit(t: Node) -> void:
	if false and cur == "bell" and is_instance_valid(t) and t.has_meta("bell_sensei"):
		data["hits"] = int(data["hits"]) + 1
		if int(data["hits"]) % 9 == 0 and int(data["bells"]) < 2:
			data["bells"] = int(data["bells"]) + 1
			Combat.popup_text(t.global_position + Vector3.UP * 2.5, "$progress_bell$", Color(1, 0.85, 0.3))
			Hud.banner("$progress_bell_taken$", "%d / 2" % data["bells"], Color(1, 0.85, 0.3))
			Sfx.play("coin", null, 1.6)
			if int(data["bells"]) >= 2:
				data["t"] = minf(float(data["t"]), 3.0)


func on_dummy_broken(d: Node) -> void:
	if cur == "academy_targets" and is_instance_valid(d) and d.has_meta("exam_target") and not d.has_meta("counted"):
		d.set_meta("counted", true)
		data["broken"] = int(data["broken"]) + 1
		if int(data["broken"]) >= TARGETS:
			_academy_results()


func _process(dt: float) -> void:
	if Game.player == null or Game.profile.is_empty() or Game.paused:
		return
	if not _spec_applied and String(p().get("specialty", "")) != "":
		_apply_specialty()
	match cur:
		"academy_practical":
			data["t"] = float(data.get("t", 0.0)) + dt
			if float(data["t"]) > 45.0:
				_practical_next(false)
		"academy_targets":
			data["t"] = float(data["t"]) - dt
			Hud.objective_progress(Lang.f("progress_targets", {"broken": int(data["broken"]), "targets": TARGETS, "data": int(data["t"])}))
			if float(data["t"]) <= 0.0:
				_academy_results()
		"bell":
			_bell_tick(dt)
		"bell_wait":
			if Game.player.global_position.distance_to(find_point(["training"])) < 30.0:
				cur = ""
				bell_start()
		"":
			# kayıttan dönünce de çalışsın: mezun + adım 3 + antrenman alanına gelince hoca karşılar
			if Progress.story() == 3 and flags().get("academy_passed", false) and not Game.ui_open and Game.player:
				if Game.player.global_position.distance_to(find_point(["training"])) < 25.0:
					if not _bell_greeted:
						_bell_greeted = true
						var hi = Progress.home_info()
						Hud.dialog(LazyFx.g("GeninSquad").sensei_name(), "$progress_so_came_i_choose_my$",
							[{"label": "$progress_start_team_test$", "cb": bell_start}, {"label": "$progress_bit$", "cb": func(): pass}])
				else:
					_bell_greeted = false
	# Jōnin krizi: 4 dakika sınırı (görevin 3. adımı)
	var m = Missions.active()
	# süre görevin içinde tutulur (kayda girer: yeniden açınca sıfırdan başlamıyordu) ve "rehineyi kurtar" adımında da işler
	# (görev metni: "4 dakika içinde kaçak jōnini yen, rehineyi kurtar")
	if m.get("hook", "") == "Exams.jonin_done" and int(m.get("step", 0)) in [2, 3]:
		_crisis_t = float(m.get("crisis_t", 0.0)) + dt
		m["crisis_t"] = _crisis_t
		Hud.objective_progress(Lang.f("progress_crisis", {"crisis_t": maxi(0, int(240.0 - _crisis_t))}))
		if _crisis_t > 240.0:
			_crisis_t = 0.0
			m["crisis_t"] = 0.0
			Missions.fail("$progress_times_up_hostage_was_taken$")
	elif _crisis_t > 0.0 and m.get("hook", "") != "Exams.jonin_done":
		_crisis_t = 0.0
