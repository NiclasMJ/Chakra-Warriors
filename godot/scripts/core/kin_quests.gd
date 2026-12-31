class_name KinQuests
extends RefCounted
## Aileye özel görevler: her kaderin kendi hikâyesi (Kin.LOST sırasıyla), ömürde bir kez. Evi çeviren kişiyle konuşurken çıkar;
## evde kimse yoksa postacı kapına mektup bırakır (tick). Adımlar ve ödül genel görev sistemiyle (Missions), sonuç done().

const W := "$family_there_something_want_tell$"
## kayıp -> kaçıncı yazı -> görev
const TALES := {
	"baba": [
		{"t": "$family_bridge_father_held$", "b": "$family_railings_bridge_where_father_made_his$",
			"w": "plank", "n": 4, "l": "$missions_f_bring_plank_nail$", "x": "$family_repair_broken_bridge_railings_4$",
			"who": ["surucu", "$family_rokuro_driver$", "merchant"], "ask": "$family_talk_rokuro_caravan_driver$",
			"say": "$family_holding_reins_day_father_shouted_without$",
			"end": "$family_sewed_pouch_him_stitches_still_hold$", "g": {"kunai": 6}},
		{"t": "$family_third_child$", "b": "$family_nobody_knew_name_third_child_father$",
			"w": "fish", "n": 3, "l": "$missions_f_cast_line$", "x": "$family_catch_fish_isonas_pier_3$", "water": true,
			"who": ["isona", "$family_isona_fisher$", "civ"], "ask": "$family_talk_isona_fisher$",
			"say": "$family_he_tied_log_tested_knot_twice$",
			"end": "$family_so_child_lived_all_these_years$", "g": {"pill": 2}},
		{"t": "$family_lamp_stays_lit$", "b": "$family_lamps_mine_where_father_worked_have$",
			"w": "lamp", "n": 3, "l": "$missions_f_light_lantern$", "x": "$family_light_lamps_mine_road_3$",
			"who": ["usta", "$family_foreman_gonta$", "elder"], "ask": "$family_talk_foreman_gonta$",
			"say": "$family_father_last_one_out_every_shift$",
			"end": "$family_lamps_lit_saw_them_window_moment$", "g": {"salve": 4}}],
	"anne": [
		{"t": "$family_mothers_herb_book$", "b": "$family_there_unfinished_remedy_notebook_mother_kept$",
			"w": "herb", "n": 6, "l": "$missions_f_cut_medicinal_herb$", "x": "$family_gather_herb_notebook_6$",
			"who": ["sifaci", "$family_ofuku_healer$", "elder"], "ask": "$family_bring_herbs_ofuku_healer$",
			"say": "$family_her_handwriting_she_stopped_last_page$",
			"end": "$family_lets_not_put_notebook_shelf_but$", "g": {"salve": 6}},
		{"t": "$family_last_letter$", "b": "$family_one_letter_missing_bag_saved_avalanche$",
			"w": "clue", "n": 3, "l": "$missions_f_examine_trail$", "x": "$family_examine_traces_mountain_road_3$",
			"who": ["alici", "$family_otsuru_weaver$", "civ"], "ask": "$family_give_letter_otsuru_weaver$",
			"say": "$family_years_thought_sister_angry_here_she$",
			"end": "$family_so_her_bag_empty_last_now$", "g": {}, "ryo": 160},
		{"t": "$family_who_named$", "b": "$family_weeds_have_covered_mothers_grave_midwife$",
			"w": "weed", "n": 6, "l": "$missions_f_pull_weed_out_by$", "x": "$family_pull_weeds_around_grave_6$",
			"who": ["ebe", "$family_tome_midwife$", "elder"], "ask": "$family_talk_tome_midwife$",
			"say": "$family_when_put_her_arms_she_looked$",
			"end": "$family_met_tome_midwife_so_she_told$", "g": {"pill": 1, "salve": 2}}],
	"ikisi": [
		{"t": "$family_two_headbands$", "b": "$family_only_headbands_came_home_parents_last$",
			"kill": 3, "x": "$family_break_up_gang_pass_3$",
			"who": ["izci", "$family_torakichi_old_scout$", "ninja"], "ask": "$family_talk_old_scout$",
			"say": "$family_wounded_day_two_them_hid_drew$",
			"end": "$family_pass_open_whole_village_talking_about$", "g": {"kunai": 5, "shuriken": 5}},
		{"t": "$family_burnt_house$", "b": "$family_lot_left_fire_has_stood_empty$",
			"w": "build", "n": 4, "l": "$missions_f_bring_log$", "x": "$missions_build_granary_posts_beams_walls$",
			"who": ["komsu", "$family_kiku_next_door$", "elder"], "ask": "$family_talk_kiku_next_door$",
			"say": "$family_im_one_who_took_window_mother$",
			"end": "$family_put_roof_over_ashes_there_no$", "g": {}, "ryo": 140},
		{"t": "$family_northern_watch$", "b": "$family_northern_watch_post_where_parents_fell$",
			"w": "lamp", "n": 3, "l": "$missions_f_light_lantern$", "x": "$family_light_lamps_watch_post_3$",
			"who": ["nobetci", "$family_heisuke_watchman$", "ninja"], "ask": "$family_talk_heisuke_watchman$",
			"say": "$family_they_traded_shifts_night_because_daughter$",
			"end": "$family_they_say_lamps_can_seen_all$", "g": {"pill": 3}}],
	"tam": [
		{"t": "$family_dads_forgotten_bag$", "b": "$family_someone_home_dropped_their_work_bag$",
			"w": "clue", "n": 3, "l": "$missions_f_examine_trail$", "x": "$family_find_what_scattered_along_road_3$",
			"who": ["bekci", "$family_heita_road_keeper$", "civ"], "ask": "$family_talk_heita_road_keeper$",
			"say": "$family_bag_goat_dragging_off_barely_got$",
			"end": "$family_goat_ate_youre_telling_dinner_tonight$", "g": {"salve": 1}, "ryo": 60},
		{"t": "$family_one_plate_too_many$", "b": "$family_there_will_big_dinner_home_basket$",
			"w": "fish", "n": 3, "l": "$missions_f_cast_line$", "x": "$family_catch_fish_evening_3$", "water": true,
			"who": ["ihtiyar", "$family_mosuke_lonely_fisherman$", "elder"], "ask": "$family_talk_old_man_pier$",
			"say": "$family_big_dinner_place_nice_mine_always$",
			"end": "$family_brought_guest_good_thing_set_one$", "g": {"pill": 1}}],
}


