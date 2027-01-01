class_name Talk
extends RefCounted
## Tanıdıklarla konuşma: kim olduğuna (eş, sevgili, çocuğun, öğrencin, hocan, takım arkadaşın, dost, tanıdık) ve
## gerçek duruma (yaran, rütben, kilon, ağaran saçın, görevlerin, köy haberi, onun işi ve ailesi) göre söz.
## Anne / baba / kardeş: KinTalk. Kaçak dost: Friends.ROGUE_*. Buradaki sözler onların dışında kalan herkes için.


static func pr() -> Dictionary:
	return Game.profile


## İlişki anahtarı
static var _gp := false   # son konuşulan torunun mu (hitap: Dede / Nine)

static func rel(f: Dictionary) -> String:
	_gp = int(f.get("gen", 0)) >= 2
	if _gp:
		return "cocuk"
	var kk = KinTalk.key(f)
	if kk != "":
		return kk
	match String(f.get("romance", "")):
		"eş":
			return "es"
		"sevgili":
			return "sevgili"
		"flört":
			return "flort"
	if f.get("child", false):
		return "cocuk"
	if f.get("pupil", false):
		return "ogrenci"
	if String(f.get("squad_key", "")) == "sensei":
		return "hoca"
	if String(f.get("squad_key", "")) != "":
		return "takim"
	var b = int(f.get("bond", 0))
	return "dost" if b >= 60 else "arkadas" if b >= 20 else "tanidik"


static func _parent_word() -> String:
	if _gp:
		return "$talk_grandma$" if Friends.player_gender() == "f" else "$talk_grandpa$"
	return "$family_mom$" if Friends.player_gender() == "f" else "$family_dad$"


const HELLO := {
	"es": ["$talk_welcome_dear_seeing_face_makes$", "$talk_youre_here_i_brewed_tea$", "$talk_i_recognized_footsteps_at_door$",
		"$talk_crossed_my_mind_today_for$", "$talk_every_time_come_back_from$", "$talk_come_here_villages_troubles_can$"],
	"sevgili": ["$talk_i_was_just_thinking_about$", "$talk_came_dont_smile_like_that$", "$talk_i_mumbled_name_three_times$",
		"$talk_i_still_get_flustered_when$", "$talk_free_tonight_sunset_lovely_from$"],
	"flort": ["$talk_ah_this_coincidence_or_were$", "$talk_we_meet_again_village_small$", "$talk_i_tied_my_hair_differently$",
		"$talk_time_flies_when_i_talk$"],
	"cocuk": ["$talk_p_we_walked_water_with$", "$talk_p_my_teacher_asks_about$", "$talk_did_see_my_name_mission$",
		"$talk_if_youd_been_home_id$", "$talk_p_were_ever_scared_missions$"],
	"ogrenci": ["$talk_sensei_i_did_move_gave$", "$talk_sensei_there_lesson_today_i$", "$talk_sensei_others_team_think_youre$",
		"$talk_sensei_one_day_ill_be$"],
	"hoca": ["$talk_postures_off_again_went_bed$", "$talk_came_good_ninja_never_forgets$", "$talk_first_day_i_saw_were$",
		"$talk_no_lesson_today_but_teacher$"],
	"takim": ["$talk_our_team_feels_incomplete_without$", "$talk_ooh_captains_here_there_mission$", "$talk_that_move_yours_last_mission$",
		"$talk_senseis_bad_mood_today_just$"],
	"dost": ["$talk_youre_sight_for_sore_eyes$", "$talk_just_time_i_had_something$", "$talk_come_sit_here_even_silence$",
		"$talk_i_saved_our_seats_at$", "$talk_if_they_asked_me_who$"],
	"arkadas": ["$talk_ooh_hows_going$", "$talk_hi_heading_training_ground_im$", "$talk_glad_i_ran_into_lets$",
		"$talk_perfect_training_weather_today_what$", "$talk_i_found_nice_dango_shop$"],
	"tanidik": ["$talk_ah_must_be_right_hello$", "$talk_hi_i_see_around_here$", "$talk_good_day_back_from_mission$", "$talk_hello_i_havent_forgotten_name$"],
}
## Yaşlı tanıdık (60+): aynı ilişki, yaşının sesiyle
const ELDER := ["$talk_my_child_my_knees_announce$", "$talk_come_come_at_my_age$",
	"$talk_generation_runs_we_used_walk$", "$talk_ive_seen_three_kage_this$"]
## İşinin başındayken
const JOB := {"nöbet": ["$talk_im_watch_cant_talk_long$", "$talk_forty_people_came_through_gate$"],
	"antrenman": ["$talk_wait_let_me_catch_my$", "$talk_just_time_i_was_about$"],
	"görev": ["$talk_i_just_got_back_im$", "$talk_i_havent_written_mission_report$"]}

## Durum sözleri: {ilişki ya da "*": [sözler]}
const REMARK := {
	"hurt": {"*": ["$talk_wait_youre_bleeding_go_hospital$", "$talk_what_happened_can_barely_stand$"],
		"anne": ["$talk_my_child_look_at_sit$"], "baba": ["$talk_wound_deep_go_hospital_stubbornness$"],
		"es": ["$talk_dear_youre_covered_blood_sit$"], "cocuk": ["$talk_p_youre_hurt_should_i$"], "ogrenci": ["$talk_sensei_arm_should_i_call$"]},
	"rank": {"*": ["$talk_youve_been_promoted_congratulations_whole$", "$talk_new_rank_suits_do_i$"],
		"baba": ["$talk_youve_been_promoted_well_done$"], "anne": ["$talk_i_heard_were_promoted_im$"],
		"es": ["$talk_congratulations_new_rank_dear_im$"], "hoca": ["$talk_youve_been_promoted_when_student$"],
		"kucuk": ["$talk_youve_been_promoted_i_told$"], "cocuk": ["$talk_p_youve_been_promoted_i$"],
		"ogrenci": ["$talk_sensei_youve_been_promoted_now$"], "buyuk": ["$talk_youve_been_promoted_youre_moving$"]},
	"wed": {"*": ["$talk_they_say_got_married_congratulations$"], "anne": ["$talk_got_married_bird_flew_from$"], "baba": ["$talk_got_married_keeping_home_together$"]},
	"grey": {"*": ["$talk_hairs_gone_grey_time_has$", "$talk_temples_have_gone_grey_suits$"],
		"kucuk": ["$talk_hair_turned_white_did_get$"], "es": ["$talk_theres_more_grey_hair_ive$"],
		"anne": ["$talk_hairs_going_grey_my_child$"], "cocuk": ["$talk_p_hair_has_turned_white$"]},
	"fat_up": {"*": ["$talk_cheeks_have_filled_out_visiting$", "$talk_looks_like_belts_moved_notch$"],
		"anne": ["$talk_youve_put_weight_good_theres$"], "es": ["$talk_my_cooking_agrees_with_belts$"], "baba": ["$talk_youve_got_belly_now_ninjas$"],
		"buyuk": ["$talk_ooh_belly_my_mom_must$"], "kucuk": ["$talk_tummy_got_bigger_there_ramen$"]},
	"fat_down": {"*": ["$talk_youve_lost_weight_face_looks$", "$talk_youve_gotten_thin_missions_have$"],
		"anne": ["$talk_youre_skin_bones_sit_down$"], "es": ["$talk_youve_lost_weight_dear_what$"]},
	"mus_up": {"*": ["$talk_shoulders_have_broadened_clearly_havent$", "$talk_arms_have_gotten_thicker_im$"],
		"baba": ["$talk_arms_have_thickened_strength_good$"], "anne": ["$talk_shoulders_look_like_fathers_when$"],
		"es": ["$talk_arms_have_gotten_thicker_im_2$"], "ogrenci": ["$talk_sensei_arms_like_logs_will$"]},
	"missions": {"*": ["$talk_names_mission_board_lot_lately$", "$talk_i_heard_about_recent_missions$"],
		"anne": ["$talk_i_saw_name_board_again$"], "baba": ["$talk_i_hear_about_missions_count$"], "hoca": ["$talk_word_missions_reaches_me_do$"]},
	"gap": {"*": ["$talk_i_havent_seen_ages_i$", "$talk_i_almost_forgot_face_where$"],
		"anne": ["$talk_where_have_been_every_sound$"], "baba": ["$talk_its_been_long_time_mother$"],
		"es": ["$talk_finally_came_absence_makes_lot$"], "kucuk": ["$talk_were_gone_so_long_i$"]},
	"night": {"*": ["$talk_still_up_at_this_hour$", "$talk_where_going_this_late_streets$"],
		"anne": ["$talk_what_doing_out_at_this$"], "es": ["$talk_its_night_youre_still_out$"]},
}

