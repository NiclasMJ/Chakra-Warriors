extends RefCounted
## KÜÇÜK KÖY YÜKSELİŞİ (2026-12-02 kullanıcı: "küçük köy oynanışı farklı olacak: yönetici olup belli bir nüfusa ulaştıktan sonra —
## dışarıdan klanları falan misafir ettikçe — Kage olup gerçek bir köye dönüştürebileceğiz"; "şehir olunca duvar gelsin").
## Küçük köyün lideri Kage değil, "<Köy> no Osa"dır. Köy nüfusunu büyütür:
##  · göçmen aileler: savaştaki büyük köylerden ve düşmüş köylerden kaçan aileler en yakın küçük köyün kapısına gelir (dünya
##    olayından doğar, oyuncunun yanında değil); lider kabul ederse hazineden ev parası çıkar, aile köyün nüfus kaydına girer
##  · klan sığınması: Kage emirlerindeki "başka köyden klan kat" (KageOrders.absorb) küçük köyde de çalışır
## Nüfus RISE_POP'a ulaşınca, en az iki büyük köy tanıyorsa (ilişki >= 0) ve hazinede sur parası varsa lider köyü GİZLİ KÖY ilan eder:
## unvan "<Köy>kage" olur, köy surlu olarak yeniden kurulur (BuildSites.walled). YALNIZ OYUNCU (kullanıcı 2026-12-02: "köyü büyütme
## olayı sadece oyuncu için, NPC yapamayacak; o yüzden zirvede 6. koltuk yeter").
## Kayıt: Game.profile["rise"] = {"refugees": {vid: [{"name", "n", "from"}]}, "t"}; şehir olan köyler profile["village_city"][vid].

const RISE_POP := 600
const WALL_COST := 150000
const HOUSE_COST := 4000      # bir göçmen ailenin evi (Kage hazinesi)
const DAY := 140.0            # gerçek sn: göç olaylarının turu
const MAX_WAIT := 3           # bir köyün kapısında bekleyen en çok göçmen grubu
const CITY_TITLE := {"kusa": "Kusakage", "ame": "Amekage", "taki": "Takikage", "oto": "Otokage", "yu": "Yukage",
	"shimo": "Shimokage", "tani": "Tanikage"}

static var _t := 30.0


static func L():
	return LazyFx.g("Lang")


static func WR():
	return LazyFx.g("WorldRelations")


static func D() -> Dictionary:
	if not Game.profile.has("rise"):
		Game.profile["rise"] = {"refugees": {}}
	return Game.profile["rise"]


static func minors() -> Array:
	var out := []
	for v in Progress.HOME_VILLAGES:
		if not v in Progress.GREAT_FIVE and not Game.village(v).is_empty():
			out.append(v)
	return out


static func is_city(vid: String) -> bool:
	return not Game.profile.is_empty() and (Game.profile.get("village_city", {}) as Dictionary).has(vid)


static func pop(vid: String) -> int:
	return int(LazyFx.g("ClanFolk").village_pop(vid)["total"])


static func player_leads(vid: String) -> bool:
	return Kage.is_kage() and Progress.home() == vid


static func waiting(vid: String) -> Array:
	return (D()["refugees"] as Dictionary).get(vid, [])


## Tanıyan büyük köyler (ilişki >= 0, savaşta değil)
static func recognizers(vid: String) -> Array:
	return WR().GREAT.filter(func(g): return not LazyFx.g("VillageFall").down(g) and WR().rel(vid, g) >= 0 and not WR().at_war(vid, g))


static func can_rise(vid: String) -> bool:
	return not is_city(vid) and pop(vid) >= RISE_POP and recognizers(vid).size() >= 2


# ------------------------------------------------------------------ dünya turu
static func tick(dt: float) -> void:
	if Game.profile.is_empty():
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = DAY
	_day()


