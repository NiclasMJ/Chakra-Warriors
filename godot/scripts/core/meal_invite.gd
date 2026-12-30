class_name MealInvite
extends RefCounted
## Hafif açlık (2026-12-14 Discord: "yemek yemeyince ceza olmasın; antrenmandayken kardeşin akşam yemeğine çağırsın,
## köyde yakın dostun 'gel bir şeyler yiyelim, en güçlü shinobi karnını tok tutar' desin"):
## · ceza yok. Yemek yiyince "Tok karın" (antrenman / ustalık kazancı +%10, 20 dk)
## · uzun süre yemeyince: antrenman alanındaysan kardeşin (yoksa annen / baban), köyde yürürken yakın bir dostun yanına gelir,
##   seni yemeğe çağırır; kabul edersen birlikte yemeğe gidilir (dostun ısmarlar)
## · kaçakken köy yok: sığınaktaki ateşin kazanından çorba içilir (Progress "rogue_stew")

const HUNGRY := 1500.0     # oyun saniyesi: bu kadar yemeyince acıkırsın (25 dk oynama)
const AGAIN := 900.0       # iki davet arası
const FED_BUFF := 1200.0

static var _t := 0.0
static var _who := ""      # davet eden dostun kimliği
static var _node: Node = null
static var _asked := false


static func pr() -> Dictionary:
	return Game.profile


## Yemek yendi (Aging.feed her sofradan çağrılır)
static func fed() -> void:
	if pr().is_empty():
		return
	pr()["ate_t"] = Aging.clock()
	Buffs.add("tok", FED_BUFF, {"_name": "$misc_full_stomach$", "_desc": "$misc_well_fed_training_mastery_gain$"})


static func hungry() -> bool:
	if not pr().has("ate_t"):
		pr()["ate_t"] = Aging.clock()
	return Aging.clock() - float(pr()["ate_t"]) > HUNGRY


static func tick(dt: float) -> void:
	var pl = Game.player
	if pl == null or pr().is_empty():
		return
	var F = LazyFx.g("Friends")
	var me = F.inst()
	if me == null:
		return
	# yolda gelen davetçi: yanına varınca konuşur
	if is_instance_valid(_node) and not _asked:
		if _node != me.visitor:
			_node = null
		elif _node.global_position.distance_to(pl.global_position) < 3.4:
			_asked = true
			_ask()
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 5.0
	if not hungry() or Aging.clock() - float(pr().get("meal_inv_t", -9999.0)) < AGAIN:
		return
	if Missions.quiet() or (Interiors.inst and Interiors.inst.inside != "") or pl.in_fight() or not (me.act as Dictionary).is_empty():
		return
	if me.visitor != null and is_instance_valid(me.visitor):
		return
	if Orgs.is_rogue():
		pr()["meal_inv_t"] = Aging.clock()
		Hud.msg(LazyFx.g("Lang").t("$misc_stomach_growls_theres_always_something$"), Color(1.0, 0.85, 0.6), 5.0)
		return
	var v = Game.village(Progress.home())
	if v.is_empty() or Game.to_map(pl.global_position).distance_to(Vector2(v["x"], v["y"])) > float(v["r"]):
		return
	var id := ""
	var tp: Vector3 = Exams.find_point(["training"])
	var at_train = tp != Vector3.ZERO and pl.global_position.distance_to(tp) < 70.0
	if at_train:
		for rel in ["kardeş", "anne", "baba"]:
			var kid = String(LazyFx.g("Kin").id_of(rel))
			if kid != "" and _ok(kid):
				id = kid
				break
	else:
		var best := 49
		for k in F.all().keys():
			var f: Dictionary = F.all()[k]
			if int(f.get("bond", 0)) > best and _ok(String(k)) and String(f.get("kin", "")) == "":
				best = int(f["bond"])
				id = String(k)
	if id == "":
		return
	pr()["meal_inv_t"] = Aging.clock()
	var d = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 18.0
	me.visitor = me._spawn_npc(id, pl.global_position + d, true)
	me.visit_t = 0.0
	_node = me.visitor
	_who = id
	_asked = false
	Hud.msg(Lang.tf("family_looking_for_coming_way", {"all": F.all()[id]["name"]}), Color(1, 0.85, 0.6))


static func _ok(id: String) -> bool:
	var F = LazyFx.g("Friends")
	if not F.all().has(id):
		return false
	var f: Dictionary = F.all()[id]
	return not f.get("dead", false) and not f.get("party", false) and F.available(f) and not f.get("rogue", false)


static func _ask() -> void:
	var F = LazyFx.g("Friends")
	if not F.all().has(_who) or not is_instance_valid(_node):
		return
	var f: Dictionary = F.all()[_who]
	var rel = String(f.get("kin", ""))
	var line: String
	match rel:
		"kardeş":
			line = ["$misc_still_training_mom_made_dinner$",
				"$misc_youve_been_beating_dummies_all$",
				"$misc_ninja_who_skips_meals_goes$"].pick_random()
		"anne", "baba":
			line = ["$misc_forgot_eat_again_didnt_cant$",
				"$misc_strength_arms_comes_from_plate$"].pick_random()
		_:
			line = ["$misc_hey_come_grab_something_eat$",
				"$misc_look_pale_when_did_last$",
				"$misc_jutsu_come_out_half_baked$"].pick_random()
	line = LazyFx.g("Lang").t(line)
	_node.wait = 8.0
	_node.say(line, 4.0)
	var id = _who
	Hud.dialog(String(f["name"]), line, [
		{"label": "$misc_lets_go$", "cb": func():
			F.begin_activity(id, "meal")
			var me = F.inst()
			if me and not (me.act as Dictionary).is_empty():
				me.act["free"] = true},
		{"label": "$misc_later_im_busy_right_now$", "cb": func():
			if is_instance_valid(_node):
				_node.say(LazyFx.g("Lang").t("$misc_fine_but_remember_cant_get$"), 3.0)
			F.add_bond(id, -1)},
	])
