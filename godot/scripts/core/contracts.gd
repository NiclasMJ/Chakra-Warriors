class_name Contracts
extends RefCounted
## Çağırma sözleşmeleri (Kuchiyose), boy kademeleri, ortak jutsular, ters çağırma ve sözleşmeye özel Sennin Modları.
## profile["contracts"] = {id: {"mastery": sn, "sage": bool, "sage_trials": n}}, profile["summon"] = aktif sözleşme
## Kademe: 0 küçük (haberci/izci), 1 orta (savaşçı), 2 dev (binek/boss). Chakra ve ustalıkla açılır.

const TIER_NAMES := ["Küçük", "$beasts_medium$", "$beasts_giant$", "İri"]   # 3 (İri): orta ile dev arası (Aoda); sıra için TIER_ORDER
const TIER_ORDER := [0, 1, 3, 2]              # küçükten büyüğe
const TIER_COST := [12.0, 40.0, 90.0, 62.0]
const TIER_UPKEEP := [0.5, 1.2, 3.0, 2.0]   # chakra/sn; küçük çağrı da bedava değil (sayaç kalktı, 2026-12-21)          # chakra/sn
const TIER_LIFE := [90.0, 60.0, 45.0, 55.0]
## kademe için gereken Kuchiyose ustalığı (kullanıcı 2026-12-22: "kuchiyose attıkça gelişsin, en büyüğü hemen gelmesin, 80'de gelsin").
## Eskiden sözleşmenin çağrılı kalma saniyesiydi (90 sn dışarıda tutan dev çağrıyı açıyordu); artık genel Kuchiyose ustalık dalı
const TIER_MASTERY := [0.0, 30.0, 80.0, 55.0]
const TIER_LEVEL := [1, 8, 18, 13]