static func _day() -> void:
	var VF = LazyFx.g("VillageFall")
	var ms := minors().filter(func(m): return not VF.down(m) and not is_city(m))
	if ms.is_empty():
		return
	# kaçış kaynakları: savaştaki büyük köyler + düşmüş köyler (gerçek dünya durumu)
	var sources := []
	for g in WR().GREAT:
		if VF.down(g):
			sources.append([g, 0.5])
		elif not WR().wars_of(g).is_empty():
			sources.append([g, 0.3])
	for src in sources:
		if randf() > float(src[1]):
			continue
		var g := String(src[0])
		var c0: Vector2 = Vector2(float(Game.village(g)["x"]), float(Game.village(g)["y"]))
		var best := ""
		var bd := 1e18
		for m in ms.filter(func(x): return player_leads(x)):   # yalnız oyuncunun yönettiği küçük köy (kullanıcı 2026-12-02: NPC köy büyütmez)
			if waiting(m).size() >= MAX_WAIT:
				continue
			var d := c0.distance_to(Vector2(float(Game.village(m)["x"]), float(Game.village(m)["y"])))
			if d < bd:
				bd = d
				best = m
		if best == "":
			continue
		var grp := {"name": _new_name(), "n": randi_range(8, 24), "from": g}
		if not (D()["refugees"] as Dictionary).has(best):
			D()["refugees"][best] = []
		D()["refugees"][best].append(grp)
		if player_leads(best):
			Kage.add_log(Lang.tf("world_family_people_fled_from_arrived", {"who": Lang.who(grp), "grp": int(grp["n"]), "village": WR().vn(g)}))


static func _new_name() -> String:
	var VF = LazyFx.g("VillageFall")
	var taken := {}
	for k in Game.profile.get("folk_fam_n", {}):
		taken[String(Game.profile["folk_fam_n"][k]).to_lower()] = true
	for i in 40:
		var nm: String = String(VF.PRE[randi() % VF.PRE.size()]) + String(VF.SUF[randi() % VF.SUF.size()])
		if not taken.has(nm.to_lower()) and not nm.ends_with("kage") and not nm.ends_with("hime"):
			return nm
	return "Nagare"


## Göçmen aileyi köye al: aile köyün nüfus kaydına girer (ClanFolk aile birimi: ev, sokakta sakin, yaşlanma, doğum)
static func accept(vid: String, grp: Dictionary, by_player := true) -> void:
	if by_player:
		var k: Dictionary = Kage.st()
		if int(k["funds"]) < HOUSE_COST:
			Hud.dialog(L().t("$beasts_senior_advisor$"), Lang.tf("world_treasury_cant_pay_for_house", {"house_cost": HOUSE_COST}), [])
			return
		k["funds"] = int(k["funds"]) - HOUSE_COST
	(D()["refugees"].get(vid, []) as Array).erase(grp)
	var CF = LazyFx.g("ClanFolk")
	CF.fam_map(vid)
	var key := "fam_" + String(grp["name"]).to_lower()
	Game.profile["folk_fam"][vid][key] = int(grp["n"])
	Game.profile["folk_fam_n"][key] = String(grp["name"])
	CF._doors.erase(vid)
	var fr := String(grp.get("from", ""))
	if fr != "":
		WR().change(vid, fr, -2)   # kaçanı kabul etmek geldiği köyün hoşuna gitmez
	var msg: String = Lang.tf("world_family_people_settled_village_population", {"who": Lang.who(grp), "grp": int(grp["n"]), "village": WR().vn(vid), "village2": pop(vid)})
	if by_player:
		Kage.add_log(msg)
		Hud.banner(L().t("$world_new_family$"), msg, Color(0.9, 0.85, 0.6))
	else:
		WR()._hist(msg)


static func reject(vid: String, grp: Dictionary, by_player := true) -> void:
	(D()["refugees"].get(vid, []) as Array).erase(grp)
	if by_player:
		Kage.add_log(Lang.tf("world_family_was_turned_away_theyll", {"who": Lang.who(grp)}))


# ------------------------------------------------------------------ Kıdemli Danışman (küçük köy lideri)
static func status_line(vid: String) -> String:
	if is_city(vid):
		return Lang.tf("world_our_village_now_hidden_village", {"village": pop(vid)})
	return Lang.tf("world_village_population_become_hidden_village", {"village": pop(vid), "rise_pop": RISE_POP, "village2": recognizers(vid).size(), "wall_cost": WALL_COST})


