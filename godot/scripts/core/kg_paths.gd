class_name KgPaths
extends RefCounted
## Kekkei genkai animedeki gibi kanla gelir, eğitimle öğrenilmez. Klan dışı yollar yalnız kanonda olanlar:
## - Klansız kan soyu (SOY): Darui'nin Ranton'u, Pakura'nın Shakuton'u gibi klan adı olmayan soylar (karakter yaratırken)
## - Jinchūriki: Son Gokū -> Yōton, Kokuō -> Futton (TailedBeasts.BEAST_NATURE)
## - Hücre nakli: Kök laboratuvarında Senju hücresi (Yamato / Danzō) -> Mokuton; Hashirama seviyesi teknikler yalnız Senju kanı
## - Usta-çırak: Jinton (kekkei tōta) Iwa'da Tsuchikage soyundan ustadan çırağa geçer
## - Göz nakli: Eyes (nakil göz çok chakra yer)

const RECIPES := {
	"hyoton": ["suiton", "fuuton"], "yoton": ["katon", "doton"], "futton": ["katon", "suiton"], "ranton": ["raiton", "suiton"],
	"shakuton": ["katon", "fuuton"], "bakuton": ["doton", "raiton"], "jiton": ["doton", "fuuton"],
}
const JINTON := ["fuuton", "katon", "doton"]
const BASE := ["katon", "suiton", "fuuton", "doton", "raiton"]
## Doğa birleştirme: iki doğanın ikisinde de bu ustalığa (Mastery.el_v) ulaşan onları tek chakrada birleştirir; Jinton üç doğa ister
const FUSE_AT := 20.0
const FUSE3_AT := 35.0


## Birleştirilebilecek ilk doğa (şartı dolmuş, henüz sahip olunmayan); yoksa ""
static func fusable(p: Dictionary) -> String:
	var els: Array = p.get("elements", [])
	var have: Array = p.get("natures", [])
	for n in RECIPES:
		if n in have or n in els:
			continue
		var r: Array = RECIPES[n]
		if r[0] in els and r[1] in els and Mastery.el_v(p, r[0]) >= FUSE_AT and Mastery.el_v(p, r[1]) >= FUSE_AT:
			return n
	if not "jinton" in have and JINTON.all(func(e): return e in els and Mastery.el_v(p, e) >= FUSE3_AT):
		return "jinton"
	return ""


## İki doğada ustalaşınca birleşim uyanır (teknik atarken, o an)
static func try_fuse(p: Dictionary) -> void:
	if p != Game.profile:
		return
	var n = fusable(p)
	if n == "":
		return
	Progress.awaken_nature(n, false)
	var parts: Array = JINTON if n == "jinton" else RECIPES[n]
	Hud.banner("$paths_nature_fusion$", "%s — %s" % [NAMES.get(n, n.capitalize()), " + ".join(parts.map(func(e): return Elements.NAMES.get(e, e)))], Color(0.9, 0.75, 0.3))
	Sfx.play("levelup", null, 0.6)
	if Game.player and is_instance_valid(Game.player):
		FX.aura(Game.player, Color(0.9, 0.75, 0.3), 2.0)


## Menü satırı: her doğanın ustalığı ve sıradaki birleşim ("Katon 12  •  Suiton 7  →  Futton: 20 / 20")
static func fuse_rows(p: Dictionary) -> Array:
	var els: Array = (p.get("elements", []) as Array).filter(func(e): return e in BASE)
	var out: Array = []
	for n in RECIPES:
		var r: Array = RECIPES[n]
		if not (r[0] in els and r[1] in els):
			continue
		var done = n in p.get("natures", [])
		out.append([String(NAMES.get(n, n)), String(Elements.NAMES.get(r[0], r[0])), mini(int(Mastery.el_v(p, r[0])), int(FUSE_AT)), String(Elements.NAMES.get(r[1], r[1])), mini(int(Mastery.el_v(p, r[1])), int(FUSE_AT)), done])
	return out