const LABEL := {
	"es": {"antrenman": "$talk_tell_them_about_day_missions$", "aile": "$talk_talk_about_home_future$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_share_village_news$", "övgü": "$talk_compliment_them$"},
	"sevgili": {"antrenman": "$talk_tell_them_about_day_missions$", "aile": "$talk_talk_about_future$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_share_village_news$", "övgü": "$talk_compliment_them$"},
	"cocuk": {"antrenman": "$talk_ask_about_their_training$", "aile": "$talk_talk_about_home_yourself$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_ask_about_their_team_friends$", "övgü": "$talk_tell_them_youre_proud_them$"},
	"ogrenci": {"antrenman": "$talk_point_out_their_mistakes$", "aile": "$friends_ask_about_their_family$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_ask_about_their_team$", "övgü": "$friends_praise_them$"},
	"hoca": {"antrenman": "$talk_ask_about_my_technique_where$", "aile": "$talk_ask_about_their_youth$", "şaka": "$talk_tease_them$", "dedikodu": "$talk_share_village_news$", "övgü": "$talk_tell_them_youre_grateful$"},
}

## Konu sözleri: {ilişki: {konu: [[söz, [[üslup, cevap], ...]], ...]}}; "*" = dost / arkadaş / tanıdık
const TALK := {
	"*": {
		"antrenman": [
			["$talk_lately_ive_been_obsessed_with$",
				[["destek", "$talk_not_at_all_youll_make$"], ["$friends_honest$", "$talk_id_strengthen_basics_first$"], ["şaka", "$talk_that_only_thing_mind_not$"]]],
			["$talk_yesterday_i_fell_halfway_up$",
				[["şaka", "$talk_was_fall_at_least_graceful$"], ["destek", "$talk_everyone_falls_what_matters_climbing$"], ["dinle", "$talk_what_happened_next$"]]],
			["$talk_im_working_el_these_days$",
				[["$friends_honest$", "$talk_mistake_isnt_seals_its_breathing$"], ["destek", "$talk_youre_close_scattering_good_sign$"], ["dinle", "$talk_show_me_let_me_take$"]]],
			["$talk_i_watched_other_day_youve$",
				[["destek", "$talk_sure_lets_meet_at_training$"], ["şaka", "$talk_lessons_arent_free_though_one$"], ["$friends_honest$", "$talk_i_havent_fully_got_down$"]]]],
		"aile": [
			["%FAM1", [["dinle", "$friends_go_im_listening$"], ["destek", "$talk_youre_already_doing_best$"], ["$friends_honest$", "$talk_maybe_should_spend_bit_more$"]]],
			["%FAM2", [["dinle", "$talk_what_were_they_like_tell$"], ["destek", "$talk_theyd_be_proud$"], ["şaka", "$talk_so_thats_where_got_stubbornness$"]]],
			["$talk_hows_family_i_always_talk$",
				[["dinle", "$talk_finish_first_then_me$"], ["$friends_honest$", "$talk_not_much_tell_ordinary_home$"], ["şaka", "$talk_mine_kunai_fly_across_dinner$"]]]],
		"şaka": [
			["$talk_hah_then_listen_this_why$",
				[["şaka", "$talk_make_room_for_all_worries$"], ["dinle", "$talk_why$"], ["$friends_honest$", "$talk_i_heard_that_joke_at$"]]],
			["$talk_wait_ive_got_one_too$",
				[["şaka", "$talk_genin_because_they_filed_as$"], ["dinle", "$kage_who$"], ["$friends_honest$", "$talk_jokes_always_end_with_money$"]]],
			["$talk_haha_cat_catching_mission_other$",
				[["şaka", "$talk_lets_get_that_cat_into$"], ["destek", "$talk_thats_hardest_mission_there_everyone$"], ["dinle", "$talk_did_catch_end$"]]]],
		"dedikodu": [
			["%NEWS", [["dinle", "$friends_what_else_have_heard$"], ["$friends_honest$", "$talk_half_these_made_up$"], ["şaka", "$talk_youd_make_good_intelligence_agent$"]]],
			["%FLOG", [["dinle", "$talk_seriously_tell_me$"], ["$friends_honest$", "$talk_lets_not_talk_behind_their$"], ["şaka", "$talk_no_news_village_gets_past$"]]],
			["$talk_did_hear_one_academy_teachers$",
				[["şaka", "$talk_so_thats_why_classes_start$"], ["$friends_honest$", "$talk_other_peoples_lives_none_our$"], ["dinle", "$talk_who_tell_me$"]]]],
		"övgü": [
			["$talk_really_hardly_anyone_tells_me$",
				[["övgü", "$talk_im_serious_youre_one_best$"], ["destek", "$talk_should_believe_yourself_more$"], ["şaka", "$talk_okay_okay_dont_let_go$"]]],
			["$talk_hearing_that_from_different_because$",
				[["övgü", "$talk_i_dont_i_say_what$"], ["$friends_honest$", "$talk_have_shortcomings_though$"], ["şaka", "$talk_sometimes_i_do_but_this$"]]]],
	},
	"es": {
		"antrenman": [
			["$talk_tell_me_where_did_they$",
				[["$friends_honest$", "$talk_was_hard_but_i_came$"], ["destek", "$talk_dont_worry_everythings_fine$"], ["şaka", "$talk_hardest_part_was_being_hungry$"]]],
			["$talk_while_were_mission_i_didnt$",
				[["şaka", "$talk_thats_why_i_never_argue$"], ["övgü", "$talk_were_always_faster_than_me$"], ["dinle", "$talk_show_me_then$"]]]],
		"aile": [
			["$talk_sometimes_i_wonder_what_will$",
				[["destek", "$talk_however_turns_out_well_both$"], ["dinle", "$talk_how_would_like_be$"], ["şaka", "$talk_if_gets_crowded_well_hang$"]]],
			["%KIDS", [["destek", "$talk_they_take_after_both_us$"], ["dinle", "$talk_tell_me_what_they_did$"], ["$friends_honest$", "$talk_maybe_we_fuss_over_them$"]]]],
		"şaka": [
			["$talk_oh_stop_my_cheeks_hurt$",
				[["şaka", "$talk_was_contract_didnt_read$"], ["destek", "$talk_just_laugh_rest_easy$"], ["dinle", "$talk_so_what_did_count$"]]],
			["$talk_hush_neighbours_will_hear_no$",
				[["şaka", "$talk_well_be_talk_market_tomorrow$"], ["destek", "$talk_lets_always_laugh_thats_enough$"], ["$friends_honest$", "$talk_neighbours_hear_everything_anyway$"]]]],
		"dedikodu": [
			["%NEWS", [["dinle", "$talk_what_else_did_hear$"], ["$friends_honest$", "$talk_village_never_runs_out_gossip$"], ["şaka", "$talk_get_news_from_market_faster$"]]]],
		"övgü": [
			["$talk_years_have_passed_i_still$",
				[["övgü", "$talk_get_more_beautiful_every_day$"], ["destek", "$talk_youre_one_who_makes_this$"], ["şaka", "$talk_rest_tomorrow_instalments$"]]],
			["$talk_tell_me_that_before_mission$",
				[["destek", "$talk_ill_say_every_time_i$"], ["övgü", "$talk_never_leave_my_mind_anyway$"], ["şaka", "$talk_let_me_make_note_compliment$"]]]],
	},
	"sevgili": {
		"antrenman": [
			["$talk_always_tell_me_only_half$",
				[["$friends_honest$", "$talk_was_bad_but_thinking_got$"], ["destek", "$talk_half_enough_for_rest_just$"], ["şaka", "$talk_other_half_classified_rank$"]]],
			["$talk_shall_we_train_together_someday$",
				[["şaka", "$talk_if_i_lose_itll_be$"], ["destek", "$talk_sure_tomorrow_morning_at_training$"], ["$friends_honest$", "$talk_i_wouldnt_want_tire_out$"]]]],
		"aile": [
			["$talk_my_family_asks_about_now$",
				[["destek", "$talk_ill_come_whenever_like$"], ["şaka", "$talk_tomorrow_if_mothers_good_cook$"], ["$friends_honest$", "$talk_lets_give_little_more_time$"]]],
			["$talk_have_ever_thought_about_future$",
				[["destek", "$talk_i_have_lets_have_two$"], ["dinle", "$talk_how_do_imagine$"], ["şaka", "$talk_fine_as_long_as_put$"]]]],
		"şaka": [
			["$talk_haha_hush_someone_will_see$",
				[["şaka", "$talk_then_ill_make_laugh_secret$"], ["destek", "$talk_let_them_see_so_what$"], ["dinle", "$talk_who_shy$"]]]],
		"dedikodu": [
			["%NEWS", [["dinle", "$talk_what_else$"], ["$friends_honest$", "$talk_theyre_probably_talking_about_us$"], ["şaka", "$talk_were_biggest_gossip_village_anyway$"]]]],
		"övgü": [
			["$talk_did_again_i_never_know$",
				[["övgü", "$talk_dont_say_anything_just_smile$"], ["destek", "$talk_deserve$"], ["şaka", "$talk_first_time_ive_left_speechless$"]]]],
	},
	"cocuk": {
		"antrenman": [
			["$talk_today_my_teacher_said_i$",
				[["destek", "$talk_whoever_knows_their_mistake_finds$"], ["dinle", "$talk_show_me_which_seal$"], ["$friends_honest$", "$talk_if_teacher_was_right_no$"]]],
			["$talk_what_techniques_did_know_at$",
				[["destek", "$talk_youre_not_behind_youre_own$"], ["$friends_honest$", "$talk_i_was_actually_slower_than$"], ["şaka", "$talk_at_age_i_was_chasing$"]]]],
		"aile": [
			["$talk_days_youre_not_home_i$",
				[["destek", "$talk_ill_always_come_back_i$"], ["dinle", "$talk_what_else_do_do_while$"], ["$friends_honest$", "$talk_i_might_not_always_come$"]]],
			["$talk_what_was_i_like_when$",
				[["şaka", "$talk_same_stubbornness_rest_prettier$"], ["dinle", "$talk_who_says_that$"], ["destek", "$talk_youll_be_better_than_me$"]]]],
		"şaka": [
			["$talk_hahaha_im_telling_my_team$",
				[["şaka", "$talk_i_want_royalties$"], ["destek", "$talk_tell_them_let_them_laugh$"], ["dinle", "$talk_who_laughs_most_team$"]]]],
		"dedikodu": [
			["$talk_kid_my_team_late_every$",
				[["destek", "$talk_just_be_kind_them_thats$"], ["dinle", "$talk_what_kind_trouble$"], ["$friends_honest$", "$talk_ninja_shows_up_without_excuses$"]]]],
		"övgü": [
			["$talk_really_hearing_that_from_better$",
				[["övgü", "$talk_im_proud_every_day$"], ["destek", "$talk_youll_do_even_better$"], ["şaka", "$talk_dont_get_spoiled_youre_still$"]]]],
	},
	"hoca": {
		"antrenman": [
			["$talk_mistake_isnt_hands_its_eyes$",
				[["dinle", "$talk_show_me_sensei_let_me$"], ["$friends_honest$", "$talk_youre_one_who_taught_me$"], ["şaka", "$talk_so_shoulders_ninja_too$"]]]],
		"aile": [
			["$talk_at_age_i_didnt_listen$",
				[["dinle", "$talk_how_did_happen_will_tell$"], ["destek", "$talk_so_scar_became_lesson_too$"], ["şaka", "$talk_i_do_listen_though_sometimes$"]]]],
		"şaka": [
			["$talk_hm_put_this_mission_report$",
				[["şaka", "$talk_would_that_be_d_rank$"], ["$friends_honest$", "$talk_smiled_under_breath_i_saw$"], ["dinle", "$talk_who_made_laugh_last$"]]]],
		"dedikodu": [
			["%NEWS", [["dinle", "$talk_what_do_think$"], ["$friends_honest$", "$talk_that_any_our_business_sensei$"], ["şaka", "$talk_sensei_gossip_too$"]]]],
		"övgü": [
			["$talk_gratitude_fine_thing_but_youll$",
				[["destek", "$talk_ill_repay_sensei$"], ["övgü", "$talk_i_couldnt_have_found_anyone$"], ["şaka", "$talk_can_i_pay_instalments$"]]]],
	},
}


