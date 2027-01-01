class_name WorldNews
extends RefCounted
## Dinamik görev panosu: görevler dünyada GERÇEKTEN olanlardan doğar (WorldPeople / WorldKin yaşantısı).
## · Görevden dönmeyen ninja  -> "Kayıp Ninja" (kurtarılırsa yaşar, yakınıyla kavuşur; kimse gitmezse başka takım gider, o da başaramazsa ölür)
## · Kaçağın soyduğu kervan   -> "Soyulan Kervan" (kamp reisi o kaçağın kendisi)
## · Köyden kaçan ninja       -> "Firari" (sınırı geçmeden iz sür; süre dolarsa Bingo Kitabı'nda kalır)
## · Ölen ninjanın ailesi     -> "Son Yadigâr" (alın bandını bul, yas tutan yakınına elden ver)
## · Kaçağın kundakladığı ev  -> "Yangın" (kuyudan su taşı, içeride kalanı çıkar)
## Her olayın süresi var: sen almazsan köyün başka bir takımı (gerçek insanlar) gider; sonucu haber olur, hayatlarına yazılır.
## Kayıt: Game.profile["world_news"] = {"seq", "list": [olay], "news": [son haberler]}

const LIFE := {"missing": 1500.0, "robbed": 1800.0, "deserter": 900.0, "band": 2400.0, "fire": 480.0,
	"border": 900.0, "kidnap": 720.0, "envoy": 1200.0, "front": 1200.0, "ally": 1200.0, "spy": 1500.0}   # köyler arası (WorldRelations)
const MAX_OPEN := 3      # köy başına açık olay
const RANK_OF_PERSON := ["C", "B", "A", "A"]


static func D() -> Dictionary:
	var pr: Dictionary = Game.profile
	if not pr.has("world_news") or not pr["world_news"] is Dictionary:
		pr["world_news"] = {"seq": 0, "list": [], "news": []}
	return pr["world_news"]


static func open_for(vid: String) -> Array:
	return (D()["list"] as Array).filter(func(x): return String(x["vid"]) == vid and String(x["state"]) == "open")


static func find(id: String) -> Dictionary:
	for x in D()["list"]:
		if String(x["id"]) == id:
			return x
	return {}


## Pano önbelleği: köyün açık olayları değişince pano yenilenir
static func stamp(vid: String) -> int:
	return hash(open_for(vid).map(func(x): return x["id"]))


static func left_min(id: String) -> int:
	var x = find(id)
	return int(ceil(float(x.get("left", 0.0)) / 60.0)) if not x.is_empty() else 0


static func recent() -> Array:
	return D()["news"]


static func headline(text: String, col := Color(1, 0.85, 0.6)) -> void:
	if LazyFx.g("HaberAgi").beklet("baslik", text, col):
		return   # uzaktaki olay: haberi yoldan gelir
	var nw: Array = D()["news"]
	nw.append(text)
	while nw.size() > 6:
		nw.pop_front()
	Hud.msg(Lang.t("$misc_news$") + Lang.t(text), col, 6.0)   # önek ayrı çevrilir: birleşik yazı kalıba uymuyordu


static func add(kind: String, vid: String, who := "", extra := {}) -> Dictionary:
	if Game.village(vid).is_empty() or open_for(vid).size() >= MAX_OPEN:
		return {}
	if (D()["list"] as Array).any(func(x): return String(x["kind"]) == kind and String(x["who"]) == who and String(x["state"]) != "closed"):
		return {}
	var d = D()
	d["seq"] = int(d["seq"]) + 1
	var inc = {"id": "n%d" % int(d["seq"]), "kind": kind, "vid": vid, "who": who, "left": float(LIFE.get(kind, 1200.0)), "state": "open"}
	inc.merge(extra)
	(d["list"] as Array).append(inc)
	if vid == Progress.home():
		var t = _title(inc)
		if t != "":
			Hud.msg(Lang.f("world_new_posting_went_up_mission", {"text": t}), Color(1, 0.9, 0.55), 6.0)
	return inc


# ====================================================================== dünyadan gelen olaylar (WorldPeople çağırır)
## Görevden dönmedi: hemen ölmez; bir süre kayıptır, kurtarılabilir. true: kayıp olarak işlendi
static func went_missing(p: Dictionary) -> bool:
	if int(p["rank"]) > 2 or randf() > 0.6:
		return false
	var inc = add("missing", String(p["village"]), String(p["id"]))
	if inc.is_empty():
		return false
	p["missing"] = true
	WorldPeople.log_event(p, "$world_didnt_come_back_from_mission_3$")
	return true


static func on_crime(p: Dictionary, idx: int, near: String, crime: String) -> void:
	if idx == 0:
		add("robbed", near, String(p["id"]), {"crime": crime})
	elif idx == 4:
		add("fire", near, String(p["id"]), {"crime": crime})


static func on_defect(p: Dictionary) -> void:
	add("deserter", String(p["village"]), String(p["id"]))