## Sözleşmeler. realm: gizli yer (sennin eğitimi + sözleşme), sage: sennin modu var mı
const DEFS := {
	"kurbağa": {"name": "$beasts_toad_contract$", "animal": "$beasts_toads$", "realm": "$beasts_gamayama_toad_mountain$", "sage": true, "color": Color(1.0, 0.55, 0.15),
		"sage_name": "$beasts_toad_sage_mode$", "elder": "$beasts_sage_gamasen$", "realm_target": Vector2(6500, -7500),
		"intro": "$beasts_welcome_mountain_giant_mushrooms_waterfalls$",
		"tiers": {
			0: {"name": "Gamakichi", "model": "toad_small", "h": 0.55, "hp": 60.0, "role": "scout", "dmg": 8.0, "speed": 8.0,
				"lines": ["$beasts_ribbit_ribbit_did_bring_snacks$", "$beasts_ill_keep_lookout_shout_when$", "$beasts_called_me_work_again$"]},
			1: {"name": "Gamaken", "model": "toad_mid", "h": 12.0, "hp": 420.0, "role": "fighter", "dmg": 28.0, "speed": 9.0,
				"lines": ["$beasts_my_blades_ready_partner$", "$beasts_ive_got_back$", "$beasts_for_toad_honour$"]},
			2: {"name": "Gamabunta", "model": "toad_boss", "h": 34.0, "hp": 2400.0, "role": "giant", "dmg": 90.0, "speed": 11.0, "mount": true,
				"lines": ["$beasts_what_did_summon_me_for$", "$beasts_climb_my_head_lets_crush$", "$beasts_combine_my_oil_with_fire$"]},
		}},
	"yılan": {"name": "$beasts_snake_contract$", "animal": "$beasts_snakes$", "realm": "$beasts_hebiana_snake_cave$", "sage": true, "color": Color(0.65, 0.35, 0.85),
		"sage_name": "$beasts_snake_sage_mode$", "elder": "$beasts_shiramiya_white_snake_sage$", "realm_target": Vector2(4300, 7600),
		"intro": "$beasts_ssss_few_dare_enter_my$",
		"tiers": {
			0: {"name": "$beasts_snake_swarm$", "model": "snake_swarm", "h": 0.6, "hp": 80.0, "role": "binder", "dmg": 10.0, "speed": 9.0,
				"lines": ["Ssss...", "$beasts_where_our_prey$"]},
			1: {"name": "$beasts_giant_snake$", "model": "snake_giant", "h": 4.5, "len": 21.0, "hp": 600.0, "role": "fighter", "dmg": 34.0, "speed": 12.0,
				"lines": ["$beasts_did_bring_me_sacrifice$", "$beasts_my_venom_ready$", "$beasts_ssss_my_patience_has_its$"]},
			3: {"name": "Aoda", "model": "snake_aoda", "h": 18.0, "len": 60.0, "hp": 1700.0, "role": "giant", "dmg": 68.0, "speed": 17.0, "mount": true,
				"lines": ["$beasts_i_am_at_command$", "$beasts_climb_onto_my_head_i$", "$beasts_i_will_not_let_them$"]},
			2: {"name": "Manda", "model": "snake_boss", "h": 24.0, "len": 65.5, "hp": 3200.0, "role": "giant", "dmg": 110.0, "speed": 14.0, "mount": true,
				"lines": ["$beasts_i_demand_hundred_sacrifices_return$", "$beasts_woke_me_for_something_this$", "$beasts_be_crushed$"]},
		}},
	"sümüklü": {"name": "$beasts_slug_contract$", "animal": "$beasts_slugs$", "realm": "$beasts_namekumori_misty_slug_forest$", "sage": true, "color": Color(0.55, 0.85, 0.55),
		"sage_name": "$beasts_slug_sage_mode$", "elder": "$beasts_mother_sage_namekura$", "realm_target": Vector2(8000, -9500),
		"intro": "$beasts_slow_but_patient_one_who$",
		"tiers": {
			0: {"name": "$beasts_katsuyu_fragments$", "model": "slug_frag", "h": 0.35, "hp": 50.0, "role": "healer", "dmg": 0.0, "speed": 7.0,
				"lines": ["$beasts_im_healing_wounds$", "$beasts_stay_calm_were_here$"]},
			1: {"name": "$beasts_katsuyu_divided$", "model": "slug_acid", "h": 5.0, "len": 12.9, "hp": 520.0, "role": "fighter", "dmg": 26.0, "speed": 6.0,
				"lines": ["$beasts_my_acid_melts_armor$", "$beasts_i_wont_leave_side$"]},
			2: {"name": "Katsuyu", "model": "slug_queen", "h": 30.0, "len": 72.9, "hp": 3000.0, "role": "giant_healer", "dmg": 70.0, "speed": 7.0, "mount": true,
				"lines": ["$beasts_ill_divide_heal_everyone$", "$beasts_acid_wave_coming_stand_back$", "$beasts_dont_worry_no_one_going$"]},
		}},
	"şahin": {"name": "$beasts_hawk_contract$", "animal": "$beasts_hawks$", "realm": "", "sage": false, "color": Color(0.8, 0.65, 0.45), "keeper": "kumo",
		"intro": "$beasts_sky_knows_no_borders_hawks$",
		"tiers": {
			0: {"name": "$beasts_messenger_hawk$", "model": "hawk_small", "h": 0.7, "hp": 50.0, "role": "scout", "dmg": 8.0, "speed": 14.0, "fly": true, "lines": ["$beasts_kreee$"]},
			1: {"name": "$beasts_kazamaru_riding_hawk$", "model": "hawk_mount", "h": 5.0, "hp": 380.0, "role": "fighter", "dmg": 22.0, "speed": 22.0, "fly": true, "mount": true,
				"lines": ["$beasts_jump_my_back$", "$beasts_wind_with_us$"]},
			2: {"name": "Garuda", "model": "hawk_giant", "h": 16.0, "hp": 1600.0, "role": "giant", "dmg": 60.0, "speed": 28.0, "fly": true, "mount": true,
				"lines": ["$beasts_my_wings_will_raise_hurricane$", "$beasts_hold_tight$"]},
		}},
	"köpek": {"name": "$beasts_ninken_contract$", "animal": "$appearance_ninja_dogs$", "realm": "", "sage": false, "color": Color(0.55, 0.45, 0.35), "keeper": "konoha",
		"intro": "$beasts_our_noses_never_miss_trail$",
		"tiers": {
			0: {"name": "Pakkun", "model": "dog_small", "h": 0.5, "hp": 70.0, "role": "tracker", "dmg": 10.0, "speed": 9.0, "lines": ["$beasts_ive_got_scent$", "$beasts_woof_this_way$"]},
			1: {"name": "$beasts_ninken_pack$", "model": "dog_pack", "h": 0.9, "hp": 120.0, "role": "pack", "dmg": 14.0, "speed": 13.0, "count": 6,
				"lines": ["$beasts_were_all_here$", "$beasts_bite_hold$"]},
			2: {"name": "Bull", "model": "dog_giant", "h": 2.6, "hp": 1800.0, "role": "giant", "dmg": 70.0, "speed": 18.0, "mount": true,
				"lines": ["$beasts_eldest_pack_has_come_climb$", "$beasts_their_scent_my_nose_they$"]},
		}},
	"maymun": {"name": "$beasts_monkey_contract$", "animal": "$beasts_monkeys$", "realm": "", "sage": false, "color": Color(0.7, 0.5, 0.3), "keeper": "konoha",
		"intro": "$beasts_monkey_kings_line_knows_how$",
		"tiers": {
			0: {"name": "$beasts_kibi_young_monkey$", "model": "monkey_small", "h": 1.3, "hp": 140.0, "role": "fighter", "dmg": 14.0, "speed": 12.0, "lines": ["$beasts_heee_lets_fight$"]},
			1: {"name": "$beasts_monkey_king_enma$", "model": "monkey_king", "h": 2.4, "hp": 600.0, "role": "staff", "dmg": 30.0, "speed": 12.0,
				"lines": ["$beasts_im_turning_into_diamond_staff_2$", "$beasts_dont_swing_me_around_for$"]},
		}},
	"karga": {"name": "$beasts_crow_contract$", "animal": "$beasts_crows$", "realm": "", "sage": false, "color": Color(0.2, 0.2, 0.25), "keeper": "kiri",
		"intro": "$beasts_crows_whisper_shadows_they_deceive$",
		"tiers": {
			0: {"name": "$beasts_crow_flock$", "model": "crow_flock", "h": 0.5, "hp": 60.0, "role": "genjutsu", "dmg": 12.0, "speed": 16.0, "fly": true, "count": 5, "lines": ["$beasts_caw$"]},
		}},
	"semender": {"name": "$beasts_salamander_contract$", "animal": "$beasts_salamanders$", "realm": "", "sage": false, "color": Color(0.35, 0.3, 0.45), "keeper": "ame",
		"intro": "$beasts_poison_mist_breath_swamps_master$",
		"tiers": {
			2: {"name": "Ibuse", "model": "salamander", "h": 9.0, "len": 39.0, "hp": 2600.0, "role": "giant", "dmg": 60.0, "speed": 9.0, "mount": true,
				"lines": ["$beasts_whoever_breathes_my_poison_mist$", "$beasts_spread_my_mist_with_wind$"]},
		}},
	"kaplumbağa": {"name": "$beasts_turtle_contract$", "animal": "$beasts_turtles$", "realm": "", "sage": false, "color": Color(0.35, 0.55, 0.4), "keeper": "kiri",
		"intro": "$beasts_patient_shell_bears_every_blow$",
		"tiers": {
			0: {"name": "Ningame", "model": "turtle_small", "h": 1.3, "hp": 300.0, "role": "tank", "dmg": 16.0, "speed": 3.4, "lines": ["$beasts_get_behind_my_shell$"]},
			2: {"name": "Genbu", "model": "turtle_giant", "h": 22.0, "len": 55.0, "hp": 4000.0, "role": "giant", "dmg": 50.0, "speed": 6.2, "mount": true, "seat": Vector3(0, 0.66, -0.72),
				"lines": ["$beasts_i_could_carry_village_my$", "$beasts_patience_young_ninja$"]},
		}},
	"gelincik": {"name": "$beasts_sickle_weasel_contract$", "animal": "$beasts_sickle_weasels$", "realm": "", "sage": false, "color": Color(0.85, 0.8, 0.7), "keeper": "suna",
		"intro": "$beasts_wind_cuts_with_sickle$",
		"tiers": {
			1: {"name": "Kamatari", "model": "weasel_trio", "h": 0.8, "hp": 160.0, "role": "wind", "dmg": 24.0, "speed": 11.0, "count": 3,
				"lines": ["$beasts_wind_sickle$", "$beasts_were_fast_very_fast$"]},
		}},
	"kedi": {"name": "$beasts_ninneko_contract$", "animal": "$beasts_ninja_cats$", "realm": "", "sage": false, "color": Color(0.35, 0.45, 0.8), "keeper": "kumo",
		"intro": "$beasts_cats_arent_loyal_but_with$",
		"tiers": {
			0: {"name": "Ninneko Denka", "model": "cat_small", "h": 0.6, "hp": 90.0, "role": "fighter", "dmg": 12.0, "speed": 8.0, "lines": ["$beasts_meow_food_first$"]},
			2: {"name": "Nekomata", "model": "cat_giant", "h": 16.0, "len": 28.4, "hp": 2000.0, "role": "giant", "dmg": 75.0, "speed": 18.0, "mount": true,
				"lines": ["$beasts_my_blue_flames_burn$", "$beasts_ride_my_back_i_run$"]},
		}},
	"baku": {"name": "$beasts_baku_contract$", "animal": "Baku", "realm": "", "sage": false, "color": Color(0.9, 0.4, 0.15), "keeper": "konoha",
		"intro": "$beasts_beast_that_eats_nightmares_when$",
		"tiers": {
			2: {"name": "Baku", "model": "baku", "h": 26.0, "hp": 2600.0, "role": "giant", "dmg": 60.0, "speed": 8.0, "mount": true,
				"lines": ["...", "Hrooooo..."]},
		}},
	"örümcek": {"name": "$beasts_spider_contract$", "animal": "$beasts_spiders$", "realm": "", "sage": false, "color": Color(0.3, 0.25, 0.2), "keeper": "oto",
		"intro": "$beasts_theres_no_escape_from_our$",
		"tiers": {
			1: {"name": "Kyodaigumo", "model": "spider", "h": 7.0, "hp": 700.0, "role": "binder", "dmg": 26.0, "speed": 11.0, "mount": true, "seat": Vector3(0, 0.8, 0.3),
				"lines": ["$beasts_im_weaving_my_web$", "$beasts_caught_little_fly$"]},
		}},
	"taşkurbağa": {"name": "$beasts_stone_toad_contract$", "animal": "$beasts_stone_toads$", "realm": "", "sage": false, "color": Color(0.55, 0.66, 0.4), "keeper": "kusa",
		"intro": "$beasts_once_every_hundred_years_one$",
		"tiers": {
			2: {"name": "Iwahibiki", "model": "iwahibiki", "h": 28.0, "hp": 2800.0, "role": "giant", "dmg": 80.0, "speed": 9.0, "mount": true, "seat": Vector3(0, 0.71, -0.71),
				"lines": ["$beasts_i_was_asleep_for_hundred$", "$beasts_when_my_drum_sounds_mountains$", "$beasts_climb_my_back_my_stone$"]},
		}},
}


