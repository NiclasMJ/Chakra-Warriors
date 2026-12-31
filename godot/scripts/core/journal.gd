class_name Journal
extends RefCounted
## "Yolun": oyuncunun kendi hikâyesi. Sabit bir ana hikâye yok; Akademi'den mezun olduktan sonra (Progress.story() >= FREE)
## oyuncu kendi hedeflerini seçer, dünyada yaşadıkları günlüğe (kronik) yazılır, yenildiği bir rakip yıllar sonra geri dönebilir.
## Profil: profile["journal"] = [{"lv", "rank", "text", "kind"}], profile["goals"] = [id...], profile["rival"] = {...}, profile["seed"]

const FREE := 4          # 0..3 Akademi başlangıcı; 4 ve üstü serbest oyun
const MAX_LOG := 200

## Seçilebilir kişisel hedefler (hepsi isteğe bağlı; birden fazla seçilebilir)
const GOALS := {
	"chunin": {"name": "$progress_become_chunin$", "desc": "$progress_with_power_30_8_d$", "icon": "star"},
	"jonin": {"name": "$progress_become_jonin$", "desc": "$progress_as_chunin_with_power_90$", "icon": "star"},
	"anbu": {"name": "$progress_join_anbu$", "desc": "$progress_with_jonin_rank_power_130$", "icon": "mask"},
	"kage": {"name": "$progress_become_villages_kage$", "desc": "$progress_candidacy_with_power_180_5$", "icon": "crown"},
	"legend": {"name": "$progress_join_legendary_path$", "desc": "$progress_follow_rumours_find_hidden_master$", "icon": "scroll"},
	"beast": {"name": "$progress_bond_with_tailed_beast$", "desc": "$progress_seal_beast_or_come_terms$", "icon": "flame"},
	"summon": {"name": "$progress_sign_summoning_contract$", "desc": "$progress_find_contract_masters_hidden_realms$", "icon": "scroll"},
	"explore": {"name": "$progress_see_five_great_villages$", "desc": "$progress_set_foot_konoha_suna_kiri$", "icon": "map"},
	"dojutsu": {"name": "$progress_awaken_dojutsu$", "desc": "$progress_clans_eye_or_some_other$", "icon": "eye"},
	"master": {"name": "$progress_master_40_jutsu$", "desc": "$progress_scrolls_teachers_clan_paths_learn$", "icon": "book"},
	"bingo": {"name": "$progress_bounty_hunter_5_bingo_entries$", "desc": "$progress_capture_or_defeat_5_rogues$", "icon": "target"},
	"rep": {"name": "$progress_become_villages_hero$", "desc": "$progress_raise_reputation_village_150$", "icon": "heart"},
	"sage": {"name": "$progress_become_sage$", "desc": "$progress_learn_control_natural_energy$", "icon": "leaf"},
	"rich": {"name": "$progress_save_100_000_ryo$", "desc": "$progress_missions_bounties_trade_or_other$", "icon": "coin"},
	"rogue": {"name": "$progress_desert_village$", "desc": "$progress_slash_headband_walk_own_path$", "icon": "skull"},
}

static var _t := 0.0


static func pr() -> Dictionary:
	return Game.profile


static func is_free() -> bool:
	return not pr().is_empty() and int(pr().get("story", 0)) >= FREE


# ------------------------------------------------------------------ kronik
## Günlüğe bir satır: "Güç 12 • Genin — Kumo'da bir tüccarı haydutlardan kurtardın."
static func add(text: String, kind := "") -> void:
	if pr().is_empty():
		return
	if not pr().has("journal") or not pr()["journal"] is Array:
		pr()["journal"] = []
	var j: Array = pr()["journal"]
	j.append({"lv": int(pr().get("level", 1)), "rank": Data.RANKS[clampi(int(pr().get("rank", 0)), 0, Data.RANKS.size() - 1)], "text": text, "kind": kind})
	if j.size() > MAX_LOG:
		j.remove_at(0)


static func entries() -> Array:
	return pr().get("journal", []) if pr().get("journal") is Array else []


# ------------------------------------------------------------------ hedefler
static func goals() -> Array:
	if not pr().get("goals") is Array:
		pr()["goals"] = []
	return pr()["goals"]


static func done_goals() -> Array:
	if not pr().get("goals_done") is Array:
		pr()["goals_done"] = []
	return pr()["goals_done"]


static func pick(id: String) -> void:
	if id in goals() or id in done_goals() or not GOALS.has(id):
		return
	goals().append(id)
	add(Lang.f("progress_set_yourself_goal", {"goals": Lang.who(GOALS[id])}), "goal")
	Hud.objective_changed()


