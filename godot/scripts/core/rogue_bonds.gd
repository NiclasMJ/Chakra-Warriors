class_name RogueBonds
extends RefCounted
## Kaçak ninjalarla dostluk. Bağ yerine "güven" (Friends kaydındaki bond alanı; arayüzde Güven yazar).
## Tanışma: yendiğin kaçak %25 cana inince pes eder -> Öldür / Teslim et / Bağışla. Bağışlarsan sana borçlu bir kaçak dost olur.
## Etkinlikler: kamp ateşi başında gizli buluşma, yol hanında sake, ortak işler (kervan soygunu, arkadaşını kurtarma, avcıları püskürtme,
## yasak parşömen), ganimet paylaşma, geçmişini anlatması (güvenle açılır).
## Riskler: köy devriyesi seni onunla görürse itibar/suç; üç kez görülürsen Kage ültimatom verir (teslim et ya da sen de kaçaksın).
## Sonlar: kurtuluş (Kage'den af görevi), birlikte kaçış, ihanet (güveni düşük kaçak seni avcılara satar).

const MOTIVES := [
	["$talk_injustice$", "$talk_my_village_pinned_crime_me$", "$talk_real_culprit_still_village_sitting$"],
	["intikam", "$talk_they_sent_my_sibling_mission$", "$talk_i_know_name_commander_who$"],
	["klan", "$talk_they_disbanded_my_clan_as$", "$talk_i_have_keep_technique_my$"],
	["$talk_freedom$", "$talk_i_was_sick_being_villages$", "$talk_sometimes_i_think_about_going$"],
	["$talk_debt$", "$talk_my_family_owed_loan_shark$", "$talk_i_dont_regret_my_family$"],
]
const JOBS := [
	["soygun", "$talk_caravan_heist$", "$talk_daimyos_tax_caravan_passing_through$"],
	["kurtar", "$talk_rescue_friend$", "$talk_old_friend_mine_has_been$"],
	["avci", "$talk_drive_off_hunters$", "$talk_hunter_nin_found_my_trail$"],
	["parsomen", "$talk_forbidden_scroll$", "$talk_theres_old_sealing_scroll_at$"],
]


static func pr() -> Dictionary:
	return Game.profile


## Bu düşman pes edip bağışlanabilir mi (kaçak, görev hedefi/örgüt üyesi/dost değil)
static func spareable(e: Enemy, info: Dictionary) -> bool:
	if not info.get("attacker") is Player or e.team != "enemy" or e.has_meta("yielded"):
		return false
	if e.has_meta("village_guard") or e.has_meta("kage_of") or e.has_meta("host_beast") or not String(e.get_meta("faction", "")) in ["", "rogue", "akatsuki", "bandit"]:   # köy tarafındaki herkes (Discord 2026-12-21: baskında her öldürmede pencere açılıyordu)
		return false   # köyünü savunan ninja pes etmez (2026-11-28: çöküp "pes" eden klan ninjası ölmüyor, köy saldırısı bitmiyordu)
	# dövüşü kazanmakta olan pes etmez: rakibinin canı (oran olarak) kendisininkinden azsa bitirmeye oynar
	var atk: Player = info.get("attacker")
	if atk.hp / maxf(atk.max_hp, 1.0) <= e.hp / maxf(e.max_hp, 1.0):
		return false
	if String(e.arch.get("kind", "")) not in ["rogue", "jinchuriki"] or e.arch.has("boss"):
		return false
	if e.has_meta("rorg") or e.has_meta("spar") or e.has_meta("friend_id") or e.has_meta("teammate") or (e.get_node_or_null("ClanTrait") != null and e.get_node("ClanTrait").duel):   # dostça düello: kendi teslim akışı var
		return false
	return e.has_meta("bingo_id") or not e.has_meta("mission")