static func on_death(p: Dictionary, why: String) -> void:
	if not Lang.src(why).begins_with("Bir görevden dönmedi") or randf() > 0.6:
		return
	var rel = _kin(p)
	if rel.is_empty():
		return
	add("band", String(p["village"]), String(p["id"]), {"kin": String(rel[0]["id"]), "rel": String(rel[1])})


## Köyde yaşayan (ölmemiş, kaçmamış, kayıp olmayan) ilk yakını: [kişi, "eşi"/"oğlu"/...]
static func _kin(p: Dictionary) -> Array:
	for r in WorldKin.relatives(p):
		var q: Dictionary = r[0]
		if WorldPeople.alive(q) and not WorldPeople.is_rogue(q) and not q.get("missing", false):
			return r
	return []


# ====================================================================== süre + başka takım
static func tick(dt: float) -> void:
	LazyFx.g("HaberAgi").tick(dt)
	LazyFx.g("Tarih").tick(dt)
	var mine = String(Missions.active().get("news", ""))
	var lst: Array = D()["list"]
	for inc in lst:
		if String(inc["state"]) == "closed":
			continue
		if String(inc["id"]) == mine:
			inc["state"] = "mine"
			continue
		if String(inc["state"]) == "mine":
			inc["state"] = "open"   # görev bırakıldı: ilan panoya döner
		inc["left"] = float(inc["left"]) - dt
		if float(inc["left"]) <= 0.0:
			_resolve(inc)
	D()["list"] = lst.filter(func(x): return String(x["state"]) != "closed")


static func _team_text(team: Array) -> String:
	return "$world_some_team$" if team.is_empty() else Lang.f("world_team_led_by", {"who": Lang.who(team[0])})


static func _close(inc: Dictionary) -> void:
	inc["state"] = "closed"


## Süresi doldu: köyün başka bir takımı gider (gerçek insanlar); sonuç hayatlarına yazılır
static func _resolve(inc: Dictionary) -> void:
	_close(inc)
	var vid = String(inc["vid"])
	var p = WorldPeople.get_p(String(inc["who"]))
	var team = WorldPeople.team_people(vid, true, {})
	var vn = WorldPeople.vname(vid)
	match String(inc["kind"]):
		"missing":
			if p.is_empty() or not WorldPeople.alive(p):
				return
			p["missing"] = false
			var avg = 60.0
			if not team.is_empty():
				avg = 0.0
				for t in team:
					avg += float(t["level"]) / team.size()
			if randf() < clampf(0.35 + avg / 300.0, 0.35, 0.8):
				WorldPeople.log_event(p, Lang.f("world_rescued_by_while_missing", {"team": _team_text(team)}))
				for t in team:
					WorldPeople.log_event(t, Lang.f("world_rescued_missing", {"who": Lang.who(p)}))
				headline(Lang.f("world_missing_was_brought_back_alive", {"village": vn, "who": Lang.who(p), "team": _team_text(team)}), Color(0.7, 1.0, 0.7))
			else:
				WorldPeople._die(p, "$world_didnt_come_back_from_mission_4$")
				headline(Lang.f("world_team_sent_for_returned_empty", {"village": vn, "who": Lang.who(p)}), Color(1, 0.6, 0.55))
		"robbed", "fire":
			if p.is_empty() or not WorldPeople.alive(p):
				return
			# olay cümlenin içinde sabit: "%s %s" yan yana iki yer tutucu olunca çeviride ad ile olay ayrılamıyordu
			var what = "world_recovered_caravan_shook_off" if String(inc["kind"]) == "robbed" else "world_put_out_fire_shook_off"
			if team.is_empty() or randf() < 0.7:
				for t in team:
					WorldPeople.log_event(t, Lang.f("world_went_after_rogue_called_near", {"village": vn, "who": String(p.get("alias", p["name"]))}))
				headline(Lang.f(what, {"village": vn, "team": _team_text(team), "who": String(p.get("alias", p["name"]))}))
			else:
				var lost: Dictionary = team[team.size() - 1]
				WorldPeople._die(lost, Lang.f("world_died_ambush_by_rogue_called", {"who": String(p.get("alias", p["name"]))}))
				WorldPeople.log_event(p, Lang.f("world_killed_ninja_who_was_pursuing", {"village": vn, "who": Lang.who(lost)}))
				headline(Lang.f("world_team_pursuing_was_ambushed_didnt", {"village": vn, "who": String(p.get("alias", p["name"])), "who2": Lang.who(lost)}), Color(1, 0.6, 0.55))
		"deserter":
			if p.is_empty() or not WorldPeople.alive(p):
				return
			headline(Lang.f("world_deserter_crossed_border_now_bingo", {"village": vn, "who": Lang.who(p), "alias": String(p.get("alias", "?"))}), Color(1, 0.7, 0.55))
		"band":
			var q = WorldPeople.get_p(String(inc.get("kin", "")))
			if not q.is_empty() and WorldPeople.alive(q):
				WorldPeople.log_event(q, Lang.f("world_headband_was_never_found", {"who": String(p.get("name", "$world_their_relative$"))}))
		"border", "kidnap", "envoy", "front", "ally", "spy":
			_resolve_rel(inc, p, team)