static func _pick(pool: Array, f: Dictionary, slot: String):
	if pool.is_empty():
		return null
	var last = int(f.get("said", {}).get(slot, -1))
	var i = randi() % pool.size()
	if pool.size() > 1 and i == last:
		i = (i + 1 + randi() % (pool.size() - 1)) % pool.size()
	if not f.has("said") or not f["said"] is Dictionary:
		f["said"] = {}
	f["said"][slot] = i
	return pool[i]


static func _fill(s: String) -> String:
	# değişkenler ekrana çıkarken yerine konur; söz hangi dilde olursa olsun sırası o dilin şablonundan gelir
	if not Lang.has_token(s) or not Lang.src(s).contains("{"):
		return s
	return Lang.f(s, {"you": Lang.who(pr()), "parent": _parent_word()})


# ---------------------------------------------------------------------- selam
## Selam: önce gerçek durumdan bir söz (yaran, yeni rütben, kilon, ağaran saçın...), yoksa ilişkinin kendi selamı
static func hello(f: Dictionary) -> String:
	var r = rel(f)
	var rm = remark(f, r)
	if rm != "" and (KinTalk.key(f).is_empty() or KinTalk.fits(rm, r)):
		return _fill(rm)
	if not KinTalk.key(f).is_empty():
		return KinTalk.hello(r, String(pr().get("name", "")))
	if Aging.person_years(f) >= 60.0 and r in ["dost", "arkadas", "tanidik", "hoca"] and randf() < 0.5:
		return _fill(String(_pick(ELDER, f, "elder")))
	var job = Friends.job_of(f)
	if JOB.has(job) and r in ["dost", "arkadas", "tanidik", "takim"] and randf() < 0.3:
		return _fill(String(_pick(JOB[job], f, "job")))
	return _fill(String(_pick(HELLO.get(r, HELLO["arkadas"]), f, "hello")))


static func _now_state() -> Dictionary:
	var done = 0
	for k in pr().get("missions_done", {}):
		done += int(pr()["missions_done"][k])
	var sh = Aging.player_shape()
	var grey = 0.0
	var pl = Game.player
	if pl != null and is_instance_valid(pl) and pl.get("model") != null and pl.model.look.get("hair0") is Color:
		var a: Color = pl.model.look["hair0"]
		var b: Color = pl.model.look["hair"]
		grey = absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)
	return {"rank": int(pr().get("rank", 0)), "fat": sh.x, "mus": sh.y, "grey": grey, "done": done, "wed": Friends.spouse_id()}