## %25 canda pes eder: seçim oyuncunun
static func yield_to(e: Enemy) -> void:
	e.set_meta("yielded", true)
	e.team = "neutral"
	e.target = null
	e.state = "idle"
	e.velocity = Vector3.ZERO
	e.remove_from_group("fighters")
	e.model.play("crouch", 0.2)
	Combat.popup_text(e.global_position + Vector3.UP * 2.4, "$talk_stop_i_give_up$", Color(1, 0.9, 0.6))
	var nm = String(e.display_name).split("  ")[0]
	var opts = [{"label": "$talk_kill$", "cb": func():
		if is_instance_valid(e):
			e.set_physics_process(true)
			e.add_to_group("fighters")
			e.team = "enemy"
			e.hp = 1.0
			e.sub_inv = 0.0
			e.remove_meta("kawa_armed_until")
			# pes edenin infazı kesin vuruştur (Kawarimi / göz okuması / yan adım almaz; 2026-12-13: "Öldür" deyince kaçak 1 canda kalıyor, Mangekyō açılmıyordu)
			e.take_hit({"dmg": 99999.0, "attacker": Game.player, "kind": "heavy", "dir": Game.player.face_dir(), "melee": true, "sure": true})}]
	# kaçaksan köy muhafızına teslim edemezsin (seni de yakalarlar); Bingo ödülü ise kanondaki gibi ödül toplama noktasında bozdurulur (Kakuzu)
	if not (Orgs.is_rogue() and not e.has_meta("bingo_id")):
		opts.append({"label": ("$talk_hand_at_bounty_point_bingo$" if Orgs.is_rogue() else "$talk_turn_bounty$") if e.has_meta("bingo_id") else "$talk_hand_over_guards$", "cb": func():
			if not is_instance_valid(e):
				return
			if e.has_meta("bingo_id"):
				Missions._bingo_killed(e)
			else:
				Progress.add_ryo(100 + int(e.level) * 15)
				Missions._rep(Progress.home(), 5)
				Hud.msg("$talk_rogue_was_handed_over_guards$", Color(0.8, 0.9, 1.0))
			FX.smoke_puff(e.global_position + Vector3.UP, 0.9, 12)
			e.queue_free()})
	opts.append({"label": "$talk_spare$", "cb": func(): if is_instance_valid(e): spare(e)})
	opts.append({"label": "$talk_keep_fighting$", "cb": func(): resume_fight(e)})
	for o in opts:   # bir seçenek seçildi: pencere kapanınca dövüşe dönme (aşağıdaki bekçi) çalışmasın
		var cb: Callable = o["cb"]
		o["cb"] = func():
			if is_instance_valid(e):
				e.set_meta("yield_done", true)
			cb.call()
	Hud.dialog(nm, "$talk_going_kill_me_or_turn$", opts)
	_watch_yield(e)


## Pencere seçimsiz kapandı (Esc / Kapat): kaçak pes etmiş halde sonsuza dek kalmasın, ayağa kalkıp dövüşe döner (2026-12-08 Discord)
static func _watch_yield(e: Enemy) -> void:
	var tree := Game.get_tree()
	while is_instance_valid(e) and not e.has_meta("yield_done"):
		await tree.create_timer(0.4).timeout
		if is_instance_valid(e) and not e.has_meta("yield_done") and not Hud.dialog_open():
			resume_fight(e)
			return


## Dövüşe geri döner: bir kez pes ettiği için bir daha pes etmez (sonuna kadar dövüşür)
static func resume_fight(e: Enemy) -> void:
	if not is_instance_valid(e) or e.dead:
		return
	e.set_meta("yield_done", true)
	e.team = "enemy"
	e.add_to_group("fighters")
	e.set_physics_process(true)
	e.target = Game.player
	e.state = "chase"
	Combat.popup_text(e.global_position + Vector3.UP * 2.4, LazyFx.g("Lang").t("$talk_so_be_end$"), Color(1, 0.6, 0.5))


## Ad değil unvan mı ("Av-Ninjası", "Konohagakure ANBU", "Kumo Chunin"...): kişi adı yerine geçmesin
static func generic_name(nm: String) -> bool:
	nm = Lang.src(nm)
	for w in ["Ninjası", "Ninja", "ANBU", "Muhafız", "Jōnin", "Jonin", "Chunin", "Chūnin", "Genin", "Haydut", "Samuray", "gakure"]:
		if nm.contains(w):
			return true
	return false