const NAMES := {"hyoton": "$paths_hyoton_ice$", "yoton": "$paths_yoton_lava$", "futton": "$paths_futton_boiling_steam$", "ranton": "$paths_ranton_storm$",
	"shakuton": "$paths_shakuton_scorch$", "bakuton": "$paths_bakuton_explosion$", "jiton": "$clans_sabaku_kg$", "jinton": "$paths_jinton_dust_kekkei_tota$", "koton": "$paths_koton_steel$", "taiton": "$paths_taiton_typhoon$", "meiton": "$paths_meiton_dark$", "jinton_swift": "$paths_jinton_swift$", "deiton": "$paths_deiton_mud$"}
## Klansız kan soyları: doğa, uyanış seviyesi (kan doğuştan gelir: baştan uyanık, klanlardaki gibi), hangi köylerde doğar
const SOY := {
	"ranton": {"name": "$paths_ranton_bloodline$", "nature": "ranton", "level": 1, "villages": ["kumo"], "desc": "$paths_clanless_bloodline_kumo_like_darui$"},
	"yoton": {"name": "$paths_yoton_bloodline$", "nature": "yoton", "level": 1, "villages": ["iwa"], "desc": "$paths_blood_that_melts_fire_earth$"},
	"bakuton": {"name": "$paths_bakuton_bloodline$", "nature": "bakuton", "level": 1, "villages": ["iwa"], "desc": "$paths_blood_iwas_explosion_corps_like$"},
	"shakuton": {"name": "$paths_shakuton_bloodline$", "nature": "shakuton", "level": 1, "villages": ["suna", "kusa"], "desc": "$paths_rare_bloodline_suna_like_pakura$"},
	"koton": {"name": "$paths_koton_bloodline$", "nature": "koton", "level": 1, "chance": 0.04, "villages": ["iwa"], "desc": "$paths_rare_blood_like_metoro_konjiki$"},
	"taiton": {"name": "$paths_taiton_bloodline$", "nature": "taiton", "level": 1, "chance": 0.03, "villages": ["kiri"], "desc": "$paths_rare_blood_born_islands_land$"},
	"meiton": {"name": "$paths_meiton_bloodline$", "nature": "meiton", "level": 1, "chance": 0.01, "villages": ["konoha", "suna", "kiri", "kumo", "iwa"], "desc": "$paths_rare_blood_unknown_name_hiruko$"},
	"jinton_swift": {"name": "$paths_swift_bloodline$", "nature": "jinton_swift", "level": 1, "chance": 0.01, "villages": ["konoha", "suna", "kiri", "kumo", "iwa", "kusa"], "desc": "$paths_rare_blood_unknown_name_hiruko_2$"},
	"deiton": {"name": "$paths_deiton_bloodline$", "nature": "deiton", "level": 1, "chance": 0.02, "villages": ["iwa", "kiri"], "desc": "$paths_little_known_blood_like_ameyukis$"},
	"shoton": {"name": "$paths_shoton_bloodline$", "nature": "shoton", "level": 1, "villages": ["konoha", "suna", "kiri", "kumo", "iwa"], "desc": "$paths_rarely_born_crystal_blood_like$"},
}
## Kök laboratuvarı (Senju hücresi nakli) şartları
const LAB_LEVEL := 30
const LAB_COST_MULT := 1.3   # nakil hücreyle Mokuton chakrayı daha çok yer (beden yabancı hücreyle savaşır)
## Özel yerler (dünya harita koordinatı ülke merkezine göre)
const SITES := {
	"dust": {"country": "earth", "off": Vector2(2200, -4200), "nature": "jinton", "level": 70, "title": "$paths_master_dust$"},
	"lab": {"country": "fire", "off": Vector2(3100, -2300), "nature": "mokuton", "level": LAB_LEVEL, "title": "$eyes_roots_abandoned_laboratory$"},
	# Ay Mabedi (Tenseigan) Ōtsutsuki bölümüne kadar kapalı: "moon": {"country": "north", "off": Vector2(1500, 1200), "nature": "", "level": 40, "title": "Ay Mabedi"},
}