## Son görüşmeden bu yana sende ne değişti: tek söz (yoksa ""), ilişkiye göre
static func remark(f: Dictionary, r: String) -> String:
	var now = _now_state()
	var first = not f.has("seen") or not f["seen"] is Dictionary
	var seen: Dictionary = now if first else f["seen"]
	var gap = Time.get_unix_time_from_system() - float(f.get("last_seen_t", Time.get_unix_time_from_system()))
	f["last_seen_t"] = Time.get_unix_time_from_system()
	var key = ""
	var pl = Game.player
	if pl != null and is_instance_valid(pl) and float(pl.hp) < float(pl.max_hp) * 0.4:
		key = "hurt"
	elif int(now["rank"]) > int(seen.get("rank", 0)):
		key = "rank"
	elif String(now["wed"]) != "" and String(seen.get("wed", "")) == "" and r != "es":
		key = "wed"
	elif float(now["grey"]) - float(seen.get("grey", 0.0)) > 0.35:
		key = "grey"
	elif float(now["fat"]) - float(seen.get("fat", 0.0)) > 0.2 and float(now["fat"]) > 0.15:
		key = "fat_up"
	elif float(now["fat"]) - float(seen.get("fat", 0.0)) < -0.2 and float(now["fat"]) < 0.1:
		key = "fat_down"
	elif float(now["mus"]) - float(seen.get("mus", 0.0)) > 0.2:
		key = "mus_up"
	elif int(now["done"]) - int(seen.get("done", 0)) >= 3:
		key = "missions"
	elif gap > 3.0 * 3600.0:
		key = "gap"
	elif HomeLife.night() and randf() < 0.3:
		key = "night"
	# görülen değişiklik not edilir (her biri bir kez söylenir); yara ve gece kalıcı değişiklik değil
	if first:
		f["seen"] = now
	var fld = String({"rank": "rank", "wed": "wed", "grey": "grey", "fat_up": "fat", "fat_down": "fat", "mus_up": "mus", "missions": "done"}.get(key, ""))
	if fld != "":
		f["seen"][fld] = now[fld]   # yalnız söylenen değişiklik: ötekiler sonraki görüşmelere kalır
	if key == "":
		return ""
	var d: Dictionary = REMARK[key]
	return String(_pick(d.get(r, d["*"]), f, "rm_" + key))


# ---------------------------------------------------------------------- konular
static func label(f: Dictionary, key: String, base: String) -> String:
	return String(LABEL.get(rel(f), {}).get(key, base))


const BRANCH := {"taijutsu": "taijutsu", "ninjutsu": "ninjutsu", "genjutsu": "genjutsu", "kenjutsu": "$paths_swordsmanship$", "shurikenjutsu": "$talk_throwing$", "gizlilik": "gizlilik", "chakra": "$talk_chakra_control$",
	"hiz": "$talk_speed$", "dayaniklilik": "$talk_endurance$", "fuinjutsu": "mühür"}
const EL_NAME := {"katon": "Katon", "suiton": "Suiton", "fuuton": "Fūton", "doton": "Doton", "raiton": "Raiton"}


## Konu: [açtığı söz, [[üslup, cevabın], ...]] — ilişkiye göre, gerçek veriyle (ailesi, elementi, köy haberi, senin ustalığın)
static func topic(f: Dictionary, key: String) -> Array:
	var r = rel(f)
	var pool: Array = TALK.get(r, TALK["*"]).get(key, TALK["*"][key])
	var ok = []
	for t in pool:
		var line = _data(String(t[0]), f)
		if line != "":
			ok.append([line, t[1]])
	if ok.is_empty():
		for t in TALK["*"][key]:
			var line = _data(String(t[0]), f)
			if line != "":
				ok.append([line, t[1]])
	return _pick(ok, f, "tp_%s" % key)


## Söz içindeki veri yerleri; veri yoksa "" (o söz atlanır)
static func _data(s: String, f: Dictionary) -> String:
	if Lang.needs(s, "element"):
		return Lang.f(s, {"element": String(EL_NAME.get(String(f.get("element", "")), "$talk_new_technique$"))})
	if Lang.needs(s, "branch"):
		var best = ""
		var bv = 2.0
		for k in pr().get("mastery", {}):
			if BRANCH.has(k) and float(pr()["mastery"][k]) > bv:
				bv = float(pr()["mastery"][k])
				best = String(k)
		return "" if best == "" else Lang.f(s, {"branch": String(BRANCH[best])})
	if s == "%FAM1" or s == "%FAM2":
		return _family_line(f, s == "%FAM2")
	if s == "%KIDS":
		var kids = (pr().get("children", []) as Array).filter(func(c): return c is Dictionary and not c.get("sib", false) and not c.has("aunt"))   # yalnız ikinizin çocukları
		if kids.is_empty():
			return ""
		var k = kids.pick_random()
		var nm = String(k.get("name", "$talk_child$")) if k is Dictionary else "$talk_child$"
		return Lang.f("talk_asked_about_again_before_bed", {"who": nm.split(" ")[-1]})
	if s == "%NEWS":
		var nw: Array = WorldNews.recent()
		if nw.is_empty():
			return ""
		return Lang.f("talk_did_hear", {"randi": _dot(String(nw[randi() % nw.size()]))})
	if s == "%FLOG":
		var c = []
		for id in Friends.all():
			var o: Dictionary = Friends.all()[id]
			if o != f and not (o.get("log", []) as Array).is_empty() and String(o.get("status", "")) != "öldü" and not o.has("kin"):
				c.append(Lang.f("talk_know_from_what_i_hear", {"who": Lang.who(o), "log": Lang.decap(String(o["log"][-1]))}))
		return "" if c.is_empty() else String(c.pick_random())
	return _fill(s)


## Ailesinden gerçek biri (Friends kaydındaki "family"): hayattaysa hâli, öldüyse hatırası
static func _family_line(f: Dictionary, lost: bool) -> String:
	var fam: Array = f.get("family", [])
	var c = fam.filter(func(m): return bool(m.get("alive", true)) != lost)
	if c.is_empty():
		return ""
	var m: Dictionary = c.pick_random()
	var who = String(m["rel"])
	var mine = {"Babası": "$talk_my_father$", "Annesi": "$talk_my_mother$", "Kız kardeşi": "$talk_my_sister$", "Erkek kardeşi": "$talk_my_brother$", "Karısı": "$talk_my_wife$", "Kocası": "$talk_my_husband$", "Kızı": "$talk_my_daughter$", "Oğlu": "$talk_my_son$"}.get(who, "$talk_my_family$")
	var given = String(m.get("name", "")).split(" ")[-1]
	var me := Lang.who({"name": given, "gender": "f" if who in ["Annesi", "Kız kardeşi", "Karısı", "Kızı"] else "m"})   # yakının cinsiyeti (he / she)
	if lost:
		return {"Babası": Lang.f("talk_my_father_never_came_back", {"given": given}),
			"Annesi": Lang.f("talk_my_mother_died_long_ago", {"given": given})}.get(who, Lang.f("talk_gone_now_i_rarely_say", {"me": me, "mine": mine}))
	match who:
		"Babası":
			return Lang.f("talk_my_father_always_missions_can", {"given": given})
		"Annesi":
			return Lang.f("talk_my_mother_runs_house_her", {"given": given})
		"Kız kardeşi", "Erkek kardeşi":
			return Lang.f("talk_started_at_academy_apparently_they", {"me": me, "mine": mine, "given": given})
		"Karısı", "Kocası":
			return Lang.f("talk_doesnt_like_my_missions_theyre", {"me": me, "mine": mine, "given": given})
		"Kızı", "Oğlu":
			return Lang.f("talk_said_my_name_for_first", {"mine": mine, "given": given})
	return ""