static func p() -> Dictionary:
	return Game.profile


static func signed(id: String) -> bool:
	return p().get("contracts", {}).has(id)


static func active() -> String:
	var a = String(p().get("summon", ""))
	if signed(a):
		return a
	for k in p().get("contracts", {}):
		return k
	return ""


## Kademeleri açan değer: Kuchiyose ustalık dalı (her çağrı ve çağrılı geçen süre geliştirir)
static func ust() -> float:
	return Mastery.get_v(p(), "kuchiyose")


## Kademe açık mı (güç + ustalık)
static func tier_ok(t: int) -> bool:
	return int(p().get("level", 1)) >= TIER_LEVEL[t] and ust() >= TIER_MASTERY[t]


static func mastery(id: String) -> float:
	return float(p().get("contracts", {}).get(id, {}).get("mastery", 0.0))


## Eski kayıtlar: kuchiyose bilip sözleşmesi olmayanlara kurbağa sözleşmesi
static func ensure() -> void:
	var pr = p()
	if pr.is_empty():
		return
	if not pr.has("contracts"):
		pr["contracts"] = {}
		if "kuchiyose" in pr.get("learned", []) or "contract" in pr.get("skills", []):
			pr["contracts"][String(pr.get("summon", "kurbağa"))] = {"mastery": 0.0}
		if "sage" in pr.get("skills", []) and pr["contracts"].has("kurbağa"):
			pr["contracts"]["kurbağa"]["sage"] = true