## Köyler arası ilan (WorldRelations) sen almadan / başaramadan kapandı: köyün takımı gider, sonuç dünyaya yazılır
static func _resolve_rel(inc: Dictionary, p: Dictionary, team: Array) -> void:
	var vid = String(inc["vid"])
	var foe = String(inc.get("foe", ""))
	var W = WorldRelations
	match String(inc["kind"]):
		"border":
			W._border_clash(vid, foe, false)
		"kidnap":
			var kp = WorldPeople.get_p(String(inc.get("kidnapper", "")))
			if p.is_empty() or not WorldPeople.alive(p) or String(p["village"]) != vid:
				return
			if not kp.is_empty() and WorldPeople.alive(kp) and randf() < 0.45:
				WorldPeople._die(kp, Lang.f("world_caught_killed_by_while_abducting", {"who": Lang.who(p), "team": _team_text(team)}))
				WorldPeople.log_event(p, Lang.f("world_was_abducted_rescued_them_at", {"team": _team_text(team)}))
				W.change(vid, foe, -10)
				W._news(Lang.f("world_abducted_was_rescued_at_border", {"village": WorldPeople.vname(vid), "who": Lang.who(p), "team": _team_text(team), "village2": WorldPeople.vname(foe)}), Color(0.8, 1.0, 0.75))
			else:
				W.taken(p, foe, String(kp.get("name", Lang.f("world_ninja", {"village": WorldPeople.vname(foe)}))))
				W.change(vid, foe, -25)
		"envoy":
			if p.is_empty() or not WorldPeople.alive(p):
				return
			if randf() < 0.55:
				W.change(vid, foe, 12)
				WorldPeople.log_event(p, Lang.f("world_went_peace_talks_with_talks", {"village": WorldPeople.vname(foe)}))
				W._news(Lang.f("world_envoy_returned_from_talks_with", {"village": WorldPeople.vname(vid), "who": Lang.who(p), "village2": WorldPeople.vname(foe)}), Color(0.75, 0.95, 1.0))
			else:
				WorldPeople._die(p, Lang.f("world_ambushed_way_peace_talks_with", {"village": WorldPeople.vname(foe)}))
				W.change(vid, foe, -12)
				W._news(Lang.f("world_envoy_was_ambushed_killed_road", {"village": WorldPeople.vname(vid), "who": Lang.who(p), "village2": WorldPeople.vname(foe)}), Color(1, 0.6, 0.5))
		"front":
			W.battle(vid, foe)
		"ally":
			W.battle(String(inc.get("ally", "")), foe)
		"spy":
			var spies = W._people(vid, 1)
			if spies.is_empty():
				return
			var sp: Dictionary = spies.pick_random()
			if randf() < 0.5:
				WorldPeople._die(sp, Lang.f("world_infiltrated_territory_as_spy_was", {"village": WorldPeople.vname(foe)}))
				W.change(vid, foe, -8)
				W._news(Lang.f("world_executed_spy_caught_its_soil", {"village": WorldPeople.vname(foe), "village2": WorldPeople.vname(vid), "who": Lang.who(sp)}), Color(1, 0.6, 0.5))
			else:
				WorldPeople.log_event(sp, Lang.f("world_infiltrated_territory_brought_back_secret", {"village": WorldPeople.vname(foe)}))
				if W.at_war(vid, foe):
					W.D()["war"][W.key(vid, foe)]["intel"] = vid


## Görev bitti (Missions kancası "WorldNews.mission_done")
func mission_done(m: Dictionary, ok: bool) -> void:
	var inc = find(String(m.get("news", "")))
	if inc.is_empty():
		return
	if not ok:
		inc["left"] = 0.0
		inc["state"] = "open"
		_resolve(inc)
		return
	_close(inc)
	var me = String(Game.profile.get("name", "$world_ninja_2$"))
	var vn = WorldPeople.vname(String(inc["vid"]))
	var p = WorldPeople.get_p(String(inc["who"]))
	match String(inc["kind"]):
		"missing":
			if not p.is_empty() and WorldPeople.alive(p):
				p["missing"] = false
				p["saved_by_player"] = true
				WorldPeople.log_event(p, Lang.f("world_rescued_by_while_missing", {"team": me}))
				headline(Lang.f("world_missing_was_brought_back_alive", {"village": vn, "who": Lang.who(p), "team": me}), Color(0.7, 1.0, 0.7))
		"robbed":
			headline(Lang.f("world_thanks_robbed_caravans_goods_were", {"village": vn, "you": me}), Color(0.7, 1.0, 0.7))
		"deserter":
			headline(Lang.f("world_deserter_was_stopped_before_crossing", {"village": vn, "who": String(p.get("name", "ninja"))}), Color(0.7, 1.0, 0.7))
		"band":
			var q = WorldPeople.get_p(String(inc.get("kin", "")))
			if not q.is_empty() and WorldPeople.alive(q):
				q["grief"] = false   # yasını tutabildi: acısı köyüne öfkeye dönmez
				q["band_by_player"] = true
				WorldPeople.log_event(q, Lang.f("world_headband_was_brought_back_by", {"who": String(p.get("name", "$world_their_relative$")), "you": me}))
		"fire":
			headline(Lang.f("world_thanks_fire_was_put_out", {"village": vn, "you": me}), Color(0.7, 1.0, 0.7))
		"border", "kidnap", "envoy", "front", "ally", "spy":
			_done_rel(inc, p, me)


