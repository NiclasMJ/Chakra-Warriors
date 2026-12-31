class_name KinTalk
extends RefCounted
## Aile konuşmaları: anne, baba, büyük kardeş, küçük kardeş arkadaş gibi konuşmaz; her birinin kendi selamı,
## konu başlıkları, açtığı söz, cevaplara tepkisi ve sofra sohbeti vardır. (Kullanıcı: "anne babamla replikler niye arkadaşlarla aynı?")

## f: Friends kaydı -> "baba" / "anne" / "buyuk" / "kucuk" / "" (aile değil)
static func key(f: Dictionary) -> String:
	match String(f.get("kin", "")):
		"baba":
			return "baba"
		"anne":
			return "anne"
		"bakıcı":
			return "bakici"
		"kardeş":
			return "buyuk" if f.get("elder", false) else "kucuk"
	return ""


const HELLO := {
	"baba": ["$talk_postures_improved_those_ninjas_shoulders$", "$talk_youre_here_kid_i_hope$",
		"$talk_mother_was_asking_about_i$", "$talk_at_age_id_come_home$",
		"$talk_coming_back_alive_from_mission$", "$talk_sit_for_while_father_should$"],
	"anne": ["$talk_look_pale_did_go_out$", "$talk_my_child_come_let_me$",
		"$talk_youre_dressed_too_lightly_weathers$", "$talk_last_night_i_dreamt_as$",
		"$talk_youre_here_sweetheart_theres_soup$", "$talk_every_time_i_look_at_2$"],
	"buyuk": ["$talk_ooh_little_ninjas_here_still$", "$talk_dont_tarnish_my_name_at$",
		"$talk_other_day_mom_asked_me$", "$talk_if_youre_ever_trouble_come$",
		"$talk_youre_one_whos_been_messing$", "$talk_wow_youve_grown_used_run$"],
	"kucuk": ["$talk_what_did_learn_today_show$", "$talk_i_didnt_touch_kunai_while$",
		"$talk_mom_said_couldnt_climb_trees$", "$talk_when_i_grow_up_ill_2$",
		"$talk_did_bring_me_something_from$", "$talk_i_told_everyone_at_academy$"],
}
const CARE_HELLO := ["$talk_there_close_door_dont_let_cold$", "$talk_found_old_toy_yours_while_sweeping$",
	"$talk_hungry_dont_say_no_can_hear$", "$talk_people_think_im_looking_after_really$"]