static func drop(id: String) -> void:
	goals().erase(id)
	if String(pr().get("track", "")) == "goal:" + id:
		pr()["track"] = ""
	Hud.objective_changed()


static func goal_done(id: String) -> bool:
	var p = pr()
	var rk = int(p.get("rank", 0))
	match id:
		"chunin": return rk >= 2
		"jonin": return rk >= 3
		"anbu": return rk >= 4
		"kage": return rk >= 6
		"legend":
			for k in (p.get("paths", {}) as Dictionary):
				if int(p["paths"][k].get("s", 0)) >= 4:
					return true
			return false
		"beast": return TailedBeasts.player_jinchuriki() != ""
		"summon": return "kuchiyose" in p.get("learned", [])
		"explore":
			for v in ["konoha", "suna", "kiri", "kumo", "iwa"]:
				if not v in p.get("visited", []):
					return false
			return true
		"dojutsu": return (p.get("look", {}) as Dictionary).get("eye_r") != null or (p.get("look", {}) as Dictionary).get("eye_l") != null
		"master": return (p.get("learned", []) as Array).size() >= 40
		"bingo": return int(p.get("stats", {}).get("bingo_caught", 0)) >= 5
		"rep": return int(p.get("rep", {}).get(Progress.home(), 0)) >= 150
		"sage": return "sage" in p.get("skills", [])
		"rich": return int(p.get("ryo", 0)) >= 100000
		"rogue": return Orgs.is_rogue()
	return false


## Hedefin ilerleme notu (UI)
static func goal_progress(id: String) -> String:
	var p = pr()
	match id:
		"chunin": return Lang.tf("progress_power_30_d_rank_8", {"level": int(p["level"]), "missions_done": int(p["missions_done"].get("D", 0)), "missions_done2": int(p["missions_done"].get("C", 0))})
		"jonin": return Lang.tf("progress_power_90_b_rank_6", {"level": int(p["level"]), "missions_done": int(p["missions_done"].get("B", 0)), "missions_done2": int(p["missions_done"].get("A", 0))})
		"anbu": return Lang.tf("progress_power_130_rank_8_rank", {"level": int(p["level"]), "missions_done": int(p["missions_done"].get("A", 0)), "missions_done2": int(p["missions_done"].get("S", 0))})
		"kage": return Lang.tf("progress_power_180_rank_5_candidacy", {"level": int(p["level"]), "missions_done": int(p["missions_done"].get("S", 0))})
		"explore":
			var n = 0
			for v in ["konoha", "suna", "kiri", "kumo", "iwa"]:
				if v in p.get("visited", []):
					n += 1
			return Lang.tf("progress_5_villages", {"n": n})
		"master": return LazyFx.g("Lang").t("%d/40 jutsu") % (p.get("learned", []) as Array).size()
		"bingo": return Lang.tf("progress_5_rogues", {"bingo_caught": int(p.get("stats", {}).get("bingo_caught", 0))})
		"rep": return Lang.tf("progress_reputation_150", {"rep": int(p.get("rep", {}).get(Progress.home(), 0))})
		"rich": return Lang.tf("progress_100_000_ryo", {"ryo": int(p.get("ryo", 0))})
	return ""


## Hedefin dünyadaki yönü (takip oku için): {pos, name} ya da boş
static func goal_target(id: String) -> Dictionary:
	var kind = {"chunin": "chunin_exam", "jonin": "mission_board", "anbu": "anbu", "kage": "mission_board", "summon": "contract_keeper",
		"sage": "sage", "bingo": "bounty_board", "rep": "mission_board", "legend": "path_mentor"}.get(id, "")
	if id == "explore":
		var best = {}
		var bd = 1e12
		var pm = Game.to_map(Game.player.global_position) if Game.player else Vector2.ZERO
		for v in ["konoha", "suna", "kiri", "kumo", "iwa"]:
			if v in pr().get("visited", []) or Game.village(v).is_empty():
				continue
			var vv = Game.village(v)
			var d = pm.distance_to(Vector2(vv["x"], vv["y"]))
			if d < bd:
				bd = d
				best = {"pos": Game.from_map(Vector2(vv["x"], vv["y"])), "name": String(vv.get("name", v))}
		return best
	if kind == "":
		return {}
	var hv = Game.village(Progress.home())
	var hc = Vector2(float(hv.get("x", 0)), float(hv.get("y", 0)))
	var res = {}
	var bd2 = 1e12
	for it in Interact.items:
		if it.get("interior", false) or (it["kind"] != kind and it.get("alias", "") != kind):
			continue
		var d = Game.to_map(it["pos"]).distance_to(hc)
		if d < bd2:
			bd2 = d
			res = {"pos": it["pos"], "name": GOALS[id]["name"]}
	return res