## Köyler arası görev başarıldı
static func _done_rel(inc: Dictionary, p: Dictionary, me: String) -> void:
	var vid = String(inc["vid"])
	var foe = String(inc.get("foe", ""))
	var W = WorldRelations
	var vn = WorldPeople.vname(vid)
	match String(inc["kind"]):
		"border":
			W.change(vid, foe, -4)   # kan döküldü; ama karakol tutuldu
			if W.at_war(vid, foe):
				W.player_battle(foe, true)
			W._news(Lang.f("world_ninja_who_attacked_border_outpost", {"village": vn, "village2": WorldPeople.vname(foe), "you": me}), Color(0.75, 1.0, 0.7))
		"kidnap":
			W.change(vid, foe, -10)
			if not p.is_empty() and WorldPeople.alive(p):
				WorldPeople.log_event(p, Lang.f("world_was_abducted_rescued_them_at", {"team": me}))
			W._news(Lang.f("world_abducted_was_rescued_at_border_2", {"village": vn, "who": String(p.get("name", "?")), "you": me, "village2": WorldPeople.vname(foe)}), Color(0.75, 1.0, 0.7))
		"envoy":
			W.change(vid, foe, 18)
			if not p.is_empty() and WorldPeople.alive(p):
				WorldPeople.log_event(p, Lang.f("world_went_peace_talks_with_protected", {"village": WorldPeople.vname(foe), "you": me}))
			W._news(Lang.f("world_envoy_met_with_relations_between", {"village": vn, "who": String(p.get("name", "?")), "village2": WorldPeople.vname(foe)}), Color(0.75, 0.95, 1.0))
		"front":
			W.player_battle(foe, true)
			W._news(Lang.f("world_front_ninja_fell_back_before", {"village": WorldPeople.vname(String(inc.get("front", ""))), "village2": WorldPeople.vname(foe), "you": me}), Color(0.75, 1.0, 0.7))
		"ally":
			W.player_battle(foe, true, String(inc.get("ally", "")))
			W._news(Lang.f("world_fought_alongside_their_ally_front", {"you": me, "village": WorldPeople.vname(String(inc.get("ally", ""))), "village2": WorldPeople.vname(foe), "village3": WorldPeople.vname(String(inc.get("front", "")))}), Color(0.75, 1.0, 0.7))
		"spy":
			if W.at_war(vid, foe):
				W.D()["war"][W.key(vid, foe)]["intel"] = vid
				Hud.msg("$world_stolen_war_plans_village_will$", Color(0.8, 1.0, 0.8), 6.0)
			else:
				Kage._raid_t += 1200.0   # baskın hazırlığı önceden öğrenildi
				Hud.msg(Lang.f("world_stolen_documents_raid_plans_now", {"village": WorldPeople.vname(foe)}), Color(0.8, 1.0, 0.8), 6.0)


# ====================================================================== olaydan görev
static func rank_of(inc: Dictionary) -> String:
	var p = WorldPeople.get_p(String(inc["who"]))
	match String(inc["kind"]):
		"missing":
			return RANK_OF_PERSON[clampi(int(p.get("rank", 0)), 0, 3)] if not p.is_empty() else "C"
		"robbed", "deserter":
			return WorldPeople.rank_letter(int(p.get("level", 40))) if not p.is_empty() else "B"
		"band":
			return "C"
		"border", "envoy":
			return "B"
		"kidnap":
			return WorldPeople.rank_letter(int(WorldPeople.get_p(String(inc.get("kidnapper", ""))).get("level", 90)))
		"front", "ally", "spy":
			return "A"
	return "D"