static func pr() -> Dictionary:
	return Game.profile


## Oyuncunun bir doğadaki ustalığı: o doğadan öğrendiği jutsu sayısı
static func mastery(n: String) -> int:
	var c = 0
	for jid in pr().get("learned", []):
		var jv = Data.jutsu.get(jid, {})
		if not jv is Dictionary:
			continue
		var j: Dictionary = jv
		if String(j.get("element", "")) == n or n in j.get("elements", []):
			c += 1
	return c


static func knows(n: String) -> bool:
	return n in pr().get("elements", [])


static func _here() -> Array:
	var m = Game.to_map(Game.player.global_position)
	return [m.x, m.y]


static func _near(at: Array, d: float) -> Array:
	var a = randf() * TAU
	return [float(at[0]) + cos(a) * d, float(at[1]) + sin(a) * d]


## Keşiş / volkan / toz tapınağı görevleri
static func site_quest(kind: String, at: Array) -> Dictionary:
	match kind:
		"lab":
			return {"title": "$paths_senju_cells$", "rank": "A", "village": Progress.home(), "hook": "Progress.kg_quest_done", "kg": "mokuton_nakil",
				"brief": "$paths_roots_abandoned_laboratory_holds_records$",
				"steps": [
					{"kind": "goto", "at": at, "r": 10.0, "name": "$paths_laboratory_entrance$", "text": "$paths_find_laboratory_entrance$"},
					{"kind": "collect", "at": _near(at, 90.0), "item": "$paths_experiment_record$", "n": 5, "spread": 22, "text": "$paths_gather_scattered_experiment_records_5$"},
					{"kind": "kill", "at": _near(at, 260.0), "enemy": "rogue", "n": 3, "camp": true,
						"boss": {"name": "$paths_escaped_subject_number_forty_seven$", "hp": 2600.0, "level": 34, "power": 2.8}, "text": "$paths_stop_escaped_subject_whose_body$"},
					{"kind": "points", "at": at, "n": 1, "spread": 2, "label": "$paths_f_open_cell_container_undergo$", "fx": "seal", "text": "$paths_undergo_transplant_with_last_cell$"},
					{"kind": "defend", "at": at, "enemy": "rogue", "waves": [2, 3, 3], "text": "$paths_hold_out_against_root_agents$"}]}
		"moon":
			return {"title": "$paths_moon_sanctuary_secret_rank$", "rank": "S", "village": Progress.home(), "hook": "Progress.kg_quest_done", "kg": "tenseigan",
				"brief": "$paths_moon_chakra_ancient_line_that$",
				"steps": [
					{"kind": "points", "at": at, "n": 5, "spread": 22, "label": "$paths_f_release_moon_seal$", "fx": "seal", "text": "$paths_release_moon_seals_see_with$"},
					{"kind": "kill", "at": _near(at, 260.0), "enemy": "rogue", "n": 3, "camp": true,
						"boss": {"name": "$paths_moon_sanctuary_guardian$", "hp": 3800.0, "level": 50, "power": 3.8}, "text": "$paths_defeat_guardian_protecting_seals$"},
					{"kind": "goto", "at": at, "r": 10.0, "name": "$paths_moon_altar$", "text": "$paths_return_altar_take_moon_chakra$"}]}
		"dust":
			return {"title": "$paths_dust_temple_secret_rank$", "rank": "S", "village": Progress.home(), "hook": "Progress.kg_quest_done", "kg": "jinton",
				"brief": "$paths_temple_beneath_sands_hides_forbidden$",
				"steps": [
					{"kind": "track", "from": at, "to": _near(at, 700.0), "text": "$paths_follow_ancient_tracks_sand$"},
					{"kind": "kill", "at": _near(at, 700.0), "enemy": "rogue", "n": 4, "camp": true,
						"boss": {"name": "$paths_dust_temple_guardian$", "hp": 4500.0, "level": 75, "power": 4.2}, "text": "$paths_defeat_temple_guardian$"},
					{"kind": "goto", "at": at, "r": 12.0, "name": "$paths_temple_altar$", "text": "$paths_return_altar_learn_secret_dust$"}]}
	return {}


