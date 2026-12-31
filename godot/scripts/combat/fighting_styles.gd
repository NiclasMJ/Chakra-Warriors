class_name FightingStyles
extends RefCounted
## Dövüş tarzları: silahsızken düz vuruş kombosu klan/yol/bijūya göre değişir (KeyedCombos anahtar kombosu "style_<id>").
## Oyuncu Ustalık sekmesinde ◀ ▶ ile seçer (profile "fight_style"); düşman/NPC klanının tarzıyla dövüşür (aynı kombo, aynı etkiler).
## Kaynak: "clan:<id>" (o klandan olmak), "path:<id>" (yolda ilerlemek), "jin:<bijū>" (jinchūriki), "eye:<göz>",
## "kg:<doğa>" (klansız kekkei genkai: kan soyu, Jinton usta-çırak, Mokuton hücre nakli — doğa bedende uyanmışsa).

## range: "yakın" / "orta" / "uzak" (animeye göre); stop: düşmanın rakibe yanaştığı mesafe (uzakçı yanaşmaz, oradan atar)
const STYLES := {
	"juken": {"name": "$combat_juken_gentle_fist$", "key": "style_juken", "src": "clan:hyuga", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent$"},
	"akimichi": {"name": "Baika Kenpō — Akimichi", "key": "style_akimichi", "src": "clan:akimichi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light$"},
	"inuzuka": {"name": "$combat_shikyaku_four_legs$", "key": "style_inuzuka", "src": "clan:inuzuka", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_2$"},
	"kaguya": {"name": "$combat_shikotsumyaku_dances_kaguya$", "key": "style_kaguya", "src": "clan:kaguya", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest$"},
	"uchiha": {"name": "Uchiha-ryū — Taijutsu", "key": "style_uchiha", "src": "clan:uchiha", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_pure_taijutsu_no_jutsu_counters$"},
	"hozuki": {"name": "Suika — Hōzuki", "key": "style_hozuki", "src": "clan:hozuki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_2$"},
	"aburame": {"name": "Kikaichū — Aburame", "key": "style_aburame", "src": "clan:aburame", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no$"},
	"jugo": {"name": "Senninka — Jūgo", "key": "style_jugo", "src": "clan:jugo", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_2$"},
	"yuki": {"name": "Hyōton — Yuki", "key": "style_yuki", "src": "clan:yuki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_3$"},
	"sabaku": {"name": "Suna — Sabaku", "key": "style_sabaku", "src": "sand:suna", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts$"},
	"sakin": {"name": "$combat_sakin_gold_dust_rasa$", "key": "style_sakin", "src": "sand:sakin", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light$"},
	"satetsu": {"name": "$combat_satetsu_iron_sand_third_kazekage$", "key": "style_satetsu", "src": "sand:satetsu", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_3$"},
	"uzumaki": {"name": "Kongō Fūsa — Uzumaki", "key": "style_uzumaki", "src": "clan:uzumaki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_3$"},
	"yotsuki": {"name": "Raiton Nintai — Yotsuki", "key": "style_yotsuki", "src": "clan:yotsuki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_4$"},
	"yilan": {"name": "$combat_seneijashu_snake_taijutsu$", "key": "style_yilan", "src": "path:yilan", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_orochimarus_flexible_body_junan_kaizo$"},
	"gama": {"name": "$combat_gama_sennin_toad$", "key": "style_gama", "src": "path:gama", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_2$"},
	"chidori": {"name": "$combat_chidori_lightning_blade$", "key": "style_chidori", "src": "path:chidori", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_4$"},
	"hiraishin": {"name": "$combat_hiraishin_flying_thunder_god$", "key": "style_hiraishin", "src": "path:hiraishin", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_2$"},
	"tip": {"name": "$combat_iryo_ninjutsu_healer$", "key": "style_tip", "src": "path:tip", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_5$"},
	"kakuzu": {"name": "$combat_jiongu_earth_grudge$", "key": "style_kakuzu", "src": "path:kakuzu", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_6$"},
	"jashin": {"name": "$combat_jashin_ritual$", "key": "style_jashin", "src": "path:jashin", "need_item": "uc_tirpan", "range": "$combat_close_mid$", "stop": 3.0,
		"desc": "$combat_hidans_path_three_bladed_scythe$"},
	"hachibi": {"name": "$combat_hachibi_rhythm_ink$", "key": "style_hachibi", "src": "path:hachibi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_5$"},
	"silah": {"name": "$combat_buki_kuchiyose_weapon_master$", "key": "style_silah", "src": "path:silah", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_6$"},
	"jin_shukaku": {"name": "$combat_shukaku_sand_beast$", "key": "style_jin_shukaku", "src": "jin:shukaku", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_7$"},
	"jin_matatabi": {"name": "$combat_matatabi_blue_flame_cat$", "key": "style_jin_matatabi", "src": "jin:matatabi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_4$"},
	"jin_isobu": {"name": "$combat_isobu_coral_mist$", "key": "style_jin_isobu", "src": "jin:isobu", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_2$"},
	"jin_son_goku": {"name": "Son Gokū — Yōton", "key": "style_jin_son_goku", "src": "jin:son_goku", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_8$"},
	"jin_kokuo": {"name": "$combat_kokuo_futton_kicks$", "key": "style_jin_kokuo", "src": "jin:kokuo", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_7$"},
	"jin_saiken": {"name": "$combat_saiken_foam_acid$", "key": "style_jin_saiken", "src": "jin:saiken", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_3$"},
	"jin_chomei": {"name": "$combat_chomei_wings_scale_dust$", "key": "style_jin_chomei", "src": "jin:chomei", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_8$"},
	"jin_gyuki": {"name": "$combat_gyuki_beast_cloak$", "key": "style_jin_gyuki", "src": "jin:gyuki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_9$"},
	"jubi": {"name": "$combat_jubi_no_jinchuriki_ten_tails$", "key": "style_jubi", "src": "jubi:host", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_3$"},
	"jin_kurama": {"name": "$combat_kurama_fox_cloak$", "key": "style_jin_kurama", "src": "jin:kurama", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_5$"},
	"rinnegan": {"name": "Rikudō — Rinnegan", "key": "style_rinnegan", "src": "eye:rinnegan", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_4$"},
	"kagit": {"name": "$combat_shikigami_no_mai_paper$", "key": "style_kagit", "src": "path:kagit", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_9$"},
	"sumi": {"name": "Chōjū Giga — Sumi", "key": "style_sumi", "src": "path:sumi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_10$"},
	"akasuna": {"name": "Kugutsu no Jutsu — Akasuna", "key": "style_akasuna", "src": "path:akasuna", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_5$"},
	"kil": {"name": "$combat_bakuton_geijutsu_explosive_clay$", "key": "style_kil", "src": "path:kil", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_6$"},
	"kapi": {"name": "$combat_goken_eight_gates$", "key": "style_kapi", "src": "path:kapi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_gai_lees_hard_fist_spinning$"},
	"nara": {"name": "Kagemane-ryū — Nara", "key": "style_nara", "src": "clan:nara", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_6$"},
	"hatake": {"name": "Hatake-ryū — Hatake", "key": "style_hatake", "src": "clan:hatake", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_7$"},
	"sarutobi": {"name": "Sarutobi-ryū — Sarutobi", "key": "style_sarutobi", "src": "clan:sarutobi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_7$"},
	"senju": {"name": "Senju-ryū — Senju", "key": "style_senju", "src": "clan:senju", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_10$"},
	"kurosuki": {"name": "Raikō — Kurosuki", "key": "style_kurosuki", "src": "clan:kurosuki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_3$"},
	"iburi": {"name": "Kemuri Kenpō — Iburi", "key": "style_iburi", "src": "clan:iburi", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_8$"},
	"kamizuru": {"name": "Hachi Tsukai — Kamizuru", "key": "style_kamizuru", "src": "clan:kamizuru", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_9$"},
	"kosetsu": {"name": "Yukiashi — Kōsetsu", "key": "style_kosetsu", "src": "clan:kosetsu", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_8$"},
	"hibiki": {"name": "Kyōmei Kenpō — Hibiki", "key": "style_hibiki", "src": "clan:hibiki", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_10$"},
	"amadoku": {"name": "Dokuga — Amadoku", "key": "style_amadoku", "src": "clan:amadoku", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_9$"},
	"yuzen": {"name": "Yunagare — Yūzen", "key": "style_yuzen", "src": "clan:yuzen", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_4$"},
	"kazetsuna": {"name": "Tsunawatari-ryū — Kazetsuna", "key": "style_kazetsuna", "src": "clan:kazetsuna", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest$"},
	# klansız kekkei genkai (kan soyu / usta-çırak / hücre nakli): "kg:<doğa>" — o doğa bedeninde uyanmışsa
	"ranton": {"name": "$combat_ranton_storm_beam$", "key": "style_ranton", "src": "kg:ranton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_10$"},
	"yoton": {"name": "$combat_yoton_lava_lime$", "key": "style_yoton", "src": "kg:yoton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_7$"},
	"bakuton": {"name": "Bakuton — Jiraiken", "key": "style_bakuton", "src": "kg:bakuton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_11$"},
	"shakuton": {"name": "$combat_shakuton_scorching_spheres$", "key": "style_shakuton", "src": "kg:shakuton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_11$"},
	"shoton": {"name": "$combat_shoton_crystal_blade$", "key": "style_shoton", "src": "kg:shoton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_12$"},
	"jinton": {"name": "$combat_jinton_dust_cube$", "key": "style_jinton", "src": "kg:jinton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_11$"},
	"mokuton": {"name": "$combat_mokuton_yamato_style$", "key": "style_mokuton", "src": "kg:mokuton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_5$"},
	"koton": {"name": "$combat_koton_steel_fist$", "key": "style_koton", "src": "kg:koton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_heavy_few_but_crushing_blows_light_5$"},
	"taiton": {"name": "$combat_taiton_typhoon_hand$", "key": "style_taiton", "src": "kg:taiton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_kicker_long_range_spinning_kicks_longest_13$"},
	"meiton": {"name": "$combat_meiton_absorbing_palm$", "key": "style_meiton", "src": "kg:meiton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_counter_few_precise_blows_leave_no_12$"},
	"jinton_swift": {"name": "$combat_jinton_blurred_speed$", "key": "style_jinsoku", "src": "kg:jinton_swift", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_rapid_hands_gets_close_locks_opponent_11$"},
	"deiton": {"name": "$combat_deiton_mud_clay$", "key": "style_deiton", "src": "kg:deiton", "range": "$combat_melee$", "stop": 1.6,
		"desc": "$combat_takedown_works_body_cuts_legs_puts_6$"},
}


## Düşmanın bu tarzla yanaştığı mesafe (uzakçı yaklaşmaz)
static func stop_dist(key: String) -> float:
	for id in STYLES:
		if String(STYLES[id]["key"]) == key:
			return float(STYLES[id].get("stop", 1.6))
	return 1.6


static func is_ranged(key: String) -> bool:
	return stop_dist(key) >= 4.0


static func _has_src(p: Dictionary, src: String) -> bool:
	if src.begins_with("clan:"):
		# göz tarzı: nakledilmiş Byakugan Jūken'i, Sharingan Uchiha tarzını açar (klandan olmasan da — Kakashi gibi)
		if src == "clan:hyuga" and Progress.has_eye("byakugan"):
			return true
		if src == "clan:uchiha" and Progress.has_eye("sharingan"):
			return true
		if src == "clan:senju" and Eyes.has_senju_dna(p):   # nakledilmiş Senju hücresi (Yamato/Danzō/Madara) Senju tarzını açar
			return true
		return String(p.get("clan", "none")) == src.substr(5)
	if src.begins_with("sand:"):   # Kazekage ailesi: üç kum soyunun her biri kendi tarzı (oyuncu yaratıcıda soy seçer)
		var ln := String(p.get("sand_line", "suna"))
		if ln == "":
			ln = "suna"
		return String(p.get("clan", "none")) == "sabaku" and ln == src.substr(5)
	if src.begins_with("path:"):   # yolda olmak (LegendPaths durum 4 = JOINED)
		var pd = (p.get("paths", {}) as Dictionary).get(src.substr(5), {}) if p.get("paths") is Dictionary else {}
		return pd is Dictionary and int(pd.get("s", 0)) >= 4
	if src == "jubi:host":   # On Kuyruk'u bedenine çekmiş olmak
		return bool(p.get("jubi_jinchuriki", false))
	if src.begins_with("jin:"):
		return TailedBeasts.player_jinchuriki() == src.substr(4)
	if src.begins_with("eye:"):   # göz tarzı: o göze sahip olmak (Rinnegan — tek göz de yeter)
		return Progress.has_eye(src.substr(4))
	if src.begins_with("kg:"):   # kan soyu / usta-çırak (Jinton) / hücre nakli (Mokuton): doğa bedeninde uyanmış olmalı
		var n = src.substr(3)
		if n in p.get("natures", []) or n in p.get("elements", []):
			return true
		return n == "mokuton" and bool((p.get("flags", {}) as Dictionary).get("senju_cells", false))   # Kök laboratuvarı nakli (Yamato)
	return false


## Klan ve kan soyu tarzı doğuştan gelmez: beden o tekniği taşıyacak güce erince uyanır (Güç 10). Yol / bijū / göz tarzları
## kendi şartıyla açılır (yola girmek, canavarı taşımak, göze sahip olmak). Düşmanlar için de aynı (enemy.gd).
const WAKE_POWER := 10


static func wakes(src: String, level: int) -> bool:
	return level >= WAKE_POWER or not (src.begins_with("clan:") or src.begins_with("kg:") or src.begins_with("sand:"))


## Oyuncunun seçebileceği tarzlar ("" = temel taijutsu her zaman ilk)
static func available(p: Dictionary) -> Array:
	var out = [""]
	for id in STYLES:
		var src0 := String(STYLES[id]["src"])
		if src0.begins_with("jin:") or src0 == "jubi:host":
			continue   # canavar tarzı seçilmez: yalnız dönüşüm (pelerin / chakra modu) açıkken kendiliğinden gelir (Modes.player_style) — 2026-12-08 kullanıcı
		if _has_src(p, String(STYLES[id]["src"])) and wakes(String(STYLES[id]["src"]), int(p.get("level", 1))):
			if STYLES[id].has("need_item") and not String(STYLES[id]["need_item"]) in Gear.owned_ids(p):
				continue   # kanon silahı olmadan bu tarz olmaz (Jashin = üç bıçaklı tırpan)
			out.append(id)
	return out


static func name_of(id: String) -> String:
	return "$combat_basic_taijutsu$" if id == "" else String(STYLES.get(id, {}).get("name", id))


## Güç eşiği aşıldığı an: tarz uyanır ve haber verilir (Progress seviye artışında çağırır)
static func on_power(p: Dictionary, old_lv: int, new_lv: int) -> void:
	if old_lv >= WAKE_POWER or new_lv < WAKE_POWER:
		return
	for id in STYLES:
		var src = String(STYLES[id]["src"])
		if (src.begins_with("clan:") or src.begins_with("kg:") or src.begins_with("sand:")) and _has_src(p, src):
			Hud.banner("$combat_fighting_style_awakened$", Lang.f("combat_can_choose_from_ninja_menu", {"styles": Lang.who(STYLES[id])}), Color(1.0, 0.82, 0.45))
			if String(p.get("fight_style", "")) == "":
				p["fight_style"] = id   # ilk uyanan tarz kendiliğinden kuşanılır


## Oyuncunun düz vuruş kombo anahtarı (silahsızken); seçili tarz artık uygun değilse temel
static func player_key(p: Dictionary) -> String:
	var sel = String(p.get("fight_style", ""))
	if sel == "" or not STYLES.has(sel) or not sel in available(p):
		return ""
	return String(STYLES[sel]["key"])


## NPC/düşman: klanının tarzı (oyuncuyla aynı kombo)
static func npc_key(clan: String, jutsu: Array = []) -> String:
	if clan == "sabaku":   # Kazekage ailesi NPC'si: bildiği tekniklerin soyu (kum / altın / demir) kendi tarzını verir
		var line: String = load("res://scripts/combat/style_kazekage.gd").line_of_jutsu(jutsu)
		return {"suna": "style_sabaku", "sakin": "style_sakin", "satetsu": "style_satetsu"}.get(line, "style_sabaku")
	for id in STYLES:
		if String(STYLES[id]["src"]) == "clan:" + clan:
			return String(STYLES[id]["key"])
	return ""


## NPC/düşman: klanı tarz vermiyorsa kekkei genkai doğasının tarzı (Ranton/Yōton/Bakuton/Shakuton/Shōton/Jinton/Mokuton) —
## oyuncu soyla aynı kombo. Doğa: düşmanın elementi ya da bildiği jutsulardan biri o doğadansa.
static func npc_kg_key(element: String, jutsu: Array = []) -> String:
	var nats = [element]
	for jid in jutsu:
		var jv = Data.jutsu.get(String(jid), {})
		if jv is Dictionary:
			nats.append(String(jv.get("element", "")))
	for n in nats:
		if n != "" and STYLES.has(n) and String(STYLES[n]["src"]) == "kg:" + n:
			return String(STYLES[n]["key"])
	return ""