const COLD := {
	"baba": ["$talk_so_came$", "$talk_if_theres_something_talk_about$", "$talk_child_shouldnt_forget_way_home$"],
	"anne": ["$talk_welcome$", "$talk_place_at_table_always_there$", "$talk_im_hurt_but_im_mother$"],
	"buyuk": ["$talk_what$", "$talk_now_remember_me$", "$talk_upset_mom_i_wont_forget$"],
	"kucuk": ["$talk_im_not_talking$", "$talk_promised_didnt_come$", "$talk_im_not_speaking$"],
}
const LABEL := {
	"bakici": {"antrenman": "$talk_talk_about_training$", "aile": "$talk_ask_about_family_old_days$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_share_news_from_neighbourhood$", "övgü": "$talk_thank_them_looking_after$"},
	"baba": {"antrenman": "$talk_ask_about_my_technique_where$", "aile": "$talk_ask_about_grandpa_their_youth$", "şaka": "$talk_try_make_them_laugh$", "dedikodu": "$talk_tell_them_whats_going_village$", "övgü": "$talk_tell_them_youre_grateful$"},
	"anne": {"antrenman": "$talk_talk_about_missions_training$", "aile": "$talk_ask_about_my_childhood$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_share_news_from_neighbourhood$", "övgü": "$talk_praise_their_cooking_hard_work$"},
	"buyuk": {"antrenman": "$talk_ask_them_for_tip$", "aile": "$talk_talk_about_mom_dad$", "şaka": "$talk_tease_them$", "dedikodu": "$talk_share_news_from_academy_village$", "övgü": "$talk_tell_them_admire_them$"},
	"kucuk": {"antrenman": "$talk_show_them_move$", "aile": "$talk_ask_whats_been_happening_at$", "şaka": "$talk_make_them_laugh$", "dedikodu": "$talk_ask_whats_new_at_academy$", "övgü": "$friends_praise_them$"},
}
## Açtığı söz + senin cevapların [üslup, söz]
const TALK := {
	"baba": {
		"antrenman": ["$talk_wrist_strong_but_feet_lag$",
			[["dinle", "$talk_show_me_dad_let_me$"], ["$friends_honest$", "$talk_my_teacher_says_exact_opposite$"], ["şaka", "$talk_at_thirty_so_learning_late$"]]],
		"aile": ["$talk_grandfather_spoke_little_he_praised$",
			[["destek", "$talk_dont_dad$"], ["dinle", "$talk_tell_me_more_about_grandpa$"], ["$friends_honest$", "$talk_sometimes_do_though$"]]],
		"şaka": ["$talk_hm_grandfather_used_make_that$",
			[["şaka", "$talk_so_not_laughing_inherited_from$"], ["$friends_honest$", "$talk_i_saw_smile_under_breath$"], ["dinle", "$talk_what_else_did_grandpa_used$"]]],
		"dedikodu": ["$talk_village_talk_stays_village_kid$",
			[["dinle", "$talk_so_what_have_heard$"], ["$friends_honest$", "$talk_youre_right_i_wont_go$"], ["şaka", "$talk_so_gossip_counts_as_mission$"]]],
		"övgü": ["$talk_i_waited_long_time_hear$",
			[["destek", "$talk_both_do$"], ["övgü", "$talk_i_learned_from_dad$"], ["şaka", "$talk_eyes_watering_dad$"]]],
	},
	"anne": {
		"antrenman": ["$talk_every_time_leave_i_watch$",
			[["destek", "$talk_dont_worry_mom_im_careful$"], ["$friends_honest$", "$talk_was_bit_dangerous_i_wont$"], ["şaka", "$talk_most_dangerous_part_was_catching$"]]],
		"aile": ["$talk_when_were_three_put_fathers$",
			[["şaka", "$talk_my_first_mission_failure$"], ["dinle", "$talk_what_else_did_i_do$"], ["destek", "$talk_were_at_door_back_then$"]]],
		"şaka": ["$talk_oh_stop_my_stomach_hurts$",
			[["şaka", "$talk_i_guess_frowning_comes_with$"], ["dinle", "$talk_what_was_dad_like_when$"], ["destek", "$talk_as_long_as_laugh_mom$"]]],
		"dedikodu": ["$talk_dont_ask_neighbours_daughter_came$",
			[["destek", "$talk_ill_always_come_back_mom$"], ["dinle", "$talk_how_she_now$"], ["$friends_honest$", "$talk_wounds_come_with_this_job$"]]],
		"övgü": ["$talk_oh_what_did_i_do$",
			[["övgü", "$talk_nothing_compares_cooking$"], ["destek", "$talk_did_everything_mom$"], ["şaka", "$talk_then_another_plate$"]]],
	},
	"buyuk": {
		"antrenman": ["$talk_tip_breathe_out_before_throw$",
			[["övgü", "$talk_what_would_i_do_without$"], ["$friends_honest$", "$talk_teacher_told_us_that_first$"], ["şaka", "$talk_three_months_were_slow$"]]],
		"aile": ["$talk_dads_softer_with_than_he$",
			[["dinle", "$talk_how_did_he_treat$"], ["destek", "$talk_paved_way_i_know$"], ["şaka", "$talk_practice_run_didnt_turn_out$"]]],
		"şaka": ["$talk_funny_very_funny_say_again$",
			[["şaka", "$talk_mom_will_laugh_at_me$"], ["$friends_honest$", "$talk_okay_i_overdid$"], ["dinle", "$talk_then_tell_one$"]]],
		"dedikodu": ["$talk_know_teacher_back_my_day$",
			[["şaka", "$talk_even_buckets_same$"], ["dinle", "$talk_why_did_they_punish$"], ["$friends_honest$", "$talk_they_havent_punished_me_i$"]]],
		"övgü": ["$talk_admire_what_do_want_out$",
			[["övgü", "$talk_im_serious_i_look_up$"], ["şaka", "$talk_new_kunai_set_looks_nice$"], ["destek", "$talk_i_dont_want_anything_i$"]]],
	},
	"kucuk": {
		"antrenman": ["$talk_thats_how_its_done_look$",
			[["destek", "$talk_that_almost_counts_try_again$"], ["$friends_honest$", "$talk_elbows_sticking_out$"], ["şaka", "$talk_youre_holding_kunai_backwards_champ$"]]],
		"aile": ["$talk_mom_cried_yesterday_but_didnt$",
			[["destek", "$talk_ill_always_come_back_i$"], ["dinle", "$talk_how_do_feel$"], ["$friends_honest$", "$talk_sometimes_i_come_back_late$"]]],
		"şaka": ["$talk_hahaha_do_again_again_im$",
			[["şaka", "$talk_just_dont_say_heard_from$"], ["dinle", "$talk_now_tell_me_one$"], ["destek", "$talk_look_like_mom_when_laugh$"]]],
		"dedikodu": ["$talk_theres_kid_class_who_shows$",
			[["şaka", "$talk_so_now_i_have_fight$"], ["$friends_honest$", "$talk_showing_off_isnt_fitting_for$"], ["övgü", "$talk_youll_be_better_than_him$"]]],
		"övgü": ["$talk_really_tell_mom_too_no$",
			[["övgü", "$talk_really_youve_come_long_way$"], ["destek", "$talk_well_tell_her_together$"], ["şaka", "$talk_okay_but_dont_get_big$"]]],
	},
}
## Ebeveyni ölmüş evde boşa düşen başlıklar + bakıcının sözleri
const LOSS := {
	"anne": {"aile": ["$talk_father_used_cough_three_times_door$",
		[["dinle", "$talk_what_else_he_like$"], ["destek", "$talk_should_cough_three_times_too$"], ["$friends_honest$", "$talk_cant_remember_his_voice_anymore$"]]]},
	"kucuk": {"aile": ["$talk_night_listen_house_when_come_floorboard$",
		[["destek", "$talk_ill_always_make_creak_promise$"], ["dinle", "$talk_what_else_do_hear$"], ["şaka", "$talk_then_lets_never_fix_board$"]]]},
	"buyuk": {"aile": ["$talk_guess_became_one_holding_house_up$",
		[["destek", "$talk_half_load_mine$"], ["övgü", "$talk_carry_well$"], ["$friends_honest$", "$talk_sometimes_can_see_youre_tired$"]]]},
	"bakici": {
		"antrenman": ["$talk_know_nothing_about_hand_seals_but$",
			[["şaka", "$talk_how_many_did_count$"], ["$friends_honest$", "$talk_fell_more_than$"], ["destek", "$talk_got_up_every_time$"]]],
		"aile": ["$talk_day_brought_house_didnt_say_word$",
			[["şaka", "$talk_still_needs_salt$"], ["dinle", "$talk_how_do_remember_them$"], ["övgü", "$talk_youre_one_who_made_well$"]]],
		"şaka": ["$talk_ha_stop_ill_spill_tea_even$",
			[["destek", "$talk_theyd_better_get_used_theres_more$"], ["şaka", "$talk_walls_laughed_too_heard_them$"], ["dinle", "$talk_tell_one_too$"]]],
		"dedikodu": ["$talk_neighbor_keeps_asking_about_when_does$",
			[["$friends_honest$", "$talk_dont_sleep_much_theyre_right$"], ["şaka", "$talk_train_sleep_too$"], ["dinle", "$talk_what_else_do_they_say$"]]],
		"övgü": ["$talk_nothing_thank_set_out_one_more$",
			[["övgü", "$talk_plate_became_home$"], ["destek", "$talk_turn_now_ill_look_after$"], ["şaka", "$talk_blankets_bit_short_though$"]]]},
}