## Özel yer etkileşimi (Progress.interact "kg_site")
static func interact_site(it: Dictionary) -> void:
	var kind: String = it.get("site", "")
	var s: Dictionary = SITES.get(kind, {})
	var p = pr()
	var nat: String = s.get("nature", "")
	if kind == "moon":
		_moon_site(it, s)
		return
	if Progress.has_nature(nat):
		Hud.dialog(s["title"], "$paths_blood_cells_already_body_keep$" if kind == "lab" else "$paths_secret_dust_yours_now_keep$", [])
		return
	var at = [Game.to_map(it["pos"]).x, Game.to_map(it["pos"]).y]
	var need = ""
	if kind == "dust":
		# Jinton yalnız Iwa'da, Tsuchikage soyunun ustasından çırağına geçer (Mū -> Ōnoki)
		if Progress.home() != "iwa":
			need = "$paths_master_only_gives_secret_shinobi$"
		for n in JINTON:
			if need == "" and not knows(n):
				need = "$paths_must_know_three_natures_futon$"
		if need == "" and Gear.eff_rank(p) < 3:
			need = "$paths_this_secret_only_revealed_jonin$"
		if need == "" and int(p["missions_done"].get("S", 0)) < 1:
			need = "$paths_must_have_completed_at_least$"
	elif kind == "lab":
		if String(p.get("clan", "")) == "senju":
			need = "$paths_senju_blood_already_carries_these$"
		elif Gear.eff_rank(p) < 2:
			need = "$paths_according_records_subjects_were_at$"
	if need == "" and int(p.get("level", 1)) < int(s["level"]):
		need = Lang.tf("paths_youre_not_ready_yet_power", {"level": int(s["level"])})
	var intro = {"lab": "$paths_root_lab_intro$",
		"dust": "$paths_hut_carved_into_rocks_old$"}.get(kind, "")
	# 2026-12-14 Discord: "Root lab intro is in Turkish": parçalar birleştirilmeden önce çevrilir (birleşik metin çeviride eşleşmiyordu)
	intro = LazyFx.g("Lang").t(intro)
	need = LazyFx.g("Lang").t(need) if need != "" else ""
	if need != "":
		Hud.dialog(s["title"], intro + "\n\n" + need, [])
		return
	if not Missions.active().is_empty():
		Hud.dialog(s["title"], intro + "\n\n" + LazyFx.g("Lang").t("$paths_finish_current_mission_first$"), [])
		return
	Hud.dialog(s["title"], intro, [{"label": "$paths_accept_trial$", "cb": func(): Missions.accept(site_quest(kind, at))}])