# ---------------------------------------------------------------------- köylüler
## "Köyde neler oluyor?": önce dünyada gerçekten olan (haber), sonra tanıdıklarının başına gelen, en son sıradan söylenti
static func village_news() -> String:
	var yoldan: String = LazyFx.g("HaberAgi").erken_haber()   # uzaktan gelen haber: yolcudan önce duyuldu
	if yoldan != "":
		return Lang.tf("talk_heard_travellers", {"yoldan": _dot(LazyFx.g("Lang").t(yoldan))})
	var c = []
	for h in WorldNews.recent():
		c.append(Lang.f("talk_havent_heard", {"dot": _dot(String(h))}))
	for id in Friends.all():
		var f: Dictionary = Friends.all()[id]
		var lg: Array = f.get("log", [])
		if not lg.is_empty() and String(f.get("village", "")) == Progress.home():
			c.append(Lang.f("talk_i_heard", {"who": Lang.who(f), "text": Lang.decap(String(lg[-1]))}))
	if c.is_empty() or randf() < 0.25:
		return String(Friends.RUMORS.pick_random())
	return String(c.pick_random())


## Tanımadığın köylünün ilk sözü: çoğu zaman rolünün kendi sözü; bazen yaşına ve senin hâline göre
const STR_ELDER := ["$talk_my_child_at_age_i$", "$talk_my_grandfather_used_tell_this$",
	"$talk_young_people_always_hurry_where$", "$talk_there_used_be_no_guards$"]
const STR_KID := ["$talk_real_ninja_can_i_touch$", "$talk_im_going_be_kage_when$", "$talk_can_walk_water_show_me$"]
const STR_HURT := ["$talk_goodness_youre_covered_blood_hospitals$", "$talk_all_right_face_as_white$"]
const STR_RANK := ["$talk_jonin_sama_thank_for_protecting$", "$talk_i_know_weve_heard_about$", "$talk_my_child_looks_up_just$"]
const STR_NIGHT := ["$talk_out_street_at_this_hour$", "$talk_couldnt_sleep_so_im_getting$"]


static func stranger(v: Node, base: String) -> String:
	if pr().is_empty() or Orgs.is_rogue() or v.get("interior"):
		return base
	var pl = Game.player
	if pl != null and float(pl.hp) < float(pl.max_hp) * 0.4:
		return String(STR_HURT.pick_random())
	var dil: String = LazyFx.g("HaberAgi").soylenti_sozu()   # senin hakkında konuşulan
	if dil != "" and randf() < 0.3:
		return dil
	var burasi: String = LazyFx.g("VillageFall").vid_at((v as Node3D).global_position)
	var eski: String = LazyFx.g("AtaDefteri").soz(burasi) if randf() < 0.5 else LazyFx.g("Tarih").ani(burasi)   # eski karakterlerin / köyün tarihi
	if eski != "" and randf() < 0.2:
		return eski
	if randf() > 0.4:
		return base
	var look: Dictionary = v.get("look") if v.get("look") is Dictionary else {}
	var y = float(look.get("years", 30.0))
	var c = []
	if y >= 62.0:
		c.append_array(STR_ELDER)
	elif y < 12.0:
		c.append_array(STR_KID)
	else:
		if int(pr().get("rank", 0)) >= 3:
			c.append_array(STR_RANK)
		if HomeLife.night():
			c.append_array(STR_NIGHT)
	return base if c.is_empty() else String(c.pick_random())


## Köylü sözü bulunduğun köye göre: Hokage / Ichiraku / kayadaki yüzler yalnız Konoha'da
const KAGE_TITLE := {"konoha": "Hokage", "suna": "Kazekage", "kiri": "Mizukage", "kumo": "Raikage", "iwa": "Tsuchikage"}
const LOCAL_FOOD := {"suna": "$talk_date_buns_at_market_fresh$", "kiri": "$talk_fresh_fish_came_at_harbour$",
	"kumo": "$talk_grill_up_street_has_queue$", "iwa": "$talk_stone_ovens_bread_crispy_again$"}
const LOCAL_SIGHT := {"suna": "$talk_when_wind_dies_down_desert$", "kiri": "$talk_mist_was_so_thick_this$",
	"kumo": "$talk_clouds_stayed_below_village_today$", "iwa": "$talk_evening_sun_cliffs_warms_my$"}


static func localize(line: String) -> String:
	var raw := Lang.src(line)
	if not (raw.contains("Hokage") or raw.contains("Ichiraku") or raw.contains("Kayadaki")):
		return line
	var vid = Outfits.village_near()
	if vid == "konoha":
		return line
	if raw.contains("Ichiraku"):
		return String(LOCAL_FOOD.get(vid, "$talk_inns_soup_good_today_drop$"))
	if raw.contains("Kayadaki"):
		return String(LOCAL_SIGHT.get(vid, "$talk_this_village_small_but_evenings$"))
	return Lang.swap(line, "Hokage", String(KAGE_TITLE.get(vid, "$progress_village_leader$")))