## Ölmüş ebeveynden yaşıyormuş gibi söz eden sözler elenir (k: konuşan)
static func fits(l: String, k: String) -> bool:
	for w in [["anne", "annem", "annen"], ["baba", "babam", "baban"]]:
		if k != w[0] and not LazyFx.g("Kin").alive(w[0]):
			var s = Lang.src(l).to_lower()
			if s.contains(w[1]) or s.contains(w[2]):
				return false
	return true


static func topic_fits(t: Array, k: String) -> bool:
	return fits(String(t[0]), k) and not (t[1] as Array).any(func(a): return not fits(String(a[1]), k))


static func meal(k: String) -> Array:
	var spare = ["$talk_itadakimasu$", "$talk_eating_out_has_own_charm$", "$talk_sleeping_well_look_tired$", "$talk_lets_come_here_again$"]
	var o: Array = []
	for i in 4:
		o.append(MEAL[k][i] if MEAL.has(k) and fits(String(MEAL[k][i]), k) else spare[i])
	return o


const REPLY := {
	"bakici": {"like": ["$talk_sit_down_ill_tell$", "$talk_im_glad_asked$", "$talk_come_bring_tea$"], "neutral": ["$talk_so$", "$talk_that_happens$", "$talk_hmm_okay$"], "hate": ["$talk_lets_not_talk_about_now$", "$talk_youre_sour_mood$", "$talk_let_go$"]},
	"baba": {"like": ["$talk_hm_im_glad_asked_that$", "$talk_sit_down_ill_tell$", "$talk_youve_got_good_head_shoulders$"], "neutral": ["Hm.", "$talk_that_happens$", "$talk_okay_3$"], "hate": ["$talk_dont_talk_me_about_that$", "$talk_that_doesnt_suit_someone_age$", "$talk_ask_mother_about_that$"]},
	"anne": {"like": ["$talk_oh_im_so_glad_asked$", "$talk_come_sit_by_me_ill$", "$talk_talking_with_lifts_my_spirits$"], "neutral": ["$talk_that_so_my_child$", "$talk_hmm_okay$", "$talk_things_like_that_happen$"], "hate": ["$talk_youre_saying_that_mother$", "$talk_listen_what_youre_saying$", "$talk_we_dont_talk_about_such$"]},
	"buyuk": {"like": ["$talk_now_were_talking$", "$talk_hah_finally_smart_question$", "$talk_come_ill_tell$"], "neutral": ["Eh.", "$talk_maybe$", "$talk_if_say_so$"], "hate": ["$talk_dont_be_childish$", "$talk_skip_that$", "$talk_go_talk_mom_about_that$"]},
	"kucuk": {"like": ["$talk_yes_yes_yes$", "$talk_i_love_this$", "$talk_youre_best$"], "neutral": ["$talk_uh_huh$", "$talk_okay_5$", "$talk_okay_2$"], "hate": ["$talk_boring$", "$talk_i_dont_like_this$", "$talk_dont_talk_like_grown_up$"]},
}
const REACT := {
	"bakici": {"like": ["$talk_im_glad_youre_house$", "$talk_good$", "$talk_wont_forget$"], "ok": ["$talk_okay_3$", "$talk_let_so$", "$talk_as_wish$"], "hate": ["$talk_hurt_wont_hide$", "$talk_dont_say$", "$talk_drink_tea_quiet_while$"]},
	"baba": {"like": ["$talk_well_done_dont_forget$", "$talk_thats_my_kid$", "$talk_im_proud_ive_said_once$"], "ok": ["$talk_hm_okay$", "$talk_okay_5$", "$talk_well_see$"], "hate": ["$talk_i_didnt_like_that_remark$", "$talk_youve_still_got_lot_learn$", "$talk_sometimes_just_be_quiet_listen$"]},
	"anne": {"like": ["$talk_my_dear$", "$talk_when_say_that_whole_world$", "$talk_come_here_let_me_hug$"], "ok": ["$talk_okay_my_child$", "$talk_as_wish$", "$talk_so_be$"], "hate": ["$talk_broke_my_heart$", "$talk_who_taught_talk_like_that$", "$talk_eat_food$"]},
	"buyuk": {"like": ["$talk_eh_youre_not_bad$", "$talk_okay_ill_give_this_one$", "$talk_so_youre_growing_up$"], "ok": ["$talk_so_so$", "$talk_okay_okay$", "$talk_whatever$"], "hate": ["$talk_know_place_little_one$", "$talk_ive_made_note_that_remark$", "$talk_get_lost$"]},
	"kucuk": {"like": ["$misc_hooray$", "$talk_i_love_so_much$", "$talk_come_tomorrow_too_okay$"], "ok": ["$talk_okay_4$", "$talk_okay$", "$talk_uh_huh$"], "hate": ["$talk_im_not_talking_2$", "$talk_im_telling_mom$", "$talk_dont_say_that$"]},
}
## Sofra / ramen sohbeti: [açılış, konu, soru, kapanış]
const MEAL := {
	"baba": ["$talk_itadakimasu_eat_slowly_nobodys_taking$", "$talk_at_age_coming_back_from$", "$talk_hows_team_can_trust_them$", "$talk_bills_me_whats_point_being$"],
	"anne": ["$talk_itadakimasu_dont_push_vegetables_aside$", "$talk_my_soup_at_home_better$", "$talk_sleeping_properly_youve_got_dark$", "$talk_lets_get_bowl_take_home$"],
	"buyuk": ["$talk_itadakimasu_last_piece_meat_mine$", "$talk_when_i_was_at_academy$", "$talk_anyone_giving_hard_time_missions$", "$talk_im_paying_this_time_next$"],
	"kucuk": ["$talk_itadakimasu_mine_has_be_bigger$", "$talk_when_i_grow_up_ill_3$", "$talk_were_ever_scared_mission_i$", "$talk_can_we_come_tomorrow_too$"],
}


static func hello(k: String, name: String, cold := false) -> String:
	var pool: Array = (["$talk_so_came$", "$talk_if_have_something_say_im_listening$"] if cold else CARE_HELLO) if k == "bakici" else (COLD if cold else HELLO)[k]
	pool = pool.filter(func(x): return fits(String(x), k))
	var l = String(pool.pick_random()) if not pool.is_empty() else "%s."
	var first = name.split(" ")[-1]
	return Lang.fmt(l, [first, first])