## Ay Mabedi: ustalaşmış (3/3) iki Byakugan + Sv.40, yalnız gece açılır
static func _moon_site(it: Dictionary, s: Dictionary) -> void:
	var p = pr()
	var intro = "$paths_pale_blue_moon_carved_into$"
	var both = true
	for slot in ["sag_goz", "sol_goz"]:
		var g = Gear.equipped(p, slot)
		if g.is_empty() or g["id"] != "goz_byakugan" or int(g.get("lvl", 1)) < 3:
			both = false
	var have = Gear.equipped(p, "sag_goz").get("id", "") == "goz_tenseigan"
	if have:
		Hud.dialog(s["title"], "$paths_moon_altar_now_shines_eyes$", [])
		return
	var need = ""
	if not both:
		need = "$paths_seals_can_only_be_seen$"
	elif int(p.get("level", 1)) < int(s["level"]):
		need = Lang.tf("paths_youre_not_ready_yet_power", {"level": int(s["level"])})
	else:
		var tod = float(Game.world.env.time_of_day) if Game.world and Game.world.get("env") else 0.5
		if not (tod < 0.2 or tod > 0.8):
			need = "$paths_seals_only_visible_moonlight_come$"
	if need == "":
		intro = "$paths_looking_with_byakugan_see_ancient$"
	if need != "":
		Hud.dialog(s["title"], intro + "

" + need, [])
		return
	if not Missions.active().is_empty():
		Hud.dialog(s["title"], intro + "\n\n" + "$paths_finish_current_mission_first$", [])
		return
	var at = [Game.to_map(it["pos"]).x, Game.to_map(it["pos"]).y]
	Hud.dialog(s["title"], intro, [{"label": "$paths_release_seals$", "cb": func(): Missions.accept(site_quest("moon", at))}])


## Görev bitince: uyanış
static func quest_done(m: Dictionary, ok: bool) -> void:
	if not ok:
		return
	var kg: String = m.get("kg", "")
	if kg == "":
		return
	if kg == "tenseigan":
		var ey = Game.player.combat.modes.eyes if Game.player and Game.player.combat and Game.player.combat.modes else null
		if ey:
			ey._replace_eyes("goz_tenseigan", ["sag_goz", "sol_goz"], 3)
		Hud.banner("TENSEIGAN", "$paths_moons_ancient_chakra_turned_byakugan$", Color(0.55, 0.8, 1.0))
		Sfx.play("chakra", Game.player.global_position, 0.6)
		FX.aura(Game.player, Color(0.55, 0.8, 1.0), 2.0)
		return
	if kg == "mokuton_nakil":   # Senju hücresi nakli: Mokuton açılır, beden hücreyle savaşır (chakra bedeli)
		pr()["flags"]["senju_cells"] = true
		Progress.awaken_nature("mokuton")
		Hud.msg("$paths_senju_cells_have_taken_root$", Color(0.55, 0.85, 0.45), 5.0)
		return
	Progress.awaken_nature(kg)
	if kg == "jinton":
		Hud.msg("$paths_kekkei_tota_three_natures_now$", Color(0.95, 0.9, 0.7), 4.0)


## Özel yerin dünya konumu (build_all ile aynı hesap): harita işareti için
static func site_world(kind: String) -> Vector3:
	var s: Dictionary = SITES.get(kind, {})
	if s.is_empty():
		return Vector3.INF
	for cc in Game.world_info["countries"]:
		if cc["id"] == s["country"]:
			var p = Vector2(float(cc["x"]), float(cc["y"])) + s["off"]
			if Game.terrain_height(p.x, -p.y) < 1.0:
				p = Vector2(float(cc["x"]), float(cc["y"])) + s["off"] * 0.5
			var w: Vector3 = Game.from_map(p)
			w.y = Game.ground_height(w.x, w.z)
			return w
	return Vector3.INF


## Dünyaya keşiş kulübesi, krater ve toz tapınağı yerleştir (World.build -> Sites)
static func build_all(parent: Node3D) -> void:
	for kind in SITES:
		var s: Dictionary = SITES[kind]
		var c = {}
		for cc in Game.world_info["countries"]:
			if cc["id"] == s["country"]:
				c = cc
		if c.is_empty():
			continue
		var p = Vector2(float(c["x"]), float(c["y"])) + s["off"]
		var base = Game.terrain_height(p.x, -p.y)
		if base < 1.0:
			p = Vector2(float(c["x"]), float(c["y"])) + s["off"] * 0.5
			base = Game.terrain_height(p.x, -p.y)
		var b = Builder.new(parent, p.x, p.y, base, "KG_%s" % kind)
		var g = func(x: float, n: float) -> float:
			return Game.terrain_height(p.x + x, -(p.y + n)) - base
		match kind:
			"lab":
				# yamaca gömülü beton sığınak, paslı kapı, kırık deney tüpleri ve kapıdan taşmış kurumuş kökler
				var y = g.call(0, 0)
				var stone = Color(0.42, 0.42, 0.4)
				b.box(Vector3(0, y + 2.2, 4), Vector3(12, 4.4, 9), stone)
				b.box(Vector3(0, y + 4.6, 4), Vector3(12.6, 0.5, 9.6), stone.darkened(0.2))
				b.box(Vector3(0, y + 1.5, -0.55), Vector3(2.6, 3.0, 0.2), Color(0.32, 0.2, 0.14), 0.0, false)   # paslı kapı
				b.kanji(Vector3(0, y + 3.7, -0.5), "根", 1.2, Color(0.15, 0.12, 0.1), 0)
				for k in 5:   # kırık cam tüpler
					var x = -5.0 + k * 2.5
					b.cyl(Vector3(x, g.call(x, -5) + 0.9, -5), 0.45, 1.8, Color(0.55, 0.7, 0.65), true, 10)
					b.cyl(Vector3(x, g.call(x, -5) + 1.9, -5), 0.5, 0.15, Color(0.3, 0.3, 0.3), true, 10)
				for k in 7:   # kapıdan ve çatlaklardan taşmış kurumuş Mokuton kökleri
					var a2 = -0.9 + k * 0.3
					b.cyl(Vector3(sin(a2) * 3.0, y + 0.25, -1.0 - cos(a2) * 2.0), 0.18, 0.5, Color(0.36, 0.26, 0.17), true, 6)
				b.lantern(-3.0, -2.0)
				b.interact(Vector3(0, y, -2.5), 7, "kg_site", "$paths_f_examine_laboratory_door$", {"site": "lab"})
			"dust":
				var y = g.call(0, 0)
				for i in 8:
					var a = TAU * i / 8.0
					b.box(Vector3(cos(a) * 14, y + 3.5, sin(a) * 14), Vector3(1.6, 7.0 if i % 3 != 0 else 3.0, 1.6), Color(0.78, 0.68, 0.5))
				b.box(Vector3(0, y + 0.6, 0), Vector3(9, 1.2, 9), Color(0.7, 0.6, 0.45))
				b.box(Vector3(0, y + 2.2, 0), Vector3(2.2, 2.2, 2.2), Color(0.95, 0.92, 0.85))  # toz küpü sunağı
				b.interact(Vector3(0, y, -6), 7, "kg_site", "$paths_f_talk_old_master$", {"site": "dust"})
			"moon":
				var y = g.call(0, 0)
				b.cyl(Vector3(0, y + 0.4, 0), 18.0, 0.8, Color(0.82, 0.84, 0.9), true, 24)   # ay biçimli taş kaide
				for i in 6:   # hilal sütunları
					var a = TAU * i / 6.0
					b.box(Vector3(cos(a) * 7.5, y + 3.0, sin(a) * 7.5), Vector3(1.1, 5.2, 1.1), Color(0.75, 0.78, 0.88))
					b.box(Vector3(cos(a) * 7.5, y + 5.75, sin(a) * 7.5), Vector3(1.6, 0.3, 1.6), Color(0.6, 0.65, 0.8))
				b.box(Vector3(0, y + 1.5, 0), Vector3(2.4, 1.4, 1.2), Color(0.88, 0.9, 0.95))   # sunak
				b.cyl(Vector3(0, y + 3.2, 0), 1.8, 0.25, Color(0.6, 0.8, 1.0), false, 20)   # oyulmuş ay diski
				b.lantern(3.0, -6.0)
				b.lantern(-3.0, -6.0)
				b.interact(Vector3(0, y, -4.5), 7, "kg_site", "$paths_f_look_at_moon_altar$", {"site": "moon"})
		b.finish()