static func _title(inc: Dictionary) -> String:
	var p = WorldPeople.get_p(String(inc["who"]))
	var foe = String(inc.get("foe", ""))
	match String(inc["kind"]):
		"border":
			return Lang.f("world_border_outpost_attack", {"village": WorldPeople.vname(foe)})
		"envoy":
			return Lang.f("world_peace_envoy", {"village": WorldPeople.vname(foe)})
		"front":
			return Lang.f("world_front", {"village": WorldPeople.vname(String(inc.get("front", "")))})
		"ally":
			return Lang.f("world_allys_call", {"village": WorldPeople.vname(String(inc.get("ally", "")))})
		"spy":
			return Lang.f("world_espionage", {"village": WorldPeople.vname(foe)})
	if p.is_empty():
		return ""
	match String(inc["kind"]):
		"missing":
			return Lang.f("world_missing_ninja", {"who": Lang.who(p)})
		"robbed":
			return Lang.f("world_robbed_caravan", {"who": String(p.get("alias", p["name"]))})
		"deserter":
			return Lang.f("world_deserter", {"who": Lang.who(p)})
		"band":
			return Lang.f("world_last_keepsake", {"who": Lang.who(p)})
		"fire":
			return "$world_fire$"
		"kidnap":
			return Lang.f("world_abducted_heir", {"who": Lang.who(p)})
	return ""


## Türkçe ek (ünlü uyumu): sfx(ad, "i") -> Riku'yu, sfx(ad, "e") -> Gaku'ya, sfx(ad, "in") -> Fuyuko'nun
static func sfx(name: String, kind: String) -> String:
	var low = name.to_lower()
	var last = ""
	for i in range(low.length() - 1, -1, -1):
		var ch = low[i]
		if ch in "aıoueiöüāīūēō":
			last = ch
			break
	var back = last in "aıouāūō"
	var rounded = last in "ouöüūō"
	var v = ("u" if rounded else "ı") if back else ("ü" if rounded else "i")
	var ends_v = low != "" and low[low.length() - 1] in "aıoueiöüāīūēō"
	match kind:
		"i":
			return "%s'%s%s" % [name, "y" if ends_v else "", v]
		"e":
			return "%s'%s%s" % [name, "y" if ends_v else "", "a" if back else "e"]
		"in":
			return "%s'%s%sn" % [name, "n" if ends_v else "", v]
	return name


static func _first(name: String) -> String:
	var parts = name.split(" ")
	return parts[parts.size() - 1]


static func _person_npc(id: String, p: Dictionary, title := "") -> Dictionary:
	return {"id": id, "name": ("%s %s" % [title, String(p["name"])]).strip_edges(), "look": (p.get("look", {}) as Dictionary).duplicate(true)}