## Sözleşmeyi kanla imzala
static func sign(id: String) -> void:
	var pr = p()
	ensure()
	if signed(id):
		return
	pr["contracts"][id] = {"mastery": 0.0, "sage": false, "sage_trials": 0}
	pr["summon"] = id
	if not "contract" in pr["skills"]:
		pr["skills"].append("contract")
	for jid in ["kuchiyose", "reverse_summoning_technique"]:
		if Data.jutsu.has(jid) and not jid in pr["learned"]:
			Progress.learn(jid, false)
	if Data.jutsu.has("zofuku_kuchiyose_no_jutsu") and int(pr["level"]) >= 18 and not "zofuku_kuchiyose_no_jutsu" in pr["learned"]:
		Progress.learn("zofuku_kuchiyose_no_jutsu", false)
	Hud.banner("$beasts_contract_signed$", Lang.f("beasts_kuchiyose_no_jutsu_learned", {"defs": Lang.who(DEFS[id])}), DEFS[id]["color"])
	if id == "gelincik" and not (pr.get("gear", []) as Array).any(func(g): return String(g.get("id", "")) == "temari_ogi"):
		Gear.grant(pr, "temari_ogi")   # kanon: Kamatari dev yelpazeyle çağrılır (Kirikiri Mai'nin aracı)
		Hud.msg("$beasts_contract_master_gave_giant_folding$", Color(0.93, 0.87, 0.74))
	teach_contract_arts(id)
	prewarm()
	Sfx.play("seal", null, 0.7)
	Game.save_soon()