# ====================================================================== tepkiler (hediye, flört, özür, kışkırtma, tanışma)
## Olay -> {ilişki ya da kişilik ya da "*": [sözler]}; önce ilişki (anne, baba, eş...), sonra kişilik, en son genel.
## %G hediyenin adı, %N kendi adı, %R rütbesi
const REACT := {
	"gift_like": {"*": ["$talk_g_how_did_know_my$"],
		"ciddi": ["$talk_g_youre_observant_ive_noted$"], "neşeli": ["$talk_g_hooray_can_i_hug$"],
		"utangaç": ["$talk_y_got_this_for_me$"], "gururlu": ["$talk_g_have_good_taste_ill$"],
		"sıcakkanlı": ["$talk_ah_g_thought_me_bless$"], "alaycı": ["$talk_g_hm_for_first_time$"],
		"anne": ["$talk_my_child_g_should_have$"], "baba": ["$talk_g_dont_show_mother_shell$"],
		"buyuk": ["$talk_g_so_do_know_me$"], "kucuk": ["$talk_g_for_me_youre_best$"],
		"es": ["$talk_g_after_all_this_time$"], "cocuk": ["$talk_g_im_showing_my_team$"]},
	"gift_hate": {"*": ["$talk_g_i_actually_dont_like$"],
		"ciddi": ["$talk_g_i_wont_use_this$"], "neşeli": ["$talk_hahaha_g_im_gifting_this$"],
		"utangaç": ["$talk_w_well_i_dont_really$"], "gururlu": ["$talk_g_who_do_take_me$"],
		"sıcakkanlı": ["$talk_ah_g_not_really_my$"], "alaycı": ["$talk_g_great_now_i_have$"],
		"anne": ["$talk_oh_my_child_what_would$"], "baba": ["$talk_hm_g_ill_put_shelf$"], "kucuk": ["$talk_g_but_i_dont_like$"]},
	"gift_ok": {"*": ["$talk_thank_its_nice_think_me$"],
		"ciddi": ["$talk_didnt_have_but_thanks$"], "neşeli": ["$talk_ooh_gift_my_days_off$"], "utangaç": ["$talk_th_thank_i_wasnt_expecting$"],
		"gururlu": ["$talk_not_bad_i_accept$"], "sıcakkanlı": ["$talk_thank_how_thoughtful$"], "alaycı": ["$talk_gift_huh_lets_see_what$"],
		"anne": ["$talk_thank_sweetheart_but_real_gift$"], "baba": ["$talk_thanks_but_dont_waste_money$"], "es": ["$talk_gift_out_nowhere_did_break$"]},
	"gift_cold": {"*": ["$talk_thanks$", "$talk_gift_wont_make_me_forget$"], "anne": ["$talk_put_over_there$"], "baba": ["$talk_cant_win_heart_with_gifts$"]},
	"gift_spam": {"*": ["$talk_another_gift_trying_buy_me$"], "alaycı": ["$talk_one_more_gift_crime_must$"],
		"anne": ["$talk_enough_my_child_youve_turned$"], "baba": ["$talk_this_many_gifts_means_theres$"]},
	"provoke": {"*": ["$talk_what_did_say$", "$talk_i_wont_forget_this$", "$talk_get_out_here$"],
		"ciddi": ["$talk_watch_words_next_time_ill$"], "neşeli": ["$talk_hey_that_wasnt_funny_at$"], "utangaç": ["$talk_why_would_say_that_what$"],
		"gururlu": ["$talk_did_say_that_me_say$"], "sıcakkanlı": ["$talk_i_didnt_expect_that_from$"], "alaycı": ["$talk_oh_so_have_teeth_shame$"],
		"anne": ["$talk_dont_talk_mother_like_that$"], "baba": ["$talk_lower_voice_im_not_teammate$"],
		"buyuk": ["$talk_look_here_i_can_still$"], "kucuk": ["$talk_youre_so_mean_im_telling$"], "es": ["$talk_youre_saying_that_me_set$"],
		"hoca": ["$talk_use_tongue_way_i_taught$"], "ogrenci": ["$talk_sensei_what_did_i_do$"], "cocuk": ["$talk_i_didnt_deserve_that$"]},
	"sorry_ok": {"*": ["$talk_fine_one_more_chance$"], "gururlu": ["$talk_apologizing_takes_courage_accepted$"], "alaycı": ["$talk_apology_huh_let_me_mark$"],
		"sıcakkanlı": ["$talk_come_here_dont_drag_out$"], "anne": ["$talk_come_here_how_long_can$"], "baba": ["$talk_one_who_knows_their_mistake$"],
		"buyuk": ["$talk_fine_but_next_time_ill$"], "kucuk": ["$talk_if_wont_do_again_were$"]},
	"sorry_no": {"*": ["$talk_i_dont_care_about_apology$"], "utangaç": ["$talk_im_not_ready_yet_later$"], "ciddi": ["$talk_words_arent_enough_lets_see$"],
		"anne": ["$talk_my_heart_broken_child_give$"], "baba": ["$talk_words_cheap_lets_see_how$"], "kucuk": ["$talk_no_im_still_upset$"]},
	"flirt_start": {"*": ["$talk_id_actually_noticed_too$"], "utangaç": ["$talk_r_really_im_glad_hear$"], "gururlu": ["$talk_hmm_youre_bold_lets_see$"],
		"ciddi": ["$talk_youre_straightforward_i_appreciate_that$"], "neşeli": ["$talk_really_hah_thats_best_news$"], "alaycı": ["$talk_like_me_taste_questionable_but$"]},
	"friend_only": {"*": ["$talk_course_good_friend_worth_more$"], "alaycı": ["$talk_friends_okay_didnt_need_ask$"], "utangaç": ["$talk_f_friends_yes_thats_nice$"]},
	"compliment": {"*": ["$talk_said_that_me_hehe$"], "utangaç": ["$talk_ah_thanks_am_i_blushing$"], "alaycı": ["$talk_youre_not_making_fun_me$"],
		"ciddi": ["$talk_im_not_used_compliments_but$"], "gururlu": ["$talk_i_know_still_its_nice$"], "sıcakkanlı": ["$talk_youre_not_so_bad_yourself$"], "neşeli": ["$talk_keep_going_keep_going_i$"]},
	"date_yes": {"*": ["$talk_ive_been_thinking_about_this$"], "ciddi": ["$talk_yes_i_dont_take_this$"],
		"alaycı": ["$talk_finally_asked_i_was_going$"], "utangaç": ["$talk_y_yes_yes_my_voice$"], "gururlu": ["$talk_asked_right_person_yes$"]},
	"date_no": {"*": ["$talk_i_like_but_give_me$"], "ciddi": ["$talk_not_yet_i_need_get$"], "alaycı": ["$talk_dont_rush_good_things_take$"]},
	"breakup": {"*": ["$talk_i_understand_safe_travels$"], "gururlu": ["$talk_so_be_dont_look_back$"], "utangaç": ["$talk_did_i_do_something_okay$"],
		"alaycı": ["$talk_so_that_was_was_nice$"], "sıcakkanlı": ["$talk_my_heart_broken_but_i$"], "ciddi": ["$talk_if_youve_made_up_mind$"]},
	"baby": {"*": ["$talk_child_our_child_yes_im$"], "ciddi": ["$talk_child_big_responsibility_ill_take$"],
		"neşeli": ["$talk_baby_little_footsteps_house_yes$"], "utangaç": ["$talk_baby_i_was_thinking_about$"]},
	"propose_no": {"*": ["$talk_thats_very_big_step_i$"], "alaycı": ["$talk_marriage_first_cook_meal_without$"], "ciddi": ["$talk_words_like_that_cant_be$"]},
	"meet": {"*": ["$talk_im_n_r_nice_meet$"],
		"ciddi": ["$talk_n_r_id_have_preferred$"], "neşeli": ["$talk_hi_im_n_r_its$"],
		"utangaç": ["$talk_i_im_n_r_nice$"], "gururlu": ["$talk_n_r_dont_forget_my$"],
		"sıcakkanlı": ["$talk_im_n_r_welcome_hungry$"], "alaycı": ["$talk_n_r_that_ninja_everyones$"]},
}


static func react(f: Dictionary, ev: String, gift := "") -> String:
	var d: Dictionary = REACT.get(ev, {})
	if d.is_empty():
		return "..."
	var r = rel(f)
	var tr = String(f.get("trait", ""))
	var pool: Array = d.get(r, d.get(tr, d["*"]))
	if not KinTalk.key(f).is_empty():
		var ok = pool.filter(func(x): return KinTalk.fits(String(x), r))
		pool = ok if not ok.is_empty() else d["*"]
	return Lang.f(String(_pick(pool, f, "re_" + ev)), {"gift": gift, "who": Lang.who(f, true), "rank": Friends.rank_label(f)})


# ====================================================================== kaçak dost
const ROGUE_MORE := {
	"antrenman": [["$talk_last_night_i_practised_seals$",
		[["dinle", "$talk_show_me_ill_take_look$"], ["destek", "$talk_even_echo_doesnt_lie_youre$"], ["şaka", "$talk_so_echo_teacher_now$"]]]],
	"aile": [["$talk_im_starting_forget_my_mothers$",
		[["dinle", "$talk_what_was_her_voice_like$"], ["destek", "$talk_havent_forgotten_its_just_far$"], ["$friends_honest$", "$talk_thats_price_this_path$"]]]],
	"şaka": [["$talk_hunter_nin_passed_five_steps$",
		[["şaka", "$talk_if_had_theyd_have_split$"], ["dinle", "$talk_what_happened_next$"], ["$friends_honest$", "$talk_one_day_this_luck_will$"]]]],
	"dedikodu": [["%RNEWS", [["dinle", "$friends_what_else_have_heard$"], ["$friends_honest$", "$talk_its_none_our_business_stay$"], ["şaka", "$talk_bring_more_news_than_broker$"]]]],
	"övgü": [["$talk_ones_who_praised_me_village$",
		[["övgü", "$talk_because_i_say_what_i$"], ["destek", "$talk_stone_can_be_scratched_deeds$"], ["şaka", "$talk_did_that_move_i_wont$"]]]],
}


## Kaçak dostun selamı: önce senin kaçak hayatının gerçek hâli (iz, ödül, baraka), yoksa kendi sözü
static func rogue_hello(f: Dictionary) -> String:
	var c = []
	if Orgs.is_rogue():
		var bounty = int(Orgs.state().get("bounty", 0))
		if RogueJobs.trail() >= 50.0:
			c.append("$talk_trail_warm_trackers_have_scent$")
		if bounty >= 2000:
			c.append(Lang.tf("talk_bounty_head_ryo_now_more", {"bounty": bounty}))   # şablon önce çevrilir: "Ad... cümle" birleşimi iki cümleli şablonu eşleyemiyordu
		match RogueHut.state():
			"ok":
				c.append("$talk_i_saw_shack_its_smoke$")
			"burnt":
				c.append("$talk_i_heard_they_burned_shack$")
	if c.is_empty() or randf() < 0.5:
		c = Friends.ROGUE_CHAT.duplicate()
	return "%s... %s" % [String(pr().get("name", "")), String(_pick(c, f, "rg_hello") if c.size() == Friends.ROGUE_CHAT.size() else c.pick_random())]