static func L(): return LazyFx.g("Lang")


## Bu kaderin görevi: [anahtar, görev]; bitmişse / verilmişse []
static func tale() -> Array:
	var fa: Dictionary = Game.profile.get("kin_fate", {})
	if fa.is_empty() or fa.get("tale_done", false):
		return []
	var k: String = {"babasız": "baba", "annesiz": "anne", "yetim": "ikisi"}.get(String(fa.get("ev", "")), "tam")
	var i := 0
	if k == "tam":
		if not fa.has("tale_i"):
			fa["tale_i"] = randi() % (TALES["tam"] as Array).size()
		i = int(fa["tale_i"])
	else:
		i = maxi(0, (Kin.LOST[k] as Array).find(String(fa.get("lost", ""))))
	return [k, TALES[k][i]]


static func ready() -> bool:
	return int(Game.profile.get("rank", 0)) >= 1 and not Orgs.is_rogue() and Missions.active().is_empty() and not tale().is_empty()


static func opts(id: String) -> Array:
	if id != Kin.head() or not ready():
		return []
	return [{"label": W, "cb": func(): offer(id)}]


static func offer(id: String) -> void:
	var q: Array = tale()
	if q.is_empty():
		return
	var who: String = String(Friends.all()[id]["name"]) if id != "" and Friends.all().has(id) else L().t("$family_neighbors_letter$")
	Hud.dialog(who, L().t(String(q[1]["b"])), [
		{"label": "$clans_ill_take_care$", "cb": func(): start(id)},
		{"label": "$akatsuki_not_now$", "cb": func(): pass}])