## Mevcut chakra/ustalık/seviyeye göre çağrılabilecek en büyük kademe
static func best_tier(id: String, chakra: float, force_giant := false) -> int:
	var d: Dictionary = DEFS[id]["tiers"]
	var lv = int(p().get("level", 1))
	var m = ust()
	var best = -1
	for t in TIER_ORDER:
		if not d.has(t):
			continue
		if lv < TIER_LEVEL[t] or m < TIER_MASTERY[t] or chakra < TIER_COST[t]:
			continue
		best = t
	if best < 0:
		for t in TIER_ORDER:
			if d.has(t):
				return t
	return best


## İki kademenin küçüğü (3 numara orta ile dev arasında)
static func smaller_tier(a: int, b: int) -> int:
	return a if TIER_ORDER.find(a) <= TIER_ORDER.find(b) else b


## İlk çağrı donmasın: çember gölgelendiricisi, yer çatlağı dokusu ve (varsa) sözleşmenin Blender modeli oyuna girince /
## sözleşme imzalanınca hazırlanır; eskiden hepsi ilk çağrının karesinde yükleniyordu
static var _warm_keep := {}
static func prewarm() -> void:
	if p().is_empty() or (p().get("contracts", {}) as Dictionary).is_empty():
		return
	if not _warm_keep.has("circle"):
		_warm_keep["circle"] = load("res://shaders/summon_circle.gdshader")
		var cd = VFX._card(2, Color.BLACK, Color.BLACK, 6.0, false)
		if cd is Node:
			cd.queue_free()
	var bl = load("res://scripts/actors/summon_bl.gd")
	for id in p()["contracts"]:
		for t in DEFS.get(id, {}).get("tiers", {}):
			var md := String(DEFS[id]["tiers"][t].get("model", ""))
			if bl.has(md) and not _warm_keep.has(md):
				var path := String(bl.GLB[md]["path"])
				if ResourceLoader.load_threaded_request(path) != OK:
					continue
				_warm_keep[md] = null
				while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					await (Engine.get_main_loop() as SceneTree).process_frame
				_warm_keep[md] = ResourceLoader.load_threaded_get(path)   # elde tutulur: ilk çağrıda hazır


## Kuchiyose: çağırma çemberi + duman, kademe seçimi, NPC çağrıları için de kullanılır
static func summon(c: Node3D, jd: Dictionary) -> void:
	var tree = c.get_tree()
	var id = "kurbağa"
	var tier = 1
	var giant = String(jd.get("id", "")).begins_with("zofuku")
	if c is Player:
		ensure()
		id = active()
		if id == "":
			Hud.msg("$combat_have_no_animal_contract_find$", Color(1, 0.7, 0.5))
			return
		tier = best_tier(id, c.chakra + float(jd.get("cost", 0)), giant)
		var pref = int(p()["contracts"].get(id, {}).get("tier_pref", -1))   # Tab > Kuchiyose: tercih edilen kademe
		if pref >= 0 and DEFS[id]["tiers"].has(pref) and not giant:
			tier = smaller_tier(tier, pref)
		if giant and DEFS[id]["tiers"].has(2) and tier_ok(2) and c.chakra + float(jd.get("cost", 0)) >= TIER_COST[2]:
			tier = 2
		var extra = maxf(0.0, TIER_COST[tier] - float(jd.get("cost", 0)))
		c.chakra = maxf(0.0, c.chakra - extra)
		# aynı sözleşmenin eski çağrısını geri gönder
		for s in tree.get_nodes_in_group("summons"):
			if s.owner_f == c:
				s.dismiss()
	else:
		id = String(c.get_meta("contract", ["kurbağa", "yılan", "köpek"].pick_random()))
		tier = 1 if DEFS[id]["tiers"].has(1) else DEFS[id]["tiers"].keys()[0]
		if c.has_meta("contract_tier") and DEFS[id]["tiers"].has(int(c.get_meta("contract_tier"))):
			tier = int(c.get_meta("contract_tier"))   # boss: dev çağrı
	var sd: Dictionary = DEFS[id]["tiers"][tier]
	var pos: Vector3
	if c is Player:
		pos = Jutsu._aim_ground(c, null, 3.0 + sd["h"] * 0.4, 6.0 + sd["h"] * 0.6)
	else:
		pos = c.global_position + c.face_dir() * (3.0 + sd["h"] * 0.4)
	pos.y = Game.ground_height(pos.x, pos.z)
	# avuç yere çarpar: mühür avucun altından doğar, yazı çizgileri çağrının çıkacağı yere kadar yayılır
	var palm = c.global_position + c.face_dir() * 0.75
	palm.y = Game.ground_height(palm.x, palm.z)
	var col: Color = DEFS[id]["color"]
	_slam(c, palm, col, sd["h"])
	_circle(c, palm, maxf(2.6, palm.distance_to(pos) + maxf(1.2, sd["h"] * 0.45)), col)
	var count = int(sd.get("count", 1))
	var t0 = tree.create_timer(0.35)
	t0.timeout.connect(Combat.if_alive([c], func():
		if not is_instance_valid(c):
			return
		FX.smoke_puff(pos + Vector3.UP * sd["h"] * 0.5, maxf(1.5, sd["h"] * 0.35), 30 + int(sd["h"] * 3))
		if Game.world:
			Game.world.env.add_shake(clampf(sd["h"] * 0.08, 0.1, 2.0))
		Sfx.play("poof" if sd["h"] < 3.0 else "boom", pos, clampf(1.6 - sd["h"] * 0.04, 0.5, 1.6))
		for i in count:
			var s = Summon.new()
			s.contract = id
			s.tier = tier
			s.def = sd
			s.owner_f = c
			s.team = c.team
			s.scale_m = 1.0 + clampf(mastery(id) / 600.0, 0.0, 0.15)
			tree.current_scene.add_child(s)
			var off = Vector3.ZERO if count == 1 else Vector3(cos(i * TAU / count), 0, sin(i * TAU / count)) * 1.6
			s.global_position = pos + off
			s.facing = c.facing
			if i == 0:
				s.say(sd["lines"].pick_random(), 3.0)))