## Bağışlandı: sana borçlu bir kaçak dost olur (güven 25'ten başlar)
static func spare(e: Enemy) -> void:
	var fs = Friends.all()
	var id = "f%d" % (int(pr().get("friend_seq", 0)) + 1)
	pr()["friend_seq"] = int(pr().get("friend_seq", 0)) + 1
	var nm = Lang.src(String(e.display_name))   # ad anahtarlı gelebilir: ayıklama Türkçe kaynağından
	if "»" in nm:
		nm = nm.split("» ")[-1]
	nm = Lang.head(nm, " — ").split("  ")[0]
	# unvan değil gerçek ad: "Kaçak Ninja", "Shimura Kaçak Ninja", "Kaçak Ninja Arakawa" → unvan sözcükleri atılır (2026-12-08:
	# "Arakawa Ninja" / "Kojima Shimura Kaçak Ninja" çıkıyordu). Kalan tek sözcük soyadıysa yanına ad, değilse önüne soyadı.
	var words: Array = Array(nm.split(" ", false)).filter(func(w): return not String(w) in ["Kaçak", "Ninja", "Rogue", "Ninjası"])
	nm = " ".join(PackedStringArray(words))
	var given = (ClanWorld.GIVEN_F if String((e.look as Dictionary).get("gender", "m")) == "f" else ClanWorld.GIVEN_M).pick_random()
	if nm == "" or RogueBonds.generic_name(nm):
		nm = "%s %s" % [Missions.BB_FAMILY.pick_random(), given]
	elif not " " in nm:
		nm = ("%s %s" % [nm, given]) if nm in Missions.BB_FAMILY else ("%s %s" % [Missions.BB_FAMILY.pick_random(), nm])
	var lk: Dictionary = (e.look as Dictionary).duplicate() if e.look is Dictionary else {}
	lk.erase("age")
	var lair = Missions._lair_site(e.global_position + Vector3(randf_range(-120, 120), 0, randf_range(-120, 120)))
	var m = MOTIVES.pick_random()
	var lm = Game.to_map(lair)
	fs[id] = {"name": nm, "role": "nurse", "ninja": true, "look": Friends._ser(lk), "bond": 25, "village": String(lk.get("village", "konoha")), "party": false,
		"last_talk": 0.0, "element": String(e.element), "clan": String(e.arch.get("clan", "")), "eye": [0, 0], "rank": clampi(int(e.level / 20), 0, 3),
		"family": [], "status": "kaçak", "log": [], "news": "", "title": "$friends_rogue_ninja_2$", "rogue": true, "motive": m[0], "lair": [lm.x, lm.y],
		"loyalty": randi_range(20, 90)}
	# köyüne bağlı ninja (seni avlayan av-ninjası, köy muhafızı...) bağışlanınca kaçak olmaz: köyünde yaşayan, sana borçlu bir dost olur
	var fac = String(e.get_meta("faction", "rogue"))
	if e.has_meta("hunter_nin") or fac in ["hunter", "konoha", "suna", "kiri", "kumo", "iwa", "ame"]:
		var vil = fac if fac in ["konoha", "suna", "kiri", "kumo", "iwa", "ame"] else String(lk.get("village", "konoha"))
		if String(lk.get("band_style", "")) == "slashed":
			lk["band_style"] = "head"
			fs[id]["look"] = Friends._ser(lk)
		fs[id]["village"] = vil
		fs[id]["status"] = ""
		fs[id]["rogue"] = false
		fs[id]["title"] = Lang.f("friends_ninja", {"who": String(Game.village(vil).get("name", "$misc_village$"))})
		fs[id].erase("motive")
		fs[id].erase("lair")
	if e.has_meta("bingo_id"):
		for be in Missions._bingo()["list"]:
			if int(be["id"]) == int(e.get_meta("bingo_id")):
				be["friend_id"] = id
				be["tracked"] = false
				be["status"] = "spared"   # artık dost: Bingo'dan düşman olarak bir daha doğmaz (eskiden "alive" kalıp yanında ikinci kopyası doğuyordu)
		Missions._bb_spawned.erase(int(e.get_meta("bingo_id")))
	Friends.log_event(fs[id], "$talk_spared_them_when_could_have$")
	Combat.popup_text(e.global_position + Vector3.UP * 2.4, "$talk_i_wont_forget_this$", Color(0.8, 1.0, 0.8))
	if fs[id].get("rogue", false):
		Hud.banner("$talk_rogue_debt$", Lang.f("talk_owes_their_life_their_camp", {"who": Lang.who(fs[id])}), Color(0.75, 0.9, 0.7))
	else:
		Hud.banner("$talk_pardoned$", Lang.f("talk_owes_their_life_they_returned", {"who": Lang.who(fs[id])}), Color(0.75, 0.9, 0.7))
	FX.smoke_puff(e.global_position + Vector3.UP, 0.9, 12)
	e.queue_free()