static func start(id: String) -> void:
	var q: Array = tale()
	if q.is_empty() or not Missions.active().is_empty():
		return
	var t: Dictionary = q[1]
	var home := Progress.home()
	var at = Missions._place("water", home) if t.get("water", false) else null
	if at == null:
		at = Missions._spot(home, 120, 420)
	var w: Array = t["who"]
	var npc: Dictionary = Missions._npc(String(w[0]), String(w[1]), String(w[2]), home)
	var is1 := {"kind": "kill", "at": at, "enemy": "bandit", "n": int(t.get("kill", 3)), "camp": true, "text": t["x"]}
	if t.has("w"):
		is1 = {"kind": "collect" if String(t["w"]) in ["herb", "weed", "clue"] else "points", "at": at, "n": int(t["n"]), "spread": 12, "work": t["w"], "label": t["l"], "text": t["x"]}
		match String(t["w"]):
			"herb": is1["item"] = "herb"
			"weed": is1.merge({"item": "yabani ot", "pile": "weeds"})
			"clue": is1["item"] = "ipucu"
	Missions.accept({"title": t["t"], "rank": "D", "village": home, "giver": String(Friends.all()[id]["name"]) if id != "" and Friends.all().has(id) else "$family_neighbors_letter$",
		"brief": t["b"], "hook": "KinQuests.done", "fid": id, "steps": [is1, {"kind": "talk", "at": Missions._near_spot(at, 14, 24), "npc": npc, "text": t["ask"], "say": t["say"]}]})


## Missions._call_hook: hikâye bitti; hatıra eşyası, para, evdekinin sözü. Yarım kalırsa yeniden istenebilir.
static func done(m: Dictionary, ok: bool) -> void:
	var q: Array = tale()
	if not ok or q.is_empty():
		return
	var t: Dictionary = q[1]
	Game.profile["kin_fate"]["tale_done"] = true
	var inv: Dictionary = Game.profile["inventory"]
	for k in t["g"]:
		inv[k] = int(inv.get(k, 0)) + int(t["g"][k])
	if int(t.get("ryo", 0)) > 0:
		Progress.add_ryo(int(t["ryo"]))
	LazyFx.g("Journal").add(L().t(String(t["t"])) + ": " + L().t(String(t["b"])), "milestone")
	var id := String(m.get("fid", ""))
	if id != "" and Friends.all().has(id) and String(Friends.all()[id].get("status", "")) == "":
		Friends.add_bond(id, 12)
		Friends.log_event(Friends.all()[id], String(t["t"]))
		Hud.dialog(String(Friends.all()[id]["name"]), L().t(String(t["end"])), [])


## Evde kimsesi olmayan: mektup, köydeyken bir kez kapıya bırakılır (Kin.tick)
static var _t := 0.0
static func tick(dt: float) -> void:
	_t -= dt
	if _t > 0.0:
		return
	_t = 20.0
	if Kin.head() != "" or not ready() or Hud.dialog_open() or Game.ui_open or Game.player == null or Game.now() < float(Game.player.fight_until):
		return
	var v: Dictionary = Game.village(Progress.home())
	var pm: Vector2 = Game.to_map(Game.player.global_position)
	if v.is_empty() or pm.distance_to(Vector2(v["x"], v["y"])) > float(v.get("r", 200)) or String(Interiors.inst.inside if Interiors.inst else "") != "":
		return
	_t = 900.0   # reddedersen mektup bir süre sonra yeniden gelir
	offer("")