static func options(vid: String) -> Array:
	if not vid in minors() or not player_leads(vid):
		return []
	var opts := []
	var w := waiting(vid)
	if not w.is_empty():
		opts.append({"label": Lang.tf("world_refugee_families_at_gate_groups", {"n": w.size()}), "cb": func(): _refugee_menu(vid)})
	if not is_city(vid):
		opts.append({"label": L().t("$world_declare_hidden_village_become_kage$"), "cb": func(): _rise_menu(vid)})
	return opts


static func _refugee_menu(vid: String) -> void:
	var opts := []
	for grp in waiting(vid):
		var g: Dictionary = grp
		opts.append({"label": Lang.tf("world_family_people_from_take_them", {"who": Lang.who(g), "n": int(g["n"]), "village": WR().vn(String(g["from"])), "house_cost": HOUSE_COST}), "cb": func(): accept(vid, g)})
		opts.append({"label": Lang.tf("world_turn_away_family", {"who": Lang.who(g)}), "cb": func(): reject(vid, g)})
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$beasts_senior_advisor$"), L().t("$world_families_fleeing_war_waiting_at$"), opts)


static func _rise_menu(vid: String) -> void:
	var lines := [status_line(vid)]
	var rec := recognizers(vid)
	if not rec.is_empty():
		lines.append(Lang.tf("world_great_villages_that_recognise_us", {"village": ", ".join(PackedStringArray(rec.map(func(g): return WR().vn(g))))}))
	var k: Dictionary = Kage.st()
	var opts := []
	if can_rise(vid) and int(k["funds"]) >= WALL_COST:
		opts.append({"label": Lang.tf("world_yes_declare_hidden_village_build", {"wall_cost": WALL_COST}), "cb": func(): rise(vid, true)})
	else:
		if pop(vid) < RISE_POP:
			lines.append(L().t("$world_not_enough_people_take_refugee$"))
		if rec.size() < 2:
			lines.append(L().t("$world_not_enough_great_villages_recognise$"))
		if int(k["funds"]) < WALL_COST:
			lines.append(Lang.tf("world_treasury_doesnt_have_ryo_for", {"wall_cost": WALL_COST}))
	opts.append({"label": L().t("$beasts_cancel$"), "cb": func(): pass})
	Hud.dialog(L().t("$beasts_senior_advisor$"), "\n".join(PackedStringArray(lines)), opts)


## Köy gizli köy olur: unvan Kage, sur gelir (köy yerinde yeniden kurulur), dünya haberi
static func rise(vid: String, by_player: bool) -> void:
	if is_city(vid):
		return
	if by_player:
		var k: Dictionary = Kage.st()
		if int(k["funds"]) < WALL_COST or not can_rise(vid):
			return
		k["funds"] = int(k["funds"]) - WALL_COST
	if not Game.profile.has("village_city"):
		Game.profile["village_city"] = {}
	Game.profile["village_city"][vid] = {"t": Aging.clock(), "by": "player" if by_player else "ai"}
	var title: String = CITY_TITLE.get(vid, "Kage")
	var vn: String = WR().vn(vid)
	WR()._news(Lang.f("world_has_been_declared_hidden_village", {"village": vn, "title": title}), Color(1.0, 0.85, 0.45))
	if by_player:
		Kage.add_log(Lang.tf("world_became_hidden_village_title", {"village": vn, "title": title}))
		Hud.banner(L().t("$world_hidden_village$"), Lang.tf("world_now_hidden_village_wall_being", {"village": vn, "title": title}), Color(1.0, 0.85, 0.45))
		LazyFx.g("Journal").add(Lang.f("world_i_declared_hidden_village_i", {"village": vn, "title": title}), "milestone")
	_rebuild(vid)
	Game.save_game()


## Köyü yerinde yeniden kur (sur gelsin); şehir köyün önbelleği ayrı tutulur (VillageBake)
static func _rebuild(vid: String) -> void:
	var st = Game.world.get_node_or_null("VillageStream") if Game.world != null else null
	if st == null and Game.world != null:
		for n in Game.world.find_children("VillageStream", "", true, false):
			st = n
	if st != null and st.has_method("reload"):
		st.reload(vid)