static func motive_of(f: Dictionary) -> Array:
	for m in MOTIVES:
		if m[0] == String(f.get("motive", "")):
			return m
	return MOTIVES[0]


## Kaçak dostun konuşma seçenekleri (Friends._friend_opts içinden)
static func options(id: String) -> Array:
	var f: Dictionary = Friends.all()[id]
	var b = int(f["bond"])
	var now = Time.get_unix_time_from_system()
	var opts = []
	var kt = Kage.kage_name(Progress.home())
	if now - float(f.get("last_meet", 0.0)) >= 900.0:
		opts.append({"label": "$talk_sit_by_fire_talk$", "cb": func(): campfire(id)})
	if now - float(f.get("last_meal", 0.0)) >= 1200.0:
		opts.append({"label": "$talk_lets_have_sake_at_roadside$", "cb": func(): Friends.begin_activity(id, "sake")})
	if Missions.active().is_empty() and now - float(f.get("last_job", 0.0)) >= 1500.0 and b >= 30:
		opts.append({"label": "$talk_got_job_we_could_do$", "cb": func(): _job_offer(id)})
	if now - float(f.get("last_share", 0.0)) >= 1800.0:
		opts.append({"label": "$talk_share_loot_400_ryo$", "cb": func():
			if int(pr().get("ryo", 0)) < 400:
				Hud.msg("$combat_not_enough_ryo$", Color(1, 0.5, 0.4))
				return
			Progress.add_ryo(-400)
			f["last_share"] = Time.get_unix_time_from_system()
			Friends.add_bond(id, 5)
			Hud.dialog(String(f["name"]), "$talk_when_youre_rogue_money_like$", [])})
	opts.append({"label": "$talk_why_did_run$", "cb": func():
		var m = motive_of(f)
		if b < 40:
			Hud.dialog(String(f["name"]), "$talk_i_dont_trust_enough_tell$", [])
		elif b < 70:
			Hud.dialog(String(f["name"]), String(m[1]), [])
			f["motive_known"] = 1
		else:
			Hud.dialog(String(f["name"]), "%s\n\n%s" % [m[1], m[2]], [])
			f["motive_known"] = 2})
	if not Orgs.is_rogue():
		opts.append_array(pardon_opts(id))
		if b >= 70:
			opts.append({"label": "$talk_lets_run_away_together$", "cb": func():
				Hud.dialog(String(f["name"]), Lang.f("talk_serious_if_slash_headband_theres", {"title": kt}), [
					{"label": "$talk_yes_lets_go_together$", "cb": func():
						Orgs.defect()
						f["party"] = true
						Friends.log_event(f, "$talk_fled_village_with$")
						Hud.banner("$talk_escaping_together$", Lang.f("talk_path_now_one", {"who": Lang.who(f)}), Color(1, 0.6, 0.45))},
					{"label": "$beasts_cancel$", "cb": func(): pass}])})
	return opts