## Olayın görevi (panoya asılır). Boş: olay artık geçersiz (kişi öldü vb.) -> kapanır
static func mission_for(inc: Dictionary) -> Dictionary:
	var vid = String(inc["vid"])
	var p = WorldPeople.get_p(String(inc["who"]))
	var M = Missions
	var q = {}
	var vn = WorldPeople.vname(vid)
	match String(inc["kind"]):
		"missing":
			if p.is_empty() or not WorldPeople.alive(p) or not p.get("missing", false):
				return {}
			var rank = rank_of(inc)
			var camp = M._spot(vid, 300, 800)
			var h = _person_npc("rehine", p)
			var rel = _kin(p)
			var kin: Dictionary
			var k1 = "$world_captain$"
			var k2 = Lang.f("world_ill_strike_name_from_missing", {"who": _first(String(p["name"]))})
			var who_txt = "$world_team_leader$"
			if rel.is_empty():
				var lead = WorldPeople.all().values().filter(func(x): return String(x["village"]) == vid and WorldPeople.alive(x) and not WorldPeople.is_rogue(x) and not x.get("missing", false) and int(x["rank"]) >= 2 and String(x["id"]) != String(p["id"]))
				if lead.is_empty():
					kin = M._npc("yakin", Lang.f("world_sentry", {"village": vn}), "ninja")
					k1 = "$missions_im_back$"
				else:
					kin = _person_npc("yakin", lead.pick_random(), "$world_team_leader_2$")
			else:
				var rq: Dictionary = rel[0]
				kin = _person_npc("yakin", rq)
				who_txt = String(rel[1])
				k1 = String({"oğlu": "$world_my_son_2$", "kızı": "$world_my_daughter_2$", "babası": "$missions_dad$", "annesi": "$missions_mom$", "kardeşi": "$missions_my_sibling$"}.get(String(rel[1]), "%s!" % _first(String(rq["name"]))))
				k2 = Lang.f("world_youre_back_i_watched_door", {"who": _first(String(p["name"]))})
			var foe = "bandit" if rank == "C" else "rogue"
			q = {"title": _title(inc), "rank": rank,
				"brief": Lang.f("world_ninja_didnt_come_back_from", {"village": vn, "who": Lang.who(p), "who_txt": who_txt}),
				"steps": [
					{"kind": "collect", "at": M._near_spot(camp, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["prints", "bandana", "ash"],
						"finds": ["$world_footprints_several_people_one_was$", Lang.f("world_bloody_cloth_caught_branch_wounded", {"who": _first(String(p["name"]))}), "$missions_dead_fire_ash_still_warm$"],
						"text": Lang.f("world_follow_trail_3", {"who": _first(String(p["name"]))})},
					{"kind": "kill", "at": camp, "enemy": foe, "n": {"C": 3, "B": 4, "A": 5}.get(rank, 4), "camp": true, "hostage": h, "text": Lang.f("world_defeat_those_holding", {"who": _first(String(p["name"]))})},
					{"kind": "talk", "npc_id": "rehine", "text": Lang.f("world_untie", {"who": _first(String(p["name"]))}), "say": Lang.f("world_headband_did_come_looking_for", {"village": vn}), "then": "follow"},
					{"kind": "talk", "at": M._inside(vid, 0.0, 0.3), "npc": kin, "followers": true, "reunion": "rehine", "reunion_say": [k1, k2], "pay": "pouch",
						"text": Lang.f("world_reunite_with_waiting_village_theyre", {"who": _first(String(p["name"])), "who2": Lang.who(kin)}),
						"say": "$world_brought_them_back_us_this$"}]}
		"robbed":
			if p.is_empty() or not WorldPeople.alive(p) or not WorldPeople.is_rogue(p):
				return {}
			var rng = RandomNumberGenerator.new()
			rng.seed = hash(String(inc["id"]))
			var mer = M._npc("tuccar", Lang.f("world_merchant", {"rng": MissionGen._name(rng)}), "merchant")
			var road = M._spot(vid, 30, 110)
			var camp2 = M._near_spot(road, 350, 650)
			var alias = String(p.get("alias", p["name"]))
			q = {"title": _title(inc), "rank": rank_of(inc),
				"brief": Lang.f("world_from_bingo_book_robbed_caravan", {"alias": alias, "who": Lang.who(p), "village": vn}),
				"steps": [
					{"kind": "talk", "at": road, "npc": mer, "cart": true, "text": "$world_talk_robbed_merchant$", "say": "$world_was_just_one_person_headband$"},
					{"kind": "collect", "at": M._near_spot(camp2, 60, 90), "item": "ipucu", "n": 3, "spread": 16, "work": "clue", "label": "$missions_f_examine_trail$", "clues": ["prints", "bag", "ash"],
						"finds": ["$world_one_persons_tracks_heavy_load$", "$world_torn_bag_that_fell_from$", Lang.f("world_dead_fire_stopped_here_their", {"alias": alias})], "text": "$world_follow_rogues_trail_3$"},
					{"kind": "kill", "at": camp2, "enemy": "rogue", "n": 1, "camp": true, "boss": {"name": "%s «%s»" % [String(p["name"]), alias], "person": String(p["id"])}, "text": Lang.f("world_stop_rogue_known_as", {"alias": alias})},
					{"kind": "collect", "at": camp2, "item": "ganimet", "n": 1, "spread": 4, "work": "sack", "label": "$missions_f_shoulder_stolen_goods$", "text": "$world_take_stolen_goods_1$"},
					{"kind": "talk", "npc_id": "tuccar", "give": "sack", "pay": "pouch", "text": "$world_take_goods_back_merchant$", "say": "$world_my_goods_its_all_here$"}]}
		"deserter":
			if p.is_empty() or not WorldPeople.alive(p) or not WorldPeople.is_rogue(p):
				return {}
			var start = M._spot(vid, 20, 80)
			var hide = M._near_spot(start, 450, 800)
			var scout = M._npc("izci", "$world_tracker_ninja$", "ninja")
			var why = String((p.get("crimes", ["$world_fled_their_village$"]) as Array)[0])
			q = {"title": _title(inc), "rank": rank_of(inc),
				"brief": Lang.f("world_fled_last_night_reason_if", {"who": Lang.who(p), "village": vn, "why": Lang.low(why)}),
				"steps": [
					{"kind": "talk", "at": start, "npc": scout, "text": "$world_meet_tracker_outside_gate$", "say": Lang.f("world_i_knew_we_ate_at", {"who": _first(String(p["name"]))})},
					{"kind": "track", "from": start, "to": hide, "text": "$world_follow_deserters_trail$"},
					{"kind": "kill", "at": hide, "enemy": "rogue", "n": 1, "boss": {"name": String(p["name"]), "person": String(p["id"])}, "text": Lang.f("world_stop", {"who": Lang.who(p)})},
					{"kind": "goto", "at": M._inside(vid, 0.0, 0.2), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_report$"}]}
		"band":
			var kq = WorldPeople.get_p(String(inc.get("kin", "")))
			if p.is_empty() or kq.is_empty() or not WorldPeople.alive(kq) or WorldPeople.is_rogue(kq):
				return {}
			var site = M._spot(vid, 400, 900)
			var rel2 = String(inc.get("rel", "$missions_relative$"))
			var kin2 = _person_npc("yakin", kq)
			q = {"title": _title(inc), "rank": "C",
				"brief": Lang.f("world_didnt_come_back_from_mission_2", {"who": Lang.who(p), "rel2": Lang.cap(rel2), "who2": Lang.who(kq)}),
				"steps": [
					{"kind": "collect", "at": site, "item": "$world_headband$", "n": 1, "spread": 5, "guard": {"enemy": "bandit", "n": 2, "ename": "$world_scavenger$"}, "text": Lang.f("world_find_headband_where_they_fell", {"who": _first(String(p["name"]))})},
					{"kind": "talk", "at": M._inside(vid, 0.1, 0.45), "npc": kin2, "busy": "fret", "give": "band", "text": Lang.f("world_hand_headband_person", {"who": Lang.who(kq)}),
						"say": "$world_this_their_headband_not_even$"}]}
		"fire":
			var house = M._inside(vid, 0.2, 0.6)
			var owner = M._npc("evsahibi", "$world_homeowner$", "civ")
			owner["look"]["gender"] = "f"
			var kid = M._npc("icerdeki", "$world_child_trapped_inside$", "kid")
			q = {"title": "$world_fire$", "rank": "D",
				"brief": Lang.f("world_house_has_caught_fire_arsonist", {"village": vn}),
				"steps": [
					{"kind": "points", "at": house, "n": 4, "spread": 3, "label": "$world_f_carry_water_douse_flames$", "work": "douse", "text": "$world_carry_water_from_well_put$"},
					{"kind": "talk", "at": house, "npc": kid, "text": "$world_get_trapped_child_out$", "say": "$world_cough_cough_door_wouldnt_open$", "then": "follow"},
					{"kind": "talk", "at": house, "npc": owner, "followers": true, "reunion": "icerdeki", "reunion_say": ["$missions_mom$", "$world_my_baby_youre_alive_youre$"], "pay": "pouch", "text": "$world_take_child_their_mother$", "say": "$world_my_house_burned_but_my$"}]}
	if q.is_empty():
		q = _rel_mission(inc, p, vid, vn)
	if q.is_empty():
		return {}
	q["village"] = vid
	q["type"] = "quest"
	q["giver"] = Lang.f("missions_mission_desk", {"village": vn})
	q["news"] = String(inc["id"])
	q["dyn"] = true
	q["hook"] = "WorldNews.mission_done"
	return q


## Köyler arası ilan görevleri (WorldRelations): karşındakiler o köyün gerçek ninjalarıdır (düşerlerse dünyada da ölürler)
static func _rel_mission(inc: Dictionary, p: Dictionary, vid: String, vn: String) -> Dictionary:
	var M = Missions
	var W = WorldRelations
	var foe = String(inc.get("foe", ""))
	if not foe in W.GREAT:
		return {}
	var fn = WorldPeople.vname(foe)
	match String(inc["kind"]):
		"border":
			var post = M._spot(vid, 250, 600)
			var gl = W._people(vid, 1)
			var guard = _person_npc("nobetci", gl.pick_random(), "$combat_sentry$") if not gl.is_empty() else M._npc("nobetci", "$missions_checkpoint_guard$", "ninja")
			return {"title": _title(inc), "rank": "B",
				"brief": Lang.f("world_ninja_attacked_villages_border_outpost", {"who": fn, "who2": fn}),
				"steps": [
					{"kind": "talk", "at": M._near_spot(post, 25, 40), "npc": guard, "text": "$world_talk_wounded_guard_at_outpost$",
						"say": Lang.f("world_they_wear_headbands_they_came", {"who": fn})},
					{"kind": "defend", "at": post, "enemy": foe, "waves": [3, 3, 4], "barricade": true, "text": Lang.f("world_hold_outpost_against_ninja", {"who": fn})},
					{"kind": "goto", "at": M._inside(vid, 0.0, 0.2), "r": 18.0, "name": "$misc_village$", "text": "$missions_return_village_report$"}]}
		"kidnap":
			var kp = WorldPeople.get_p(String(inc.get("kidnapper", "")))
			if p.is_empty() or kp.is_empty() or not WorldPeople.alive(p) or not WorldPeople.alive(kp) or String(p["village"]) != vid:
				return {}
			var start = M._spot(vid, 20, 80)
			var hide = M._spot(vid, 500, 900)   # köyün dışında, sınıra giden yolda
			var rel = _kin(p)
			var kin = _person_npc("yakin", rel[0]) if not rel.is_empty() else M._npc("yakin", Lang.f("world_clan_elder", {"clan": ClanWorld.clan_name(String(p["clan"]))}), "elder")
			var blood = ClanWorld.clan_name(String(p["clan"])) if String(p["clan"]) != "" else "$world_bloodline$"
			var fp = _first(String(p["name"]))
			return {"title": _title(inc), "rank": rank_of(inc),
				"brief": Lang.f("world_was_taken_from_their_room", {"who": Lang.who(p), "blood": blood, "who2": fn, "who3": fn, "text": fp, "who4": fn}),
				"steps": [
					{"kind": "talk", "at": start, "npc": kin, "text": Lang.f("world_talk_waiting_outside_gate", {"who": Lang.who(kin)}),
						"say": Lang.f("world_when_i_woke_up_bed", {"who": fn, "text": fp})},
					{"kind": "track", "from": start, "to": hide, "text": "$world_follow_abductors_trail$"},
					{"kind": "kill", "at": hide, "enemy": foe, "n": 1, "boss": {"name": String(kp["name"]), "person": String(kp["id"])}, "hostage": _person_npc("rehine", p),
						"text": Lang.f("world_stop_abductor", {"who": Lang.who(kp)})},
					{"kind": "talk", "npc_id": "rehine", "text": Lang.f("world_untie_hostage", {"text": fp}), "say": Lang.f("world_came_they_were_taking_me", {"who": fn}), "then": "follow"},
					{"kind": "talk", "at": M._inside(vid, 0.0, 0.3), "npc": kin, "followers": true, "reunion": "rehine", "reunion_say": ["$missions_im_back$", Lang.f("world_ill_never_let_out_my", {"text": fp})], "pay": "pouch",
						"text": Lang.f("world_reunite_rescued_with_waiting_village", {"who": Lang.who(kin), "text": fp}), "say": "$world_brought_them_back_our_clan$"}]}
		"envoy":
			if p.is_empty() or not WorldPeople.alive(p):
				return {}
			var start = M._start_spot(vid, 10, 40)
			var dest = M._poi(["inn", "hamlet", "town", "settlement"], start, 2500.0)
			if dest == null or Vector2(dest[0], dest[1]).distance_to(Vector2(start[0], start[1])) < 300:
				dest = M._near_spot(start, 700, 1200, true)
			var fl = W._people(foe, 2)
			var other = _person_npc("karsi", fl.pick_random(), Lang.f("world_envoy", {"who": fn.trim_suffix("gakure")})) if not fl.is_empty() else M._npc("karsi", Lang.f("world_envoy", {"who": fn.trim_suffix("gakure")}), "ninja")
			return {"title": _title(inc), "rank": "B",
				"brief": Lang.f("world_relations_with_tense_kage_has", {"who": fn, "who2": Lang.who(p), "who3": fn}),
				"steps": [
					{"kind": "talk", "at": start, "npc": _person_npc("eskort", p, "$world_envoy_2$"), "text": Lang.f("world_meet_envoy_at_gate", {"who": Lang.who(p)}),
						"say": Lang.f("world_i_have_sealed_letter_walk", {"who": fn})},
					{"kind": "escort", "npc_id": "eskort", "from": start, "to": dest, "ambush": [[0.4, foe, 2], [0.8, foe, 3]], "text": "$world_protect_envoy_all_way_meeting$"},
					{"kind": "talk", "at": M._near_spot(dest, 6, 12), "npc": other, "text": Lang.f("world_complete_meeting_with_envoy", {"who": fn}),
						"say": "$world_our_own_people_set_that$"}]}
		"front", "ally":
			var fr = String(inc.get("front", ""))
			if fr == "" or Game.village(fr).is_empty():
				return {}
			var ally = String(inc.get("ally", vid))
			var side = vid if String(inc["kind"]) == "front" else ally
			if not W.at_war(side, foe):
				return {}
			var spot = M._spot(fr, 300, 700)
			var cl = W._people(side, 2)
			var cmd = _person_npc("komutan", cl.pick_random(), "$world_commander$") if not cl.is_empty() else M._npc("komutan", "$world_front_commander$", "ninja")
			var an = WorldPeople.vname(ally)
			var br = (Lang.f("world_we_at_war_with_front", {"who": fn, "village": WorldPeople.vname(fr), "who2": fn})) if String(inc["kind"]) == "front" \
				else (Lang.f("world_our_ally_at_war_with", {"text": an, "who": fn, "village": WorldPeople.vname(fr), "who2": fn}))
			return {"title": _title(inc), "rank": "A", "brief": br,
				"steps": [
					{"kind": "talk", "at": M._near_spot(spot, 60, 90), "npc": cmd, "text": Lang.f("world_meet_commander_at_front", {"who": Lang.who(cmd)}),
						"say": Lang.f("world_so_came_outpost_behind_that", {"who": fn})},
					{"kind": "kill", "at": spot, "enemy": foe, "n": 5, "camp": true, "text": Lang.f("world_take_forward_outpost", {"who": fn})},
					{"kind": "talk", "npc_id": "komutan", "pay": "pouch", "text": "$world_report_commander$", "say": Lang.f("world_outpost_has_fallen_all_will", {"village": (WorldPeople.vname(vid) if String(inc["kind"]) == "front" else an)})}]}
		"spy":
			var camp = M._spot(foe, 300, 700)
			var war = W.at_war(vid, foe)
			return {"title": _title(inc), "rank": "A",
				"brief": Lang.f("world_we_at_war_with_their" if war \
					else "world_may_be_preparing_raid_slip", {"who": fn}),
				"steps": [
					{"kind": "stealth", "at": camp, "enemy": foe, "n": 4, "goal": "$world_war_plans$" if war else "$world_raid_plans$", "text": "$world_take_plans_unseen_f_stay$"},
					{"kind": "goto", "at": M._inside(vid, 0.0, 0.2), "r": 18.0, "name": "$misc_village$", "text": "$world_bring_plans_village$"}]}
	return {}