static func rogue_topic(f: Dictionary, key: String) -> Array:
	var pool = [Friends.ROGUE_TOPIC_TALK[key]]
	for t in ROGUE_MORE.get(key, []):
		var line = String(t[0])
		if line == "%RNEWS":
			var nw: Array = WorldNews.recent()
			if nw.is_empty():
				continue
			line = Lang.f("talk_news_leaked_from_villages_for", {"randi": _dot(String(nw[randi() % nw.size()]))})
		pool.append([line, t[1]])
	return _pick(pool, f, "rtp_%s" % key)


# ====================================================================== aile: ikinci sözler
## %AGE: kendi yaşı (yazıyla değil, sayı)
const KIN_MORE := {
	"baba": {
		"antrenman": ["$talk_im_age_my_wrist_doesnt$",
			[["dinle", "$talk_show_me_dad_where_does$"], ["destek", "$talk_eyes_enough_ill_turn_wrist$"], ["şaka", "$talk_if_youre_telling_me_age$"]]],
		"aile": ["$talk_when_i_first_met_mother$",
			[["şaka", "$talk_so_i_got_my_aim$"], ["dinle", "$talk_what_happened_next$"], ["destek", "$talk_good_thing_she_didnt_miss$"]]],
		"şaka": ["$talk_hah_okay_that_was_good$",
			[["şaka", "$talk_ill_keep_secret_price_set$"], ["destek", "$talk_look_younger_when_laugh_dad$"], ["$friends_honest$", "$talk_moms_listening_at_door_anyway$"]]],
		"dedikodu": ["$talk_news_i_didnt_hear_this$",
			[["dinle", "$talk_what_do_think_dad$"], ["$friends_honest$", "$talk_will_mission_come_out_this$"], ["şaka", "$talk_change_guard_villages_real_newspaper$"]]],
		"övgü": ["$talk_thats_heaviest_thing_father_can$",
			[["destek", "$talk_but_carried_both$"], ["övgü", "$talk_being_child_stroke_luck$"], ["şaka", "$talk_if_back_hurts_its_not$"]]]},
	"anne": {
		"antrenman": ["$talk_i_dont_understand_those_techniques$",
			[["şaka", "$talk_ninja_dont_use_cream_mom$"], ["destek", "$talk_i_will_i_promise$"], ["dinle", "$talk_were_dads_hands_like_this$"]]],
		"aile": ["$talk_was_raining_night_were_born$",
			[["dinle", "$talk_dad_was_shaking$"], ["destek", "$talk_im_glad_i_was_born$"], ["şaka", "$talk_so_first_thing_i_saw$"]]],
		"şaka": ["$talk_hahah_wait_soup_will_boil$",
			[["şaka", "$talk_i_got_from_soup$"], ["destek", "$talk_from_mom_who_else$"], ["dinle", "$talk_what_was_grandpa_like$"]]],
		"dedikodu": ["$talk_news_everyone_at_market_talking$",
			[["destek", "$talk_if_they_do_ill_come$"], ["dinle", "$talk_what_else_they_saying_at$"], ["$friends_honest$", "$talk_if_they_give_me_ill$"]]],
		"övgü": ["$talk_im_age_ive_never_heard$",
			[["destek", "$talk_dont_cry_mom_ill_say$"], ["övgü", "$talk_deserve_all$"], ["şaka", "$talk_handkerchiefs_right_pocket_as_always$"]]]},
	"buyuk": {
		"antrenman": ["$talk_let_me_show_something_but$",
			[["dinle", "$talk_show_me_i_wont_tell$"], ["şaka", "$talk_if_dad_doesnt_know_must$"], ["$friends_honest$", "$talk_would_dad_be_angry_if$"]]],
		"aile": ["$talk_when_were_born_they_sent$",
			[["dinle", "$talk_what_happened_next$"], ["destek", "$talk_im_glad_they_did$"], ["şaka", "$talk_so_i_was_first_enemy$"]]],
		"şaka": ["$talk_hah_youve_got_mouth_now$",
			[["şaka", "$talk_i_still_know_how_bite$"], ["dinle", "$talk_i_used_bite$"], ["destek", "$talk_put_up_with_patiently$"]]],
		"dedikodu": ["$talk_news_we_talked_about_this$",
			[["dinle", "$talk_what_do_think_2$"], ["$friends_honest$", "$talk_dont_poke_at_youll_get$"], ["şaka", "$talk_always_see_something_behind_everything$"]]],
		"övgü": ["$talk_let_me_record_that_because$",
			[["övgü", "$talk_i_will_youre_one_i$"], ["destek", "$talk_i_really_should_say_more$"], ["şaka", "$talk_once_year_thats_my_quota$"]]]},
	"kucuk": {
		"antrenman": ["$talk_look_look_i_can_stick$",
			[["destek", "$talk_sometimes_today_always_tomorrow$"], ["dinle", "$talk_show_me_throw_one$"], ["$friends_honest$", "$talk_youre_not_turning_wrist_thats$"]]],
		"aile": ["$talk_when_youre_away_mom_still$",
			[["destek", "$talk_tonight_that_plate_will_be$"], ["dinle", "$talk_what_do_do_then$"], ["$friends_honest$", "$talk_i_cant_come_every_evening$"]]],
		"şaka": ["$talk_hahahaha_again_again_okay_now$",
			[["dinle", "$talk_go_i_promise_ill_laugh$"], ["şaka", "$talk_make_me_laugh_get_dango$"], ["destek", "$talk_jokes_best$"]]],
		"dedikodu": ["$talk_theres_kid_at_academy_who$",
			[["şaka", "$talk_i_hope_didnt_say_i$"], ["destek", "$talk_whatever_said_ill_back_up$"], ["$friends_honest$", "$talk_showing_off_isnt_what_ninja$"]]],
		"övgü": ["$talk_really_im_going_write_that$",
			[["övgü", "$talk_write_ill_even_sign$"], ["destek", "$talk_youll_do_even_more_things$"], ["şaka", "$talk_pillow_must_be_full_by$"]]]},
}


static func kin_topic(f: Dictionary, kk: String, key: String) -> Array:
	var pool: Array = [KinTalk.TALK[kk][key]] if KinTalk.TALK.has(kk) else []
	var t = KIN_MORE.get(kk, {}).get(key, [])
	if not t.is_empty():
		var line = String(t[0])
		if Lang.src(line).contains("%NEWS"):
			var nw: Array = WorldNews.recent()
			line = "" if nw.is_empty() else line.replace("%NEWS", Lang.f("talk_did_hear_news", {"news": _dot(String(nw[randi() % nw.size()]))}))
		if Lang.needs(line, "age"):
			line = Lang.f(line, {"age": str(int(Aging.person_years(f)))})
		if line != "":
			pool.append([line, t[1]])
	pool = pool.filter(func(x): return KinTalk.topic_fits(x, kk))
	var ls: Array = KinTalk.LOSS.get(kk, {}).get(key, [])
	if not ls.is_empty() and (kk == "bakici" or pool.is_empty() or not (LazyFx.g("Kin").alive("anne") and LazyFx.g("Kin").alive("baba"))):
		pool.append(ls)
	if pool.is_empty():
		pool = [["$talk_hm_lets_talk_about_another_time$", [["destek", "$talk_okay_5$"], ["dinle", "$talk_whenever_like$"], ["$friends_honest$", "$talk_okay_3$"]]]]
	return _pick(pool, f, "ktp_%s" % key)