## Kamp ateşi başında oturup konuşma (gerçek sahne: ikiniz de oturursunuz, ateş çatırdar, konuşur)
static func campfire(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	var me = Friends.inst()
	var n: Node = null
	for x in me.get_tree().get_nodes_in_group("talkers"):
		if String(x.get_meta("friend_id", "")) == id:
			n = x
	f["last_meet"] = Time.get_unix_time_from_system()
	var pl = Game.player
	if n and n.model:
		n.wait = 14.0
		n.role = "customer"   # oturur ve arada konuşur (sabit rol; yoksa ayağa kalkıp dolaşıyordu)
		n.eat_mode = true
		n.wander_r = 0.0
		n.model.play("sit", 0.2)
	pl.model.play("sit", 0.2)
	pl.input_locked = 12.0
	var night = Game.world and (Game.world.env.time_of_day < 0.24 or Game.world.env.time_of_day > 0.78)
	var m = motive_of(f)
	var lines = ["$talk_nobody_can_find_us_here$", "$talk_hunter_nin_were_two_hills$"]
	if int(f["bond"]) >= 40:
		lines.append(String(m[1]))
	else:
		lines.append("$talk_i_still_dont_understand_why$")
	lines.append("$talk_arent_stars_beautiful_village_i$" if night else "$talk_when_night_falls_i_have$")
	for i in lines.size():
		var txt = lines[i]
		me.get_tree().create_timer(0.8 + i * 3.0).timeout.connect(Combat.if_alive([n], func():
			if is_instance_valid(n):
				n.say(txt, 3.0)))
	me.get_tree().create_timer(12.5).timeout.connect(func():
		Friends.add_bond(id, 4 + (2 if night else 0))
		Friends.log_event(f, "$talk_talked_by_campfire$")
		if is_instance_valid(pl):
			pl.input_locked = 0.0
		# sen de konuşursun
		Hud.dialog(String(f["name"]), "$talk_what_do_think_why_helping$", [
			{"label": "$talk_everyone_deserves_second_chance$", "cb": func():
				Friends.add_bond(id, 3)
				Hud.dialog(String(f["name"]), "$talk_second_chance_nobody_ever_told$", [])},
			{"label": "$talk_im_rogue_too_this_road$" if Orgs.is_rogue() else "$talk_i_understand_sometimes_i_want$", "cb": func():
				Friends.add_bond(id, 2)
				Hud.dialog(String(f["name"]), "$talk_scratch_our_foreheads_same_can$" if Orgs.is_rogue() else "$talk_running_easy_living_after_run$", [])},
			{"label": "$talk_we_both_made_mistakes_but$" if Orgs.is_rogue() else "$talk_what_did_was_wrong_but$", "cb": func():
				var tough = int(f.get("loyalty", 50)) >= 50
				Friends.add_bond(id, 3 if tough else -2)
				Hud.dialog(String(f["name"]), "$talk_maybe_youre_right_thanks_for$" if tough else "$talk_so_youre_one_them_dont$", [])},
			{"label": "$talk_i_dont_know_yet$", "cb": func(): Hud.dialog(String(f["name"]), "$talk_honest_answer_i_like_that$", [])}]))


static func _job_offer(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	var j = JOBS.pick_random()
	Hud.dialog(String(f["name"]), String(j[2]), [
		{"label": Lang.f("talk_im", {"text": j[1]}), "cb": func(): _job(id, String(j[0]))},
		{"label": "$talk_not_this_time$", "cb": func(): Friends.add_bond(id, -2)}])


## Ortak iş: gerçek görev (kaçak dost takımına katılır, iş yerine gidilir)
static func _job(id: String, kind: String) -> void:
	var f: Dictionary = Friends.all()[id]
	f["last_job"] = Time.get_unix_time_from_system()
	var lv = int(pr().get("level", 1))
	var near = Missions._spot(Progress.home(), 500, 1200)
	var hunters = ["kiri", "kumo", "iwa", "suna"].pick_random()
	var base = {"rank": "B", "village": Progress.home(), "giver": String(f["name"]), "hook": "RogueBonds.job_done", "rogue_job": kind, "fid": id}
	var m = {}
	match kind:
		"soygun":
			m = {"title": "$akatsuki_caravan_heist$", "brief": Lang.f("talk_youll_rob_daimyos_tax_caravan", {"who": Lang.who(f)}),
				"steps": [{"kind": "kill", "at": near, "enemy": "samurai", "ename": "$talk_caravan_guard$", "n": 3, "text": "$talk_neutralize_caravan_guards$"}]}
		"kurtar":
			m = {"title": "$talk_friend_chains$", "brief": Lang.f("talk_old_friend_held_prisoner_at", {"who": Lang.who(f)}),
				"steps": [{"kind": "kill", "at": near, "enemy": hunters, "ename": "$talk_checkpoint_guard$", "n": 3, "camp": true,
					"hostage": {"id": "rehine", "name": "$missions_captive_rogue$", "kind": "hostage"}, "text": "$talk_defeat_checkpoint_guards_free_prisoner$"}]}
		"avci":
			m = {"title": "$talk_night_hunt$", "brief": Lang.f("talk_hunter_nin_have_found_trail", {"who": Lang.who(f)}),
				"steps": [{"kind": "kill", "at": near, "enemy": hunters, "ename": "$talk_hunter_nin$", "n": Combat.foe_count(3), "text": "$talk_drive_off_hunter_nin$"}]}
		"parsomen":
			m = {"title": "Yasak Parşömen", "brief": "$talk_take_sealing_scroll_from_checkpoint$",
				"steps": [{"kind": "goto", "at": Missions._near_spot(near, 70, 90), "r": 10.0, "name": "$talk_near_checkpoint$", "night": true, "text": "$talk_go_near_checkpoint_at_night$"},
					{"kind": "stealth", "at": near, "enemy": hunters, "ename": "$combat_sentry$", "n": 3, "goal": "$talk_sealing_scroll$", "text": "$talk_take_scroll_without_being_noticed$"}]}
	m.merge(base)
	f["party"] = true
	Missions.accept(m)
	Hud.msg(Lang.f("talk_coming_with", {"who": Lang.who(f)}), Color(0.75, 0.9, 0.7))


func job_done(m: Dictionary, ok: bool) -> void:
	var id = String(m.get("fid", ""))
	if not Friends.all().has(id):
		return
	var f: Dictionary = Friends.all()[id]
	f["party"] = false
	if not ok:
		Friends.add_bond(id, -6)
		return
	var lv = int(pr().get("level", 1))
	match String(m.get("rogue_job", "")):
		"soygun":
			Progress.add_ryo(500 + lv * 25)
			Crime.commit(25, "$talk_caravan_heist$", Game.player.global_position)
		"kurtar":
			Crime.commit(20, "$talk_prisoner_breakout$", Game.player.global_position)
		"parsomen":
			Progress.add_xp(120 + lv * 15)
			Crime.commit(12, "$talk_scroll_theft$", Game.player.global_position)
		"avci":
			Missions._rep(Progress.home(), -5)
	Friends.add_bond(id, 10)
	Friends.log_event(f, Lang.f("talk_did_job_together", {"title": m.get("title", "")}))
	Hud.dialog(String(f["name"]), "$talk_working_with_feels_safe_i$", [])


## Af seçeneği. Kage isen karar senin: güvenen kaçağı (30+) oracıkta affedersin. Değilsen Kage'nin şartı var (güven 85, af görevi).
static func pardon_opts(id: String) -> Array:
	var b := int(Friends.all()[id].get("bond", 0))
	if Orgs.is_rogue():
		return []
	if Kage.is_kage():
		if b < 30:
			return []
		return [{"label": LazyFx.g("Lang").t("$talk_pardon_come_home_kages_pardon$"), "cb": func():
			_pardon(id)
			Hud.dialog(String(Friends.all()[id]["name"]), Lang.tf("talk_wasnt_expecting_ill_wear_headband_again", {"kage": Progress.kage_title(Progress.home())}), [])}]
	if b < 85:
		return []
	return [{"label": "$talk_persuade_them_return_village_pardon$", "cb": func(): _pardon_offer(id)}]


## Kurtuluş: Kage af görevi (eski çetesini birlikte dağıtırsanız köye döner)
static func _pardon_offer(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	var kt = Kage.kage_name(Progress.home())
	Hud.dialog(String(f["name"]), "$talk_should_i_go_back_do$", [
		{"label": Lang.f("talk_ill_talk_trust_me", {"title": kt}), "cb": func():
			var camp = Missions._spot(Progress.home(), 400, 900)
			Missions.accept({"title": Lang.f("talk_pardon", {"who": Lang.who(f)}), "rank": "A", "village": Progress.home(), "giver": kt, "hook": "RogueBonds.pardon_done", "fid": id,
				"brief": Lang.f("talk_set_condition_will_be_pardoned", {"title": kt, "who": Lang.who(f)}),
				"steps": [{"kind": "kill", "at": camp, "enemy": "rogue", "ename": "$talk_old_gang$", "n": 3, "camp": true, "text": "$talk_break_up_old_gang_together$"}]})
			f["party"] = true},
		{"label": "$talk_later$", "cb": func(): pass}])


func pardon_done(m: Dictionary, ok: bool) -> void:
	var id = String(m.get("fid", ""))
	if ok and Friends.all().has(id):
		_pardon(id)


## Af: dost kaydı, dünyadaki kaydı, kıyafeti ve Bingo Kitabı birlikte temizlenir
static func _pardon(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	f["rogue"] = false
	f["status"] = ""
	if f.get("look_home") is Dictionary and String(f["look_home"].get("band_style", "")) != "slashed":
		f["look"] = f["look_home"]   # kaçmadan önceki köy kıyafeti
	f.erase("look_home")
	if f.get("look") is Dictionary and String(f["look"].get("band_style", "")) == "slashed":
		f["look"]["band_style"] = "head"   # affedildi: yeni bant (çizik bant kaçak sayılıyor)
	f["party"] = false
	f["village"] = Progress.home()
	f["title"] = "$talk_pardoned_ninja$"
	f["waiting"] = false
	f.erase("lair")
	f.erase("home")   # kampı / tanıştığınız yol: artık köyde yaşıyor
	if String(f.get("site", "")).begins_with("hideout_"):
		f.erase("site")
	var wid := String(f.get("wid", ""))
	for be in Missions._bingo()["list"]:
		if String(be.get("status", "")) != "dead" and (String(be.get("friend_id", "")) == id or (wid != "" and String(be.get("person_id", "")) == wid)):
			be["status"] = "pardoned"
			be["tracked"] = false
			for bn in Missions._bb_spawned.get(int(be["id"]), []):
				if is_instance_valid(bn):
					bn.queue_free()   # sahadaki düşman kopyası da kalkar
			Missions._bb_spawned.erase(int(be["id"]))
	WorldDay.friend_sync(f)
	Friends.add_bond(id, 15)
	Friends.log_event(f, "$talk_pardoned_by_kage_returned_village$")
	Hud.banner("$talk_pardoned_title$", Lang.f("talk_ninja_village_again_they_showed", {"who": Lang.who(f)}), Color(0.7, 1.0, 0.75))


## Her saniye (Friends._world_tick): köy yakınında kaçakla görülme, Kage ültimatomu, ihanet
static func tick() -> void:
	if Game.player == null:
		return
	var now = Time.get_unix_time_from_system()
	var pp = Game.player.global_position
	var fl: Dictionary = pr()["flags"]
	var in_vil = Crime._village_at(pp)
	for id in Friends.party_ids():
		var f: Dictionary = Friends.all()[id]
		if not f.get("rogue", false):
			continue
		# köye girmez: kapıda bekler; köye yakın görülürsen devriye fark eder
		if in_vil != "" and not Orgs.is_rogue():
			f["party"] = false
			f["waiting"] = true
			Hud.msg(Lang.f("talk_i_cant_enter_village_ill", {"who": Lang.who(f)}), Color(0.8, 0.8, 0.7), 5.0)
			if now - float(fl.get("rogue_seen_t", 0.0)) > 600.0:
				fl["rogue_seen_t"] = now
				fl["rogue_seen"] = int(fl.get("rogue_seen", 0)) + 1
				Missions._rep(in_vil, -5)
				if Crime.heat() < Crime.OUTLAW_AT - 5:
					fl["crime_heat"] = Crime.heat() + 8
				Hud.msg("$talk_patrol_saw_with_rogue_5$", Color(1, 0.6, 0.45), 5.0)
	# kapıda bekleyen kaçak: köyden çıkınca yine yanına gelir
	if in_vil == "":
		for id in Friends.all():
			var f2: Dictionary = Friends.all()[id]
			if f2.get("waiting", false):
				f2["waiting"] = false
				f2["party"] = true
	# ihanet: güveni düşük kaçak (her ~6 dk bir zar)
	if now - float(fl.get("rogue_life_t", 0.0)) > 360.0:
		fl["rogue_life_t"] = now
		for id in Friends.all():
			var rf0: Dictionary = Friends.all()[id]
			if rf0.get("rogue", false) and String(rf0.get("status", "")) == "kaçak" and int(rf0["bond"]) < 25 and int(rf0.get("loyalty", 50)) < 50 and randf() < 0.12:
				betray(id)
				break
	# Kage ültimatomu: üç kez görüldün
	if int(fl.get("rogue_seen", 0)) >= 3 and in_vil == Progress.home() and Missions.active().is_empty() and not Orgs.is_rogue() and not Game.ui_open:
		var rid = ""
		for id in Friends.all():
			if Friends.all()[id].get("rogue", false) and String(Friends.all()[id].get("status", "")) == "kaçak":
				rid = id
		fl["rogue_seen"] = 0
		if rid != "":
			var rf: Dictionary = Friends.all()[rid]
			var kt = Kage.kage_name(Progress.home())
			Hud.dialog(kt, Lang.f("talk_youve_been_seen_with_many", {"who": Lang.who(rf)}), [
				{"label": "$talk_ill_hand_them_over$", "cb": func():
					rf["status"] = "hapiste"
					rf["party"] = false
					Friends.keep_peak(rf)
					rf["bond"] = -100
					Friends.log_event(rf, "$talk_handed_them_over_kage$")
					Missions._rep(Progress.home(), 20)
					Hud.banner("$talk_handed_over$", Lang.f("talk_was_taken_by_anbu_cant", {"who": Lang.who(rf)}), Color(0.8, 0.8, 0.9))},
				{"label": "$talk_never_flee_village$", "cb": func():
					Orgs.ihanet_sor("$talk_will_branded_traitor_village_become_rogue$", "$talk_yes_flee_village$", func():
						Orgs.defect()
						rf["party"] = true
						Hud.banner("$talk_rogue$", Lang.f("talk_together_with_youre_now_rogue", {"who": Lang.who(rf)}), Color(1, 0.5, 0.4)),
						func(): fl["rogue_seen"] = 3)}])


## İhanet (yaşam olayı): güveni düşük kaçak seni av ninjalarına satar
static func betray(id: String) -> void:
	var f: Dictionary = Friends.all()[id]
	Friends.keep_peak(f)
	f["bond"] = -60
	f["party"] = false
	Friends.log_event(f, "$talk_sold_out_hunter_nin_for$")
	Crime.commit(20, "$talk_aiding_rogue_were_reported$", Game.player.global_position)
	Hud.banner("$friends_betrayal$", Lang.f("talk_sold_location_hunter_nin_theyre", {"who": Lang.who(f)}), Color(1, 0.4, 0.35))
	Friends.inst().ambush(id, ["kiri", "kumo", "iwa"].pick_random(), 3, "$talk_hunter_raid$", false)