## Takip edilmiyorsa oku gösterilecek ilk hedef
static func primary_target() -> Dictionary:
	for g in goals():
		var t = goal_target(String(g))
		if not t.is_empty():
			return t
	return {}


## HUD hedef satırı (serbest oyunda)
static func objective_text() -> String:
	var gs = goals()
	if gs.is_empty():
		if Orgs.is_rogue():
			return "$progress_youre_rogue_ninja_stay_away$"
		return "$progress_path_open_take_work_from$"
	var parts = []
	for g in gs:
		var pg = goal_progress(String(g))
		parts.append(GOALS[g]["name"] + (" (%s)" % pg if pg != "" else ""))
	return "$progress_goals$" + ", ".join(parts)


# ------------------------------------------------------------------ zaman içinde kontroller (Progress._process'ten)
static func tick(dt: float) -> void:
	if not is_free():
		return
	_t += dt
	if _t < 2.0:
		return
	_t = 0.0
	for g in goals().duplicate():
		if goal_done(String(g)):
			goals().erase(g)
			done_goals().append(g)
			add(Lang.f("progress_reached_goal", {"goals": Lang.who(GOALS[g])}), "goal_done")
			Hud.banner("$progress_goal_complete$", GOALS[g]["name"], Color(1, 0.85, 0.4))
			Progress.add_xp(300 + 25 * int(pr().get("level", 1)))
			Sfx.play("levelup", null, 1.2, 0.6)
			Hud.objective_changed()
	_rival_tick(2.0)
	Legacy.duel_tick()   # son düello: seçtiğin rakibin bekleme yerine varınca sahne


# ------------------------------------------------------------------ rakip: seni yenen biri geri döner
static func on_player_defeated() -> void:
	if not is_free() or Game.player == null:
		return
	var e = Combat.nearest_enemy(Game.player, 35.0)
	if e == null or not e is Enemy or e.get("arch") == null:
		return
	var a: Dictionary = e.arch
	if a.has("beast") or e.has_meta("bingo_id") or e.has_meta("hunter_nin") or not String(a.get("kind", "")) in ["rogue", "oto", "kumo", "kiri", "iwa", "suna", "samurai", "genin_rival", "bandit"]:
		return
	var nm = String(e.display_name)
	pr()["rival"] = {"name": nm, "kind": String(a["kind"]), "element": String(a.get("element", "")), "level": int(e.level), "wins": int(pr().get("rival", {}).get("wins", 0)) + 1 if String(pr().get("rival", {}).get("name", "")) == nm else 1, "t": 0.0}
	add(Lang.f("progress_knocked_down_wont_forget_that", {"who": nm}), "rival")