# ====================================================================== dükkâncı, nöbetçi, klan sakini
## Sana nasıl seslenir: yaşına ve rütbene göre
static func you() -> String:
	if Kage.is_kage():
		return String(KAGE_TITLE.get(Progress.home(), "Kage")) + "-sama"
	var y = Aging.player_years()
	var rk = int(pr().get("rank", 0))
	if y < 13.0:
		return "$talk_little_one$"
	if rk >= 3:
		return "$talk_master$"
	if y < 19.0:
		return "$talk_young_ninja$"
	return "ninja"


static func _visit(kind: String) -> int:
	if not pr().has("visits") or not pr()["visits"] is Dictionary:
		pr()["visits"] = {}
	pr()["visits"][kind] = int(pr()["visits"].get(kind, 0)) + 1
	return int(pr()["visits"][kind])


## Esnafın karşılaması: kaçıncı gelişin, hâlin (yaralı, gece), kim olduğun
static func keeper(kind: String) -> String:
	var n = _visit(kind)
	var u = you()
	var pl = Game.player
	var hurt = pl != null and float(pl.hp) < float(pl.max_hp) * 0.4
	match kind:
		"inn":
			if hurt:
				return Lang.f("talk_goodness_look_at_come_sit", {"text": u})
			if HomeLife.night():
				return Lang.f("talk_travelling_at_this_hour_come", {"text": u})
			return ["$talk_welcome_traveller_we_have_hot$", Lang.f("talk_come_youre_dusty_from_road", {"text": u}),
				"$talk_again_id_already_saved_room$" if n > 3 else "$talk_welcome_first_time_ive_seen$"].pick_random()
		"weapon":
			if n == 1:
				return Lang.f("talk_welcome_let_me_show_what", {"text": u})
			return ["$talk_welcome_what_looking_for$", Lang.f("talk_youre_back_what_bought_last", {"text": u}),
				"$talk_new_stock_came_i_havent$" if n > 4 else Lang.f("talk_go_ahead_counters_yours", {"text": u})].pick_random()
		"gate":
			if int(pr().get("rank", 0)) >= 3:
				return Lang.f("talk_gates_open_if_see_anything", {"text": u})
			if Aging.player_years() < 13.0:
				return "$talk_hold_there_little_one_its$"
			return Lang.f("talk_its_dangerous_outside_open_map", {"text": u})
		"ramen":
			var fat = Aging.player_shape().x
			if fat > 0.55:
				return Lang.f("talk_hot_bowl_miso_chashu_ramen", {"text": u})
			if n > 5:
				return "$talk_usual_right_i_served_without$"
			return "$talk_hot_bowl_miso_chashu_ramen_2$"
	return "$talk_welcome_2$"


## Klan sakininin ilk sözü: klanının kanon huyu; aynı klandansan içeriden biri gibi
const CLAN_HELLO := {
	"uchiha": "$talk_we_dont_say_much_someone$", "hyuga": "$talk_dont_ask_whether_its_main$",
	"nara": "$talk_talking_such_drag_anyway_since$", "akimichi": "$talk_welcome_hungry_look_hungry_everyone$",
	"yamanaka": "$talk_here_for_flower_shop_or$", "inuzuka": "$talk_my_dog_sniffed_didnt_bite$",
	"aburame": "$talk_my_insects_counted_long_ago$", "senju": "$talk_forest_our_home_ask_permission$",
	"uzumaki": "$talk_dont_fixate_our_red_hair$", "hoshigaki": "$talk_dont_stare_at_my_teeth$",
	"hozuki": "$talk_im_thirsty_do_have_water$", "kaguya": "$talk_our_clan_greetings_given_with$",
	"yuki": "$talk_cold_us_its_mild_come$", "sarutobi": "$talk_do_know_will_fire_if$",
}


static func clan_hello(clan: String, given: String, eye_kind: int) -> String:
	var cn = ClanWorld.clan_name(clan)
	var head = Lang.f("talk_clan", {"clan": cn, "given": given.split(" ")[-1]})
	if String(pr().get("clan", "")) == clan:
		return head + ["$talk_youre_one_us_theres_always$", "$talk_carry_clans_name_well_out$", Lang.f("talk_welcome_elders_were_asking_about", {"you": you()})].pick_random()
	if int(pr().get("rank", 0)) >= 3 and randf() < 0.4:
		return head + Lang.f("talk_weve_heard_name_our_clan", {"you": you()})
	if eye_kind == 2:
		return head + "$talk_my_byakugan_sees_everywhere_i$"
	if eye_kind == 1 and randf() < 0.5:
		return head + "$talk_dont_stare_at_tomoe_my$"
	if eye_kind == 3:
		return head + "$talk_dont_be_afraid_my_red$"
	return head + String(CLAN_HELLO.get(clan, Lang.f("talk_what_do_want", {"you": you()})))


## Rol sözü sana uymuyorsa (jōnine "akademi öğrencisi misin?") rütbene / yaşına uygun olanı
static func fit(v: Node, line: String) -> String:
	if pr().is_empty():
		return line
	var rk = int(pr().get("rank", 0))
	var role = String(v.get("role")) if v.get("role") != null else ""
	if rk >= 1 and (Lang.src(line).contains("Akademi öğrencisi") or Lang.src(line).contains("akademidensin")):
		if role == "kid":
			return String(STR_KID.pick_random())
		return ["$talk_were_patrol_let_us_know$", Lang.f("talk_good_luck_missions_safe_travels", {"you": you()}), Lang.f("talk_hi_village_calm_today_lets", {"you": you()})].pick_random()
	if role in ["guard", "patrol"] and rk >= 3 and randf() < 0.5:
		return [Lang.f("talk_post_secure_nothing_report", {"you": Lang.cap(you())}), Lang.f("talk_we_stood_up_straight_when", {"you": you()})].pick_random()
	if Lang.src(line).contains("Ateşin İradesi") and Outfits.village_near() != "konoha":
		return "$talk_work_hard_this_village_will$"
	if Lang.src(line).contains("Kumo'dan") and Outfits.village_near() == "kumo":
		return Lang.swap(line, "Kumo", "Konoha")
	return line


static func _dot(t: String) -> String:
	return Lang.dot(t)


## Rütbeye göre söz (2026-11-30): kendi köyünde, kaçak değilken köylü seni rütbenle tanır (ANBU gizlidir: tanınmaz).
## kind: "talk" (F ile konuşma) / "bump" (koşarken çarpınca). Boş dönerse çağıran kendi sözünü kullanır.
static func rank_line(v: Node, kind := "talk") -> String:
	if pr().is_empty():
		return ""
	if Orgs.is_rogue():
		return LazyFx.g("Renown").foreign_line(v) if kind == "talk" else ""
	var home := Progress.home()
	if LazyFx.g("VillageFall").vid_at(v.global_position, 1.1) != home:
		return LazyFx.g("Renown").foreign_line(v) if kind == "talk" else ""   # başka köyde: ünün kadar tanınırsın
	var rk := int(pr().get("rank", 0))
	var kt: String = Lang.t(Progress.kage_title(home))
	var RL = load("res://scripts/core/rank_lines.gd")
	var key := ""
	if kind == "bump":
		key = "bump_kage" if rk == 6 else ("bump_mid" if rk in [3, 5] else "bump_low")
	else:
		var look: Dictionary = v.get("look") if v.get("look") is Dictionary else {}
		var y := float(look.get("years", 30.0))
		var who := "e" if y >= 62.0 or v.get("role") == "sitter" else ("k" if y < 12.0 or v.get("role") in ["kid", "ball"] else "a")
		key = "%d%s" % [clampi(rk, 0, 6), who]
	var arr: Array = RL.LINES.get(key, [])
	if arr.is_empty():
		return ""
	return Lang.t(Lang.fmt(String(arr.pick_random()), [kt, kt]))