## Avuç yere vurur: çatlak, toz, yerden kalkan halka, hafif sarsıntı (çağrı büyüdükçe güçlenir)
static func _slam(c: Node3D, palm: Vector3, col: Color, h: float) -> void:
	var k = clampf(0.6 + h * 0.08, 0.6, 2.5)
	FX.impact(palm + Vector3.UP * 0.1, col.lightened(0.3), 0.8 * k)
	FX.ring(palm + Vector3.UP * 0.06, Color(0.08, 0.06, 0.05), 3.0 * k, 0.4)
	FX.ring(palm + Vector3.UP * 0.08, col, 1.8 * k, 0.3)
	FX.dust(palm, 0.9 * k)
	VFX.cracks(palm, 1.6 * k, Color(0.1, 0.07, 0.05, 0.9), 2.5)
	Sfx.play("earth", palm, 1.3, 0.6)
	if c == Game.player and Game.world:
		Game.world.env.add_shake(0.25 + h * 0.02)


## Yere yayılan mürekkep çağırma çemberi (avuçtan yayılan çizgiler + yazılar)
static func _circle(c: Node3D, pos: Vector3, r: float, col: Color) -> void:
	var mi = MeshInstance3D.new()
	var q = QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q
	var m = ShaderMaterial.new()
	m.shader = load("res://shaders/summon_circle.gdshader")
	m.set_shader_parameter("col", Color(0.05, 0.04, 0.06))
	m.set_shader_parameter("glow", col)
	m.set_shader_parameter("seed", randf() * 100.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.get_tree().current_scene.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.06
	var tw = mi.create_tween()
	tw.tween_method(func(x): m.set_shader_parameter("grow", x), 0.0, 1.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(1.6)
	tw.tween_method(func(x): m.set_shader_parameter("fade", x), 0.0, 1.0, 0.8)
	tw.tween_callback(mi.queue_free)


# ------------------------------------------------------------------ gizli yerler: sözleşme + sennin eğitimi
static func realm_interact(it: Dictionary) -> void:
	var id = String(it.get("contract", "kurbağa"))
	var d: Dictionary = DEFS[id]
	var pr = p()
	ensure()
	var opts = []
	if not signed(id):
		opts.append({"label": "$beasts_sign_contract_scroll_blood$", "cb": func():
			if int(pr["level"]) < 6:
				Hud.dialog(d["elder"], "$beasts_youre_still_too_young_come$", [])
				return
			_blood_sign(id)})
	else:
		var c: Dictionary = pr["contracts"][id]
		if d["sage"] and not c.get("sage", false):
			opts.append({"label": Lang.f("beasts_sage_training_gather_natural_energy", {"sage_trials": int(c.get("sage_trials", 0))}), "cb": func():
				if int(pr["level"]) < 16:
					Hud.dialog(d["elder"], "$beasts_body_cant_bear_natural_energy$", [])
					return
				if Game.player and Game.player.combat and Game.player.combat.modes:
					Game.player.combat.modes.start_sage_training(id)})
		if c.get("sage", false):
			opts.append({"label": "$beasts_learn_sage_arts$", "cb": func(): _teach_sage_arts(id)})
			opts.append_array(LazyFx.g("SageOgret").bilge_opts(id))
		opts.append({"label": "$beasts_make_this_active_contract$", "cb": func():
			pr["summon"] = id
			Hud.msg(Lang.f("beasts_active_contract", {"who": Lang.who(d)}), d["color"])})
	if pr.has("realm_return"):
		opts.append({"label": "$beasts_return_by_reverse_summoning$", "cb": func(): return_from_realm()})
	Hud.dialog(d["elder"], d["intro"] if not signed(id) else Lang.f("beasts_welcome_back_mastery", {"mastery": int(ust())}), opts)


static func _blood_sign(id: String) -> void:
	var pl = Game.player
	if pl:
		pl.model.play("interact", 0.1, 1.0, true)
		FX.burst(pl.global_position + Vector3.UP * 1.0 + pl.face_dir() * 0.4, {"amount": 6, "life": 0.5, "add": false, "size": 0.12, "vmin": 0.5, "vmax": 1.5,
			"gravity": Vector3(0, -9, 0), "colors": [Color(0.75, 0.05, 0.05, 1), Color(0.5, 0.0, 0.0, 0)]})
	# köy ustalarının sözleşmelerinde bilge yok ("elder" alanı yalnız dağlı sözleşmelerde): imzada çöküyordu, para gidip sözleşme imzalanmıyordu
	Hud.dialog(String(DEFS[id].get("elder", "$beasts_contract_master$")), "$beasts_bite_thumb_write_name_blood$", [])
	Contracts.sign(id)   # (çıplak "sign(id)" Godot'nun matematik fonksiyonuna gidiyordu: hiçbir sözleşme imzalanmıyordu)


## Köy ustasının istediği bedel: devi olan sözleşme 30 bin, olmayan 20 bin; her ek hayvan 5 bin (kaçak ustada yarı fazlası)
static func sign_price(id: String) -> int:
	var t: Dictionary = DEFS[id]["tiers"]
	return (30000 if t.has(2) else 20000) + 5000 * (t.size() - 1)


## Köy sözleşme ustaları: dağsız sözleşmeler (şahin, ninken, maymun, karga, semender, kaplumbağa, gelincik, kedi, örümcek)
static func keeper_interact(it: Dictionary) -> void:
	var vid = String(it.get("village", "konoha"))
	var pr = p()
	ensure()
	var opts = []
	var rogue = vid == "*rogue"
	for id in DEFS:
		var d: Dictionary = DEFS[id]
		if d["realm"] != "" or (d.get("keeper", "") != vid and not (rogue and d.get("keeper", "") != "")):
			continue
		if signed(id):
			opts.append({"label": Lang.f("beasts_signed_make_active", {"who": Lang.who(d)}), "cb": func():
				pr["summon"] = id
				Hud.msg(Lang.f("beasts_active_contract", {"who": Lang.who(d)}), d["color"])
				teach_contract_arts(id)})
		else:
			var price: int = sign_price(id) * (3 if rogue else 2) / 2
			opts.append({"label": "%s — %d Ryō, %s" % [d["name"], price, "$beasts_chunin_or_rogue_rank$" if rogue else "Chūnin"], "tip": d["intro"], "cb": func():
				if Gear.eff_rank(pr) < 2:
					Hud.msg("$beasts_must_be_chunin_for_this$", Color(1, 0.6, 0.4))
				elif int(pr["ryo"]) < price:
					Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
				else:
					Progress.add_ryo(-price)
					_blood_sign(id)})
	if opts.is_empty():
		# bu köyde sözleşme yok: hangi sözleşme hangi köyde (gidip bulmak için)
		var where = []
		for id in DEFS:
			var kv = String(DEFS[id].get("keeper", ""))
			if kv != "" and DEFS[id]["realm"] == "":
				where.append("%s — %s" % [DEFS[id]["name"], String(Game.village(kv).get("name", kv))])
		Hud.dialog("$beasts_contract_master$", "$beasts_this_village_has_no_contract$" + "\n".join(where), [])
		return
	Hud.dialog("$beasts_rogue_contract_master$" if rogue else "$beasts_contract_master$", ("$beasts_villages_masters_wont_talk_but$" if rogue else "$beasts_ninja_who_wants_blood_bond$"), opts)


static func _teach_sage_arts(id: String) -> void:
	var pr = p()
	var n = 0
	for jid in Data.jutsu:
		var j: Dictionary = Data.jutsu[jid]
		if String(j.get("learn", "")) == "sage:any" and not jid in pr["learned"] and int(pr["level"]) >= int(j.get("level", 1)):
			if _sage_art_for(jid) in ["", id] and not String(j.get("need", "")).begins_with("rikudo"):
				Progress.learn(jid, false)
				n += 1
	n += teach_contract_arts(id)
	Hud.dialog(DEFS[id]["elder"], (Lang.f("beasts_learned_sage_arts", {"n": n})) if n > 0 else "$beasts_theres_nothing_new_i_can$", [])


## Sözleşmeye bağlı ortak teknikler (need "contract:<id>", ör. kurbağa yağı alevleri): sözleşme imzalanınca ve
## bilgeye her gidişte, seviye ve element şartı tutanlar öğretilir. Dönen: öğrenilen sayısı
static func teach_contract_arts(id: String) -> int:
	var pr = p()
	var n = 0
	for jid in Data.jutsu:
		var j = Data.jutsu[jid]
		if not j is Dictionary or String(j.get("need", "")) != "contract:" + id or jid in pr["learned"]:
			continue
		if int(pr["level"]) < int(j.get("level", 1)) or Progress.element_block(jid) != "":
			continue
		Progress.learn(jid, false)
		Hud.msg(Lang.f("beasts_taught", {"elder": String(DEFS[id].get("elder", "$beasts_contract_master$")), "who": String(j.get("name", jid))}), DEFS[id]["color"])
		n += 1
	return n


## Bu sennin sanatı sana açık mı: sanatın sözleşmesiyle sennin olmuşsan (Altı Yol teknikleri için Altı Yol gücü gerekir).
## 2026-12-29 Discord: şelalede sennin olan oyuncu yılan ve Altı Yol teknikleri dahil hepsini bir anda öğreniyordu
static func sage_art_ok(jid: String) -> bool:
	var ait := _sage_art_for(jid)
	if ait == "_rikudo" or String(Data.jutsu.get(jid, {}).get("need", "")).begins_with("rikudo"):
		return LazyFx.g("Modes").rikudo_ok()
	if ait == "":
		return true
	for src in ["contracts", "sage_free"]:
		var d = p().get(src, {})
		if d is Dictionary and d.get(ait, {}) is Dictionary and (d.get(ait, {}) as Dictionary).get("sage", false):
			return true
	return false


## Sennin sanatlarının hangi sözleşmeye ait olduğu (boş = hepsi)
static func _sage_art_for(jid: String) -> String:
	if jid in ["kawazu_kumite", "kawazu_tataki", "zessenbaku", "zessenzan", "mizuame_teppo", "katon_dai_endan", "senpo_ryosei_no_jutsu", "senpo_gokashin_ensen", "sennin_modo", "senpo_goemon", "gama_no_hiho", "magen_gamarinsho", "oyako_rasengan", "senpo_kawazu_naki"]:
		return "kurbağa"
	if jid in ["daijatsuki", "senpo_muki_tensei", "senpo_hakugeki_no_jutsu", "senpo_daijarai"]:
		return "yılan"
	if jid in ["rikudo_sennin_modo", "rikudo_senjutsu", "gudodama", "gudokasa", "senpo_myojinmon", "senpo_myojinmon_futo", "senpo_ranton_koga", "senpo_inton_raiha"]:
		return "_rikudo"
	return ""


# ------------------------------------------------------------------ ters çağırma
static func reverse_summon(c: Node3D) -> void:
	if not c is Player:
		return
	var id = active()
	if id == "" or DEFS[id]["realm"] == "":
		Hud.msg("$combat_reverse_summoning_requires_contract_with$", Color(1, 0.7, 0.5))
		return
	var rp = ContractRealms.realm_pos(id)
	if rp == Vector3.ZERO:
		return
	var pr = p()
	pr["realm_return"] = [c.global_position.x, c.global_position.y, c.global_position.z]
	FX.smoke_puff(c.global_position + Vector3.UP, 1.4, 24)
	Sfx.play("poof", c.global_position)
	c.respawn(rp + Vector3(0, 0.5, 0))
	Hud.banner(DEFS[id]["realm"], "$combat_reverse_summoning$", DEFS[id]["color"])


static func return_from_realm() -> void:
	var pr = p()
	if not pr.has("realm_return") or Game.player == null:
		return
	var a: Array = pr["realm_return"]
	pr.erase("realm_return")
	FX.smoke_puff(Game.player.global_position + Vector3.UP, 1.4, 24)
	Game.player.respawn(Vector3(a[0], a[1], a[2]))
	Sfx.play("poof", Game.player.global_position)