static func _rival_tick(dt: float) -> void:
	var r = pr().get("rival")
	if not r is Dictionary or r.is_empty() or Game.player == null or Game.ui_open:
		return
	r["t"] = float(r.get("t", 0.0)) + dt
	if float(r["t"]) < 1500.0 or r.get("active", false):   # en erken 25 dk'da bir (8 dk idi)
		return
	if not Missions.active().is_empty() or int(ChuninExam.stage) != 0 or Exams.cur != "":
		return   # görevdeyken / sınavdayken rakip araya girmez
	# köy dışında, savaş yokken ara sıra karşına çıkar
	var m = Game.to_map(Game.player.global_position)
	for v in Game.world_info.get("villages", []):
		if m.distance_to(Vector2(v["x"], v["y"])) < float(v["r"]) + 60.0:
			return
	if randf() > 0.03:
		return
	r["active"] = true
	var e = Enemy.new()
	var wq: Dictionary = WorldPeople.get_p(String(r.get("pid", ""))) if r.has("pid") else {}
	var a = WorldPeople.arch_of(wq) if not wq.is_empty() and WorldPeople.alive(wq) else Enemy.archetype(String(r["kind"]) if String(r["kind"]) in ["rogue", "oto", "kumo", "kiri", "iwa", "suna", "samurai", "genin_rival", "bandit"] else "rogue", 0)
	a["respawn"] = false
	a["name"] = "$progress_rival$" + Lang.src(String(r["name"])).replace("«Rakip» ", "").replace("«Rival» ", "")
	# rakip seni yenen kişinin Güç'üyle döner ve kendi hızıyla güçlenir: her karşılaşmada biraz daha güçlü
	# (eskiden kayıttaki "level" okunmuyordu: kim yenerse yensin Güç 6-12 + ayrı can formülü -> tek vuruşluk)
	var rlv = int(r.get("lv", r.get("level", randi_range(6, 12))))
	r["lv"] = rlv + randi_range(2, 5)
	if String(r.get("element", "")) != "":
		a["element"] = r["element"]
	Stats.npc_ninja(a, rlv, 1.2)   # ortak NPC eğrisi; seni bir kez yenmiş biri: köy jōnin takımı payı
	var auto = Enemy.auto_jutsu(String(r["kind"]), String(a["element"]), rlv)
	if not auto.is_empty():
		a["jutsu"] = auto
	e.setup(a)
	e.set_meta("rival", true)
	Game.player.get_tree().current_scene.add_child(e)
	var q = Game.player.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 22.0
	q.y = Game.ground_height(q.x, q.z)
	e.global_position = q
	e.home = q
	if not wq.is_empty():
		WorldPeople.after_spawn(e, wq)
	if r.has("parent"):   # son düelloda anneni / babanı öldüren: intikam
		Hud.banner("$progress_revenge$", Lang.f("progress_child_huh_have_their_eyes", {"who": Lang.who(r), "parent": String(r["parent"]).split(" ")[-1]}), Color(1, 0.4, 0.3))
	else:
		Hud.banner("$progress_familiar_face$", Lang.f("progress_i_found_again_think_ill", {"who": Lang.who(r)}), Color(1, 0.5, 0.35))
	Hud.boss_bar(e)


static func on_enemy_killed(e: Node) -> void:
	if e.has_meta("rival"):
		var r: Dictionary = pr().get("rival", {})
		if r.has("parent"):
			add(Lang.f("progress_i_avenged_has_fallen", {"parent": String(r["parent"]), "who": Lang.who(r)}), "rival")
			Hud.banner("$progress_revenge_taken$", Lang.f("progress_can_finally_rest_peace", {"parent": String(r["parent"])}), Color(1, 0.85, 0.4))
		else:
			add(Lang.f("progress_this_time_defeated_who_once", {"who": String(r.get("name", "rakibin"))}), "rival")
			Hud.banner("$progress_rematch$", "$progress_defeated_old_rival$", Color(1, 0.85, 0.4))
		Progress.add_xp(200 + 30 * int(pr().get("level", 1)))
		pr()["rival"] = {}
	elif e.has_meta("bingo_id"):
		pr()["stats"]["bingo_caught"] = int(pr()["stats"].get("bingo_caught", 0)) + 1
		add(Lang.f("progress_from_bingo_book_no_longer", {"display_name": String(e.display_name)}), "bingo")


## Eski kayıtlar: Naruto hikâye adımları (4..14) serbest oyuna çevrilir
static func migrate(p: Dictionary) -> void:
	# zaten chūnin ve üstü olan kayıtlar Kage Bunshin'i alır (terfide verilir; önce öğrenmenin yolu yoktu)
	if int(p.get("rank", 0)) >= 2 and p.get("learned") is Array and not "bunshin" in p["learned"]:
		(p["learned"] as Array).append("bunshin")
	# Bijūgan oyundan kaldırıldı (kullanıcı 2026-11-23): eski kayıtlardaki kapsüller ve seçili alet temizlenir
	if p.has("inventory") and (p["inventory"] as Dictionary).has("bijugan"):
		p["inventory"].erase("bijugan")
	if String(p.get("throw_sel", "")) == "bijugan":
		p["throw_sel"] = "kunai"
	if not p.has("seed"):
		p["seed"] = randi()
	var s = int(p.get("story", 0))
	if s >= FREE and not p.get("flags", {}).get("story_migrated", false):
		p["story"] = FREE
		if not p.has("flags"):
			p["flags"] = {}
		p["flags"]["story_migrated"] = true
		# eski hikâyenin yarım kalmış "Yasak Parşömen" görevi
		if String((p.get("active_mission", {}) as Dictionary).get("title", "")) == "Yasak Parşömen":
			p["active_mission"] = {}
		if not p.get("journal") is Array:
			p["journal"] = []
		(p["journal"] as Array).append({"lv": int(p.get("level", 1)), "rank": Data.RANKS[clampi(int(p.get("rank", 0)), 0, Data.RANKS.size() - 1)],
			"text": "$progress_from_here_its_entirely_story$", "kind": "goal"})
