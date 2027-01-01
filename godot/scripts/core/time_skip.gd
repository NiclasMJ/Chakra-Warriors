extends Node
## ZAMAN ATLAMA (Esc > Zaman atla): oyuncu yılları seçer, zamanını antrenman / görev / yakınlar / jutsu çalışması arasında böler;
## dünya aynı kendi adımlarıyla (WorldDay, WorldPeople, WorldRelations, Kage...) hızlı ileri işler. Oyun ağacı duraklatılmış kalır,
## bu düğüm PROCESS_MODE_ALWAYS ile çalışır ve işi karelere yayar (kare başına BUDGET_US).
##  · Gelişme: elle oynamanın 3/4'ü (kullanıcı 2026-12-30). Oyun ölçeği (dengiyle dövüşen): Güç 60 ~3,2, 100 ~6,7, 200 ~16 saat.
##    Güç dövüşten gelir (Mastery.oran): görev, rütbesinin rakibi kadar; antrenman, yanındaki en güçlü ninja kadar öğretir.
##  · Atlanan yıl hem dünya saatinde hem yaşta tam yıldır (Sonsuz Tsukuyomi uykusu gibi; yürürken yaş yarı hızda işler).
##  · Büyük olayda durur ve sorar: köye saldırı, köyünün savaşı, yakınının ölümü, çocuğunun doğumu, uzuv kaybı, darbe, karar isteyen konuşma.
##  · Görevde yara / kırık / nadiren uzuv kaybı olur, ölüm asla olmaz.
## Sürerken Game meta "time_skip" durur: Missions.quiet() sessizdir, Hud yazıları yalnız konsola düşer, sesler ve kayıt bekler.

const STEP := 4.0                 # bir adımda geçen dünya saniyesi
const BUDGET_US := 11000          # kare başına iş bütçesi
const RATE := 160.0               # 1x hızda gerçek saniyede geçen dünya saniyesi (yıl ~15 sn)
const SPEEDS := [1, 2, 4]
const YEARS := [0.25, 0.5, 1.0, 1.5, 2.0, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0]
const SHARES := ["train", "missions", "family", "study"]

const GAIN := 0.091               # Mastery.gain'e verilen miktar / dünya sn (tam pay, çeşitli antrenman) = oynamanın 3/4'ü
const FOCUS_EFF := [0.0, 0.55, 0.8, 1.0]   # tek dala yüklenmek toplamda daha az kazandırır
const MISSION_GAIN := 0.7         # görevde geçen zamanın antrenmana oranı
const FLUSH := 20.0

const MONTH := Aging.YEAR / 12.0
## Güç 100'de, bütün zaman görevdeyken ayda biten görev (kullanıcı 2026-12-30: D 10, C 5, B 2, A 1, S iki ayda 1); Güçle doğru orantılı
const PER_MONTH := {"D": 10.0, "C": 5.0, "B": 2.0, "A": 1.0, "S": 0.5}
const PACE_MIN := 0.1
const PACE_MAX := 3.0
## Risk ve ganimet bu sürelere göre ayarlıydı: görev kısaldıkça görev başına yara / ganimet payı kökle, uzuv kaybı tam oranla düşer
## (çok görev yapan her ay hastanelik olmasın, kalıcı kayıp yıl başına aynı nadirlikte kalsın)
const M_TIME := {"D": 320.0, "C": 480.0, "B": 720.0, "A": 1120.0, "S": 2000.0}
const QUICK := 100.0              # bundan kısa süren görevler konsola tek tek değil aylık özetle yazılır
const M_NEED := {"D": 5.0, "C": 28.0, "B": 55.0, "A": 95.0, "S": 150.0}   # Missions.C_LV / RANK_LV ile aynı ölçek
const M_HURT := {"D": 0.02, "C": 0.05, "B": 0.09, "A": 0.14, "S": 0.20}
const M_LOSE := {"A": 0.012, "S": 0.02}
const LOSE_MAX := 0.03           # görev başına uzuv kaybı üst sınırı: hazırlıksız gidende bile nadir
const KINDS := {"any": [], "fight": ["camp", "defend", "duel", "chase"], "escort": ["escort", "rescue", "patrol"], "covert": ["stealth", "investigate"], "work": ["collect"]}
const KIND_HURT := {"fight": 1.2, "escort": 1.0, "covert": 0.8, "work": 0.35}
const KIND_GAIN := {"fight": {"ninjutsu": 0.35, "@fight": 0.25, "chakra": 0.15, "dayaniklilik": 0.25}, "escort": {"ninjutsu": 0.25, "@fight": 0.2, "chakra": 0.2, "dayaniklilik": 0.2, "hiz": 0.15},
	"covert": {"gizlilik": 0.35, "hiz": 0.2, "ninjutsu": 0.2, "chakra": 0.25}, "work": {"dayaniklilik": 0.4, "hiz": 0.3, "chakra": 0.3}}
const ROGUE_KINDS := {"fight": ["$missions_caged_rogue$", "$missions_false_signal$"], "covert": ["$akatsuki_caravan_heist$", "$missions_contraband$"], "work": ["$missions_poaching$"]}
const BALANCED := {"ninjutsu": 0.25, "@fight": 0.25, "chakra": 0.2, "dayaniklilik": 0.2, "hiz": 0.1}

const RISKS := ["careful", "normal", "reckless"]
const R_GAIN := {"careful": 0.85, "normal": 1.0, "reckless": 1.2}
const R_PAY := {"careful": 0.85, "normal": 1.0, "reckless": 1.3}
const R_HURT := {"careful": 0.5, "normal": 1.0, "reckless": 2.0}
const R_OK := {"careful": 0.06, "normal": 0.0, "reckless": -0.06}

const STUDY_T := [240.0, 360.0, 600.0, 900.0, 1400.0, 2000.0]
const STUDY_COST := [150, 300, 600, 1200, 2200, 4000]   # köy eğitmeniyle aynı (Progress.trainer_options)
const FAMILY_T := 120.0
const CLOSE_BOND := 60
const LIFE_MARGIN := 3.0          # ömrün son 3 yılında atlanmaz (Legacy.old_age kendi sahnesiyle gelir)

const ME_COL := Color(0.6, 0.95, 1.0)
const BAD_COL := Color(1.0, 0.45, 0.38)
const GOOD_COL := Color(0.6, 1.0, 0.7)

static var cur = null             # süren atlama
static var after: Array = []      # rapor kapanınca çalışacaklar (ertelenen konuşma, doğa seçimi)

var main: Node
var cfg := {}
var total := 0.0
var elapsed := 0.0
var speed_i := 0
var paused := false
var over := false
var ask := {}                     # ekrandaki soru: {"kind", "title", "text", "stop", "go"}
var lines: Array = []             # konsol: {"at", "text", "cat", "col"}
var doing := {}                   # ekrandaki "şu an" satırları

var _asks: Array = []
var _declined := {}
var _tasks: Array = []
var _debt := 0.0
var _acc := {}
var _flush_t := 0.0
var _hurt := 0.0
var _mis := {}
var _next_mis := 0.0
var _study := {}
var _broke_said := false
var _fam_t := 0.0
var _lost := false
var _people_t := 0.0
var _rel_t := 0.0
var _life_t := 0.0
var _shift := 0.0
var _peer := 0.0                  # antrenman rakibinin Gücü (ayda bir bakılır)
var _peer_t := 0.0
var _seen := {}
var _kin_t := 0.0
var _wars: Array = []
var _kids := 0
var _alive := {}
var _died_at := {}                # atlamada ölen tanıdık -> ne zaman
var _ready_rank := false
var _before := {}
var _stop_cb := Callable()
var stats := {"done": {}, "failed": 0, "ryo": 0, "gear": [], "jutsu": [], "wounds": 0, "broken": 0, "lost": [], "bond": 0, "pupils": {}, "deaths": [], "births": [], "wars": []}


static func pr() -> Dictionary:
	return Game.profile


static func running() -> bool:
	return cur != null and is_instance_valid(cur) and not cur.over


# ====================================================================== ayarlar (kayıtta kalır)
static func config() -> Dictionary:
	var c: Dictionary = pr().get("timeskip_cfg", {}) if pr().get("timeskip_cfg") is Dictionary else {}
	var d := {"years": 1.0, "train": 5, "missions": 3, "family": 1, "study": 1, "focus": ["", "", ""], "rank": "auto", "kind": "any", "risk": "normal", "jutsu": "", "friend": ""}
	for k in d:
		if not c.has(k):
			c[k] = d[k]
	c["years"] = float(c["years"]) if float(c["years"]) in YEARS else 1.0
	for k in SHARES:
		c[k] = clampi(int(c[k]), 0, 10)
	while share_sum(c) > 10:
		for k in SHARES:
			if share_sum(c) > 10 and int(c[k]) > 0:
				c[k] = int(c[k]) - 1
	var ts := trainables()
	var fo: Array = c["focus"] if c["focus"] is Array else []
	while fo.size() < 3:
		fo.append("")
	for i in 3:
		if not String(fo[i]) in ts:
			fo[i] = ""
	c["focus"] = fo
	if String(c["rank"]) != "auto" and not String(c["rank"]) in ranks():
		c["rank"] = "auto"
	if not String(c["kind"]) in kinds_for(String(c["rank"])):
		c["kind"] = "any"
	if not String(c["risk"]) in RISKS:
		c["risk"] = "normal"
	if String(c["jutsu"]) != "" and not String(c["jutsu"]) in study_list():
		c["jutsu"] = ""
	if String(c["friend"]) != "" and not String(c["friend"]) in close_ones():
		c["friend"] = ""
	pr()["timeskip_cfg"] = c
	return c


static func share_sum(c: Dictionary) -> int:
	var n := 0
	for k in SHARES:
		n += int(c[k])
	return n


## Bu karakterin gerçekten çalışabileceği dallar (açılmamış dal listede yok: Senjutsu sennin olmadan seçilemez)
static func trainables() -> Array:
	var p := pr()
	var known := {}
	for jid in p.get("learned", []):
		if Data.jutsu.has(jid):
			known[Mastery.branch_of(Data.jutsu[jid])] = true
	var out := ["ninjutsu", "taijutsu", "chakra", "dayaniklilik", "hiz", "shurikenjutsu", "gizlilik"]
	if has_blade():
		out.insert(2, "kenjutsu")
	if known.has("genjutsu") or LazyFx.g("Stats").has_unlock(p, "genjutsu"):
		out.append("genjutsu")
	for k in ["fuinjutsu", "iryo"]:
		if known.has(k):
			out.append(k)
	if "sage" in p.get("skills", []):
		out.append("senjutsu")
	if known.has("kuchiyose") or not (p.get("contracts", {}) as Dictionary).is_empty():
		out.append("kuchiyose")
	for e in p.get("elements", []):
		if e in KgPaths.BASE:
			out.append("el:" + String(e))
	return out


static func has_blade() -> bool:
	var G = LazyFx.g("Gear")
	for id in G.owned_ids(pr()):
		if G.item(id).has("weapon"):
			return true
	return false


static func skill_name(k: String) -> String:
	if k.begins_with("el:"):
		return Lang.f("timeskip_nature", {"el": LazyFx.g("Elements").NAMES.get(k.substr(3), k.substr(3))})
	return String(Mastery.NAMES.get(k, k))


static func skill_value(k: String) -> float:
	return Mastery.el_v(pr(), k.substr(3)) if k.begins_with("el:") else float(pr().get("mastery", {}).get(k, 0.0))


static func fight_branch() -> String:
	return "kenjutsu" if has_blade() and Mastery.get_v(pr(), "kenjutsu") > Mastery.get_v(pr(), "taijutsu") else "taijutsu"


## Üstünde çalışılan dallar -> pay (toplamı verim)
static func focus_weights(c: Dictionary) -> Dictionary:
	var fs := []
	for f in c["focus"]:
		if String(f) != "" and not f in fs:
			fs.append(f)
	if fs.is_empty():
		return _named(BALANCED)
	var out := {}
	for f in fs:
		out[f] = float(FOCUS_EFF[fs.size()]) / fs.size()
	return out


static func _named(w: Dictionary) -> Dictionary:
	var out := {}
	for k in w:
		var kk := fight_branch() if k == "@fight" else String(k)
		out[kk] = float(out.get(kk, 0.0)) + float(w[k])
	return out


## Alınabilen görev rütbeleri (köy panosunun ya da kaçak sınıfının kuralı)
static func ranks() -> Array:
	if Orgs.is_rogue():
		var order := ["C", "B", "A", "S"]
		return order.slice(0, order.find(String(Orgs.ROGUE_RANKS[Orgs.rogue_rank()][2])) + 1)
	var out := []
	for r in ["D", "C", "B", "A", "S"]:
		if r in Missions.board_limits(Progress.home())["ranks"]:
			out.append(r)
	return out


static func rank_has(r: String, kind: String) -> bool:
	if kind == "any":
		return true
	if Orgs.is_rogue():
		return ROGUE_KINDS.has(kind)
	return (KINDS[kind] as Array).any(func(p): return p in LazyFx.g("MissionGen").PATS[r])


static func kinds_for(rank: String) -> Array:
	var rs := ranks() if rank == "auto" else [rank]
	return KINDS.keys().filter(func(k): return rs.any(func(r): return rank_has(r, k)))


## Gücüne en uygun rütbe: yapabileceğin en yüksek görev
static func pick_rank(c: Dictionary) -> String:
	var rs := ranks().filter(func(r): return rank_has(r, String(c["kind"])))
	if rs.is_empty():
		rs = ranks()
	if String(c["rank"]) in rs:
		return String(c["rank"])
	var lv := float(pr().get("level", 1))
	var best := String(rs[0])
	for r in rs:
		if lv * 1.1 >= float(M_NEED[r]):
			best = String(r)
	return best


## Bir görevin tam payla süresi (dünya sn)
static func mission_time(r: String, lv := -1.0) -> float:
	if lv < 0.0:
		lv = float(pr().get("level", 1))
	return MONTH / (float(PER_MONTH[r]) * clampf(lv / 100.0, PACE_MIN, PACE_MAX))


## Görev, riskin ayarlandığı süreye göre ne kadar kısa (0..1)
static func brevity(r: String) -> float:
	return minf(1.0, mission_time(r) / float(M_TIME[r]))


static func odds(r: String, kind: String, risk: String) -> Dictionary:
	var ratio := float(pr().get("level", 1)) / float(M_NEED[r])
	var ok := clampf(0.74 + 0.25 * (ratio - 1.0) + float(R_OK[risk]), 0.25, 0.97)
	if r == "D":
		ok = maxf(ok, 0.9)
	var weak := clampf(1.0 / maxf(ratio, 0.01), 0.5, 2.5) * float(R_HURT[risk])
	if Cheats.on("god"):
		weak = 0.0
	var kh := 1.0 if kind == "any" else float(KIND_HURT[kind])
	return {"ok": ok, "hurt": minf(0.6, float(M_HURT[r]) * weak * kh * (2.0 - ok)) * sqrt(brevity(r)), "lose": minf(LOSE_MAX, float(M_LOSE.get(r, 0.0)) * weak * kh) * brevity(r)}


## Şartı tutan, hocası ya da parşömeni olan teknikler (en kolayı önce)
static func study_list() -> Array:
	var p := pr()
	var kinds := []
	if not Orgs.is_rogue():
		kinds = [Progress.home(), "taijutsu", "genjutsu", "academy"]
		if int(p.get("rank", 0)) >= 2:
			kinds.append_array(["jonin", "fuin"])
	var out := []
	for jid in Data.jutsu:
		if String(jid).begins_with("_") or jid in p["learned"]:
			continue
		var lp := String(Data.jutsu[jid].get("learn", ""))
		var taught := lp.begins_with("trainer:") and lp.substr(8) in kinds
		if (taught or (lp.begins_with("scroll") and Progress.scroll_sellable(jid))) and Progress.can_learn(jid) == "":
			out.append(jid)
	out.sort_custom(func(a, b): return int(Data.jutsu[a].get("level", 1)) < int(Data.jutsu[b].get("level", 1)))
	return out


static func study_cost(jid: String) -> int:
	return 200 if jid == "shousen" else int(STUDY_COST[clampi(int(Data.jutsu[jid].get("tier", 2)), 0, 5)])


static func study_time(jid: String) -> float:
	return float(STUDY_T[clampi(int(Data.jutsu[jid].get("tier", 2)), 0, 5)])


## Yanına gidilebilecek yakınlar: ailen, eşin, dostların
static func close_ones() -> Array:
	var fs: Dictionary = LazyFx.g("Friends").all()
	var out := fs.keys().filter(func(id): return _here(fs[id]) and (LazyFx.g("KinDrama").is_family(id) or int(fs[id].get("bond", 0)) >= 30))
	out.sort_custom(func(a, b): return int(fs[a].get("bond", 0)) > int(fs[b].get("bond", 0)))
	return out


static func _here(f: Dictionary) -> bool:
	return String(f.get("status", "")) == "" and not f.get("abducted", false)


## Antrenmanda karşına geçebilecek en güçlü ninja: köyünün (kaçaksan örgütünün) ninjaları. Kimse yoksa 0
static func partner() -> float:
	var home := Progress.home()
	var rogue := Orgs.is_rogue()
	var best := 0.0
	for p in WorldPeople.all().values():
		if float(p.get("level", 0)) <= best or p.get("missing", false) or not WorldPeople.alive(p):
			continue
		var mate: bool = (p.get("porg", false) or (WorldAkatsuki.player_leads() and WorldAkatsuki.is_member(p))) if rogue else (String(p["village"]) == home and not WorldPeople.is_rogue(p))
		if mate:
			best = float(p["level"])
	return best


## Bu rakip bu dala ne kadar kazandırır (yalnız Gücü oluşturan dallar rakibe bakar)
static func teach(k: String, lv: float, foe: float) -> float:
	return Mastery.oran(lv, foe) if k in Mastery.GUC_DAL else 1.0


static func years_left() -> float:
	return 999.0 if Cheats.on("noage") or pr().get("jubi_jinchuriki", false) else Aging.lifespan() - LIFE_MARGIN - Aging.player_years()


## Başlayamıyorsa nedeni (anahtar), başlayabiliyorsa ""
static func blocked() -> String:
	var pl = Game.player
	if pl == null or not is_instance_valid(pl) or pl.is_dead():
		return "$timeskip_block_now$"
	if not LazyFx.g("Journal").is_free() or (pr().get("orphan_start", false) and LazyFx.g("OrphanPath").active()):
		return "$timeskip_block_academy$"
	var cap = LazyFx.g("Capture")
	if String(cap.phase) != "" or bool(cap.D().get("in", false)):
		return "$timeskip_block_captive$"
	if not Missions.active().is_empty():
		return "$timeskip_block_mission$"
	if int(ChuninExam.stage) != 0 or Exams.cur != "":
		return "$timeskip_block_exam$"
	if Missions.quiet() or Game._in_fight():
		return "$timeskip_block_fight$"
	if not Kage.raid.is_empty() or not WorldAssault.live.is_empty() or not LazyFx.g("ClanPolitics").live.is_empty() or not LazyFx.g("KageSummit").live.is_empty():
		return "$timeskip_block_event$"
	if not (pr().get("kin_drama", {}) as Dictionary).is_empty() or not (LazyFx.g("Kidnap").D()["carry"] as Dictionary).is_empty():
		return "$timeskip_block_kidnap$"
	if WorldJubi.threat():
		return "$timeskip_block_jubi$"
	if TailedBeasts.mind != null:
		return "$timeskip_block_now$"
	if years_left() <= 0.1:
		return "$timeskip_block_old$"
	return ""


## Başlamadan önce gösterilen beklenti (kesin değil)
static func forecast(c: Dictionary) -> Dictionary:
	var p := pr()
	var yrs := minf(float(c["years"]), years_left())
	var secs := yrs * Aging.YEAR
	var risk := String(c["risk"])
	var r := pick_rank(c)
	var kind := String(c["kind"])
	var od := odds(r, kind, risk)
	var mul: float = Mastery.SPEED * (1.0 + LazyFx.g("Stats").skill(p, "xp")) * Exams.xp_mult() * Cheats.xp_mul(p)
	var vals := {}
	var fake := {"mastery": (p.get("mastery", {}) as Dictionary).duplicate(), "gen_bonus": p.get("gen_bonus", 0.0)}
	var peer := partner()
	const N := 24   # güçlendikçe aynı rakip daha az öğretir: parça parça hesaplanır
	for i in N:
		var lv := float(Mastery.power(fake))
		for part in [[focus_weights(c), int(c["train"]) * 0.1, peer], [_named(KIND_GAIN["fight" if kind == "any" else kind]), int(c["missions"]) * 0.1 * MISSION_GAIN, float(M_NEED[r])]]:
			for k in part[0]:
				var a: float = GAIN * secs / N * float(R_GAIN[risk]) * float(part[1]) * float(part[0][k]) * mul * teach(k, lv, float(part[2]))
				if a <= 0.0:
					continue
				if not vals.has(k):
					vals[k] = skill_value(k)
				vals[k] = float(vals[k]) + a * Mastery._rate(float(vals[k]))
				if not String(k).begins_with("el:"):
					fake["mastery"][k] = vals[k]
	var up := []
	for k in vals:
		up.append([k, skill_value(k), vals[k]])
	up.sort_custom(func(a, b): return a[2] - a[1] > b[2] - b[1])
	var pace := int(c["missions"]) * 0.1 * MONTH / mission_time(r)
	var pace2 := int(c["missions"]) * 0.1 * MONTH / mission_time(r, float(Mastery.power(fake)))   # güçlendikçe hızlanırsın
	var n_mis := secs / MONTH * (pace + pace2) * 0.5
	return {"pace": pace, "years": yrs, "age": Aging.player_years() + yrs, "power": Mastery.power(fake), "up": up, "missions": n_mis, "rank": r, "ok": od["ok"],
		"hurt": 1.0 - pow(1.0 - float(od["hurt"]), n_mis), "lose": 1.0 - pow(1.0 - float(od["lose"]), n_mis), "ryo": int(n_mis * float(od["ok"]) * int(Missions.REWARD[r][0]) * float(R_PAY[risk]))}


# ====================================================================== başlat / bitir
static func start(m: Node) -> bool:
	if running() or blocked() != "":
		return false
	Game.save_game()   # atlama yarıda kesilirse (oyun kapanırsa) buradan sürer
	var n = load("res://scripts/core/time_skip.gd").new()
	n.main = m
	n.cfg = config().duplicate(true)
	n.name = "TimeSkip"
	cur = n
	after = []
	Game.set_meta("time_skip", true)
	m.add_child(n)
	return true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	total = minf(float(cfg["years"]), years_left()) * Aging.YEAR
	_rel_t = LazyFx.g("WorldRelations").TURN * randf_range(0.4, 1.1)
	_life_t = randf_range(120.0, 360.0)
	_wars = LazyFx.g("WorldRelations").wars_of(Progress.home())
	_kids = (pr().get("children", []) as Array).size()
	_ready_rank = next_rank_ready() != ""
	_before = {"power": int(pr().get("level", 1)), "mastery": (pr().get("mastery", {}) as Dictionary).duplicate(), "el": (pr().get("el_mastery", {}) as Dictionary).duplicate(), "age": Aging.player_years(),
		"kage": _kages(), "bond": _bonds()}
	if pr().has("assault"):
		(WorldAssault.D()["plan"] as Dictionary).erase("asked")
	_note_alive()
	say(Lang.f("timeskip_log_start", {"span": LazyFx.g("TimeSkipMenu").span_text(total / Aging.YEAR)}), Color(1, 0.85, 0.45))


static func _kages() -> Dictionary:
	var d := {}
	for v in Kage.GREAT:
		d[v] = String(Kage.kage_name(v))
	return d


static func _bonds() -> Dictionary:
	var fs: Dictionary = LazyFx.g("Friends").all()
	var d := {}
	for id in fs:
		d[id] = int(fs[id].get("bond", 0))
	return d


func _process(delta: float) -> void:
	if over or paused or not ask.is_empty():
		return
	if not _asks.is_empty():
		ask = _asks.pop_front()
		LazyFx.g("TimeSkipMenu").show_ask()
		return
	_debt = minf(_debt + delta * RATE * float(SPEEDS[speed_i]), STEP * 24.0)
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < BUDGET_US:
		if not _tasks.is_empty():
			var c: Callable = _tasks.pop_front()
			if c.is_valid():
				c.call()
			if not _asks.is_empty():
				break
			continue
		if elapsed >= total:
			if not _mis.is_empty():   # süre görevin ortasında doldu: yapılan kısım kadar ihtimalle biter (kısa atlama da görev getirir)
				var m := _mis
				_mis = {}
				if randf() < 1.0 - float(m["left"]) / float(m["dur"]):
					_resolve(m)
				return
			finish("done")
			return
		if _debt < STEP:
			break
		_debt -= STEP
		_step(minf(STEP, total - elapsed))


## Oyuncu durdurdu / süre doldu / dünya artık atlanamaz
func finish(why: String, cb := Callable()) -> void:
	if over:
		return
	_month_say()
	over = true
	_tasks.clear()
	_flush()
	_stamps()
	if not _study.is_empty():
		pr()["timeskip_study"] = {"id": _study["id"], "left": _study["left"]}
	if pr().has("assault"):
		var plan: Dictionary = WorldAssault.D()["plan"]
		if plan.has("asked"):   # sorusu cevapsız kaldı: dönüşte hazırlanacak zamanı olsun
			plan.erase("asked")
			plan["at"] = Aging.clock() + 180.0
	Game.remove_meta("time_skip")
	# yıllar aç ve uykusuz geçmedi; Kage'nin bekleyen isteğinin süresi dönüşte baştan başlar
	pr()["ate_t"] = Aging.clock()
	pr()["uyku_t"] = Aging.clock()
	var CL = LazyFx.g("ClanLead")
	if not (CL.lead().get("req", {}) as Dictionary).is_empty():
		CL.lead()["req"]["until"] = Aging.clock() + CL.SEASON
	var pl = Game.player
	if Game.world and Game.world.env:
		Game.world.env.time_of_day = fmod(float(Game.world.env.time_of_day) + elapsed / float(Game.world.env.DAY_LENGTH), 1.0)
	# atlama sırasında ölen kişinin sahnede kalmış bedeni silinir
	for id in WorldPeople._active.keys():
		var w = WorldPeople._active[id]
		var b = w.get_ref() if w is WeakRef else null
		if b != null and is_instance_valid(b) and not WorldPeople.alive(WorldPeople.get_p(String(id))):
			b.queue_free()
	var fr = LazyFx.g("Friends")
	for g in ["talkers", "fighters"]:
		for n in get_tree().get_nodes_in_group(g):
			if is_instance_valid(n) and String((fr.all().get(String(n.get_meta("friend_id", "")), {}) as Dictionary).get("status", "")) == "öldü":
				n.queue_free()
	# cenazesi atlama sırasında kalkmış olanlar: dönüşte ulak yalnız son bir ay içinde ölenler için gelir
	for id in _died_at:
		if elapsed - float(_died_at[id]) > Aging.YEAR / 12.0 and fr.all().has(id) and not fr.is_rogue(fr.all()[id]) and not fr.all()[id].has("died_t"):
			fr.all()[id]["died_t"] = Time.get_unix_time_from_system()
			fr.all()[id]["epitaph"] = fr.EPITAPHS.pick_random()
			fr.inst()._bury(id, false)
	pl.apply_profile_stats()
	pl.hp = pl.max_hp
	pl.chakra = pl.max_chakra
	pl.rebuild_model()   # geçen yıllar yüzünde (Limbs.apply yeni modele kendi tikinde işler)
	Hud.objective_changed()
	if elapsed > Aging.YEAR * 0.1:
		LazyFx.g("Journal").add(Lang.f("timeskip_journal", {"span": LazyFx.g("TimeSkipMenu").span_text(elapsed / Aging.YEAR), "power": int(_before["power"]), "power2": int(pr().get("level", 1)), "n": missions_done()}), "milestone")
	if cb.is_valid():
		after.append(cb)
	if Mastery.el_bekliyor(pr()):
		after.append(func(): Menus._pick_element(null))   # ertelenen chakra doğası seçimi
	Game.save_game()
	LazyFx.g("TimeSkipMenu").report(self, why)
	queue_free()


func missions_done() -> int:
	var n := 0
	for r in stats["done"]:
		n += int(stats["done"][r])
	return n


## Rapor için: ustalık artışları [ad, önce, sonra]
func growth() -> Array:
	var out := []
	for k in Mastery.KEYS:
		var a := float(_before["mastery"].get(k, 0.0))
		var b := skill_value(k)
		if b - a >= 0.1:
			out.append([skill_name(k), a, b])
	for e in KgPaths.BASE:
		var a := float(_before["el"].get(e, 0.0))
		var b := skill_value("el:" + e)
		if b - a >= 0.1:
			out.append([skill_name("el:" + e), a, b])
	out.sort_custom(func(x, y): return x[2] - x[1] > y[2] - y[1])
	return out


func new_kages() -> Array:
	var now := _kages()
	return now.keys().filter(func(v): return now[v] != _before["kage"][v])


# ====================================================================== konsol
static func say(text: String, col := ME_COL, cat := "me") -> void:
	if cat == "me" and running():
		cur._line(Lang.t(text), cat, col)


## NotifyLog.add buraya da yazar (dünya haberleri, afişler, dost haberleri)
static func on_log(shown: String, cat: String, col: Color) -> void:
	if running():
		cur._line(shown, cat, col)


func _line(text: String, cat: String, col: Color) -> void:
	if not lines.is_empty() and lines[-1]["text"] == text:
		return
	if cat == "news":   # her zirvede aynen tekrarlanan duyuru bir kez yazılsın
		var last := float(_seen.get(text, -1e9))
		_seen[text] = elapsed
		if elapsed - last < 1200.0:
			return
	lines.append({"at": elapsed, "text": text, "cat": cat, "col": col})
	if lines.size() > 1500:
		lines.pop_front()
	LazyFx.g("TimeSkipMenu").console_add(lines[-1])


# ====================================================================== büyük olay: dur ve sor
func _ask(kind: String, title: String, text: String, stop := Callable(), go := Callable()) -> void:
	_asks.append({"kind": kind, "title": title, "text": text, "stop": stop, "go": go})


func answer(stop: bool) -> void:
	var a := ask
	ask = {}
	if a.is_empty():
		return
	if stop:
		_asks.clear()
		finish("stop", a["stop"])
	elif (a["go"] as Callable).is_valid():
		(a["go"] as Callable).call()


## Hud.dialog atlama sürerken buraya düşer: seçenek yoksa konsola yazılır, varsa sorulur
static func on_dialog(title: String, text: String, options: Array) -> void:
	if not running():
		return
	if options.is_empty() or cur._declined.has(Lang.src(title)):
		cur._line(Lang.tf("timeskip_said", {"who": title, "text": text}), "important", Color(1, 0.85, 0.5))
		return
	cur._ask("choice", title, text, func(): Hud.dialog(title, text, options), func(): cur._declined[Lang.src(title)] = true)


## Oyuncu Kage iken köyünde darbe günü (ClanPolitics._coup)
static func on_coup(vid: String, c: String) -> void:
	var CP = LazyFx.g("ClanPolitics")
	cur._ask("coup", "$timeskip_ask_coup$", Lang.f("timeskip_ask_coup_text", {"clan": CP.cn(c)}),
		func():
			CP.rec(vid, c)["plot"] = 1
			CP.rec(vid, c)["plot_at"] = Aging.clock() + 60.0,
		func(): CP._abstract(vid, c))


# ====================================================================== bir adım
func _step(dt: float) -> void:
	elapsed += dt
	pr()["clock"] = Aging.clock() + dt   # age_lag'e dokunulmaz: yaş da tam işler
	_shift += dt
	var b := Aging.body()
	b["mus"] = maxf(0.0, float(b["mus"]) - dt * 0.000017)
	_player(dt)
	_tasks.append(func(): LazyFx.g("WorldNews").tick(dt))
	_tasks.append(func(): WorldDay.tick(dt))
	_tasks.append(_assault.bind(dt))
	_tasks.append(func(): LazyFx.g("VillageRise").tick(dt))
	_tasks.append(func(): LazyFx.g("KageSummit").tick(dt))
	_tasks.append(_politics.bind(dt))
	_tasks.append(func(): LazyFx.g("ClanFolk").tick(dt))
	_tasks.append(func(): LazyFx.g("ClanLead").tick(dt))
	_tasks.append(func(): LazyFx.g("Mulk").tick(dt))
	_tasks.append(func(): Kage.skip_tick(dt))
	_tasks.append(func(): LazyFx.g("PlayerOrg").tick(dt))
	_tasks.append(func(): LazyFx.g("RogueJobs").tick(dt))
	_people_t -= dt
	if _people_t <= 0.0:
		_people_t += WorldPeople.TICK
		_tasks.append(func(): LazyFx.g("Friends").inst().get_parent().get_node("WorldPeople").world_tick())
		_tasks.append(func(): WorldDay.sync_deaths())   # ölen tanıdığın dünya kaydı aileden ÖNCE kapanır
		_tasks.append(func(): LazyFx.g("WorldKin").world_tick(WorldPeople.TICK))
		_tasks.append(func(): LazyFx.g("Adoption").world_tick(WorldPeople.TICK))
		_tasks.append(func(): LazyFx.g("WorldAmbition").world_tick())
		_tasks.append(_pump)
		_tasks.append(func(): LazyFx.g("Capture").npc_tick())
		_tasks.append(_check_world)
	_rel_t -= dt
	if _rel_t <= 0.0:
		_rel_t = LazyFx.g("WorldRelations").TURN * randf_range(0.8, 1.2)
		_tasks.append(_relations)
	_tasks.append(_friends.bind(dt))


func _pump() -> void:
	var WA = LazyFx.g("WorldAmbition")
	WA.pump()
	if not WA._work.is_empty():
		_tasks.push_front(_pump)


func _politics(dt: float) -> void:
	var CP = LazyFx.g("ClanPolitics")
	CP.tick(dt)
	if not CP._q.is_empty():
		_tasks.push_front(_politics.bind(0.0))


## Vakti gelen köy saldırısı: kendi köyün ya da bulunduğun köyse durup sorulur, değilse dünya kendi çözer
func _assault(dt: float) -> void:
	if not pr().has("assault"):
		return
	var pl: Dictionary = WorldAssault.D()["plan"]
	if pl.is_empty() or Aging.clock() < float(pl["at"]) or pl.get("asked", false):
		return
	var vid := String(pl["vid"])
	var p: Dictionary = WorldPeople.get_p(String(pl["who"]))
	if p.is_empty() or not WorldPeople.alive(p) or not (vid == Progress.home() or WorldAssault._player_in(vid)):
		WorldAssault.tick(dt)
		return
	pl["asked"] = true
	var here: bool = WorldAssault._player_in(vid)
	_ask("attack", Lang.f("timeskip_ask_attack", {"village": WorldPeople.vname(vid)}), Lang.f("timeskip_ask_attack_text", {"who": Lang.who(p), "power": int(p["level"]), "village": WorldPeople.vname(vid)}),
		func():
			pl.erase("asked")
			pl["at"] = Aging.clock() + 180.0
			if not here:
				var v: Dictionary = Game.village(vid)
				var at := Game.from_map(Vector2(float(v["x"]), float(v["y"])))
				pr()["waypoint"] = [at.x, at.y, at.z, WorldPeople.vname(vid)]
				pr()["track"] = "waypoint",
		func():
			WorldAssault._abstract(p, pl, 1.0, {})
			WorldAssault.D()["plan"] = {})


func _relations() -> void:
	var WR = LazyFx.g("WorldRelations")
	WR.turn()
	var now: Array = WR.wars_of(Progress.home())
	for v in now:
		if not v in _wars:
			stats["wars"].append(v)
			_ask("war", "$timeskip_ask_war$", Lang.f("timeskip_ask_war_text", {"home": WorldPeople.vname(Progress.home()), "foe": WorldPeople.vname(v)}))
	_wars = now


## Yakınların durumu, On Kuyruk, ömür
func _check_world() -> void:
	if over:
		return
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in _alive:
		var f: Dictionary = fs.get(id, {})
		if String(f.get("status", "")) != "öldü":
			continue
		stats["deaths"].append(Lang.who(f))
		_died_at[id] = elapsed
		if _alive[id]:
			_ask("death", Lang.f("timeskip_ask_death", {"who": Lang.who(f)}), "$timeskip_ask_death_text$")
	_note_alive()
	if WorldJubi.threat():
		say("$timeskip_log_jubi$", BAD_COL)
		finish("jubi")


func _note_alive() -> void:
	_alive = {}
	var fs: Dictionary = LazyFx.g("Friends").all()
	for id in fs:
		if String(fs[id].get("status", "")) != "öldü":
			_alive[id] = LazyFx.g("KinDrama").is_family(id) or int(fs[id].get("bond", 0)) >= CLOSE_BOND


func _friends(dt: float) -> void:
	var Fr = LazyFx.g("Friends")
	var fr = Fr.inst()
	_kin_t += dt
	if _kin_t >= 20.0:
		LazyFx.g("Kin").tick(_kin_t)
		_kin_t = 0.0
	pr()["grad_t"] = float(pr().get("grad_t", 700.0)) - dt
	var due := float(pr().get("baby_due", 0.0))
	var born := due > 0.0 and Time.get_unix_time_from_system() + _shift >= due
	_life_t -= dt
	if float(pr()["grad_t"]) > 0.0 and _life_t > 0.0 and not born:
		if _shift >= 60.0:
			_stamps()
		return
	_stamps()
	if float(pr()["grad_t"]) <= 0.0:
		pr()["grad_t"] = Fr.GRAD_EVERY * randf_range(0.8, 1.3)
		fr.graduation()
	if _life_t <= 0.0:
		_life_t = randf_range(240.0, 480.0)
		if not Fr.all().is_empty():
			fr._life_event()
			LazyFx.g("Lineage").step()
			_check_world()
	if born and Fr.spouse_id() != "":
		var k: Dictionary = Fr.birth()
		if not k.is_empty():
			stats["births"].append(Lang.who(k))
			_ask("birth", "$timeskip_ask_birth$", Lang.f("timeskip_ask_birth_text", {"who": Lang.who(k)}))


## Dostlar / çocuklar gerçek saat damgası tutar (dönüş anı, doğum, iyileşme): geçen süre kadar geriye çekilir
const STAMPS := ["away", "inj_away", "job_until", "last_talk", "last_flirt", "since", "born", "last_meal", "last_walk", "last_train", "last_lesson", "baby_due", "birth_wait", "until", "t0",
	"kin_lesson", "kin_bento", "last_share", "last_meet", "last_job", "last_seen_t", "free_t", "rinne_next", "limb_evt", "home_hug_t", "home_meal_t", "next_lesson", "mind_fail_t", "ransom", "raid", "siege", "t"]
const NO_STAMP := ["world_people", "look", "gear", "journal", "slots", "learned", "mastery", "timeskip_cfg", "mis_recent", "seed"]


func _stamps() -> void:
	if _shift <= 0.0:
		return
	_shift_in(pr(), _shift, 0)
	_shift = 0.0


static func _shift_in(v: Variant, by: float, depth: int, every := false) -> void:
	if depth > 7:
		return
	if v is Dictionary:
		for k in v:
			var x = v[k]
			if (x is float or x is int) and float(x) > 1.5e9:
				if every or String(k) in STAMPS:
					v[k] = float(x) - by
			elif (x is Dictionary or x is Array) and not String(k) in NO_STAMP:
				_shift_in(x, by, depth + 1, String(k) in ["orphan_cd", "last"])   # değerleri kişi / tür başına damga
	elif v is Array:
		for x in v:
			if x is Dictionary or x is Array:
				_shift_in(x, by, depth + 1)


# ====================================================================== oyuncunun günleri
func _share(k: String) -> float:
	return int(cfg[k]) * 0.1


func _player(dt: float) -> void:
	var limbs: Dictionary = pr().get("limbs", {})
	if not limbs.is_empty():
		LazyFx.g("Limbs").tick(Game.player, dt)
	if not _month.is_empty() and elapsed - float(_month["at"]) >= MONTH:
		_month_say()
	_family(dt)
	if _hurt > 0.0:
		_hurt -= dt
		doing = {"hurt": _hurt}
		if _hurt <= 0.0:
			say("$timeskip_log_recovered$", GOOD_COL)
		return
	doing = {}
	var gain := GAIN * dt * float(R_GAIN[cfg["risk"]])
	if _share("train") > 0.0:
		var w := focus_weights(cfg)
		_peer_t -= dt
		if _peer_t <= 0.0:
			_peer_t = MONTH
			_peer = partner()
		_add(w, gain * _share("train"), _peer)
		Aging.train(dt * _share("train") * 0.00004)
		doing["train"] = w.keys()
	_missions(dt, gain)
	_study_tick(dt)
	_flush_t += dt
	if _flush_t >= FLUSH:
		_flush()


func _add(w: Dictionary, amount: float, foe: float) -> void:
	var lv := float(pr().get("level", 1))
	for k in w:
		_acc[k] = float(_acc.get(k, 0.0)) + amount * float(w[k]) * teach(k, lv, foe)


func _flush() -> void:
	_flush_t = 0.0
	for k in _acc:
		var a := skill_value(k)
		if String(k).begins_with("el:"):
			Mastery.gain_el(pr(), String(k).substr(3), _acc[k])
		else:
			Mastery.gain(pr(), k, _acc[k])
		var v := skill_value(k)
		if int(v) > int(a):
			say(Lang.f("timeskip_log_mastery", {"skill": skill_name(k), "n": int(v)}))
	_acc = {}
	if not _ready_rank and next_rank_ready() != "":
		_ready_rank = true
		say(Lang.f("timeskip_log_promotion", {"rank": next_rank_ready()}), Color(1, 0.8, 0.4))


## Sıradaki rütbenin başvuru şartı tuttu mu (sınavın kendisi atlanmaz, oynanır)
static func next_rank_ready() -> String:
	if Orgs.is_rogue():
		return ""
	var lv := int(pr().get("level", 1))
	var md: Dictionary = pr().get("missions_done", {})
	var n := func(r: String) -> int: return int(md.get(r, 0))
	match int(pr().get("rank", 0)):
		1: return "Chūnin" if lv >= 30 and n.call("D") >= 8 and n.call("C") >= 4 else ""
		2: return "Jōnin" if lv >= 90 and n.call("B") >= 6 and n.call("A") >= 4 else ""
		3: return "ANBU" if lv >= 130 and n.call("A") >= 8 and n.call("S") >= 2 else ""
	return ""


# ---------------------------------------------------------------------- görevler
func _broken() -> bool:
	var d: Dictionary = pr().get("limbs", {})
	return d.values().any(func(e): return String(e.get("s", "")) == "broken")


func _missions(dt: float, gain: float) -> void:
	var sh := _share("missions")
	if sh <= 0.0:
		return
	if _mis.is_empty() and _broken():
		doing["wait"] = true
		return
	var t := dt * sh
	while t > 0.0:   # güçlü ninja bir adımda birden çok görev bitirebilir
		if _mis.is_empty():
			_mis = _new_mission()
			_mis["quick"] = float(_mis["dur"]) / sh < QUICK
			_mis["pace"] = MONTH * sh / float(_mis["dur"])
			if not _mis["quick"]:
				say(Lang.f("timeskip_log_mission", {"rank": _mis["r"], "title": _mis["t"]}), Color(1.0, 0.92, 0.45))
		var use := minf(t, float(_mis["left"]))
		t -= use
		_mis["left"] = float(_mis["left"]) - use
		_add(_named(KIND_GAIN[_mis["k"]]), gain * use / dt * MISSION_GAIN, float(M_NEED[_mis["r"]]))
		Aging.train(use * 0.00002)
		doing["mission"] = _mis
		if float(_mis["left"]) > 0.001:
			break
		var m := _mis
		_mis = {}
		_resolve(m)
		if _hurt > 0.0 or _broken():
			break


## Kısa görevler: ay ay tek satır (ayda 10 D-rank konsolu doldurup dünya haberlerini gömmesin)
var _month := {}


func _month_add(r: String) -> void:
	if not _month.is_empty() and String(_month["r"]) != r:
		_month_say()
	if _month.is_empty():
		_month = {"r": r, "n": 0, "m": 0, "ryo": 0, "at": elapsed}


func _month_say() -> void:
	if _month.is_empty():
		return
	var q := _month
	_month = {}
	if int(q["n"]) + int(q["m"]) > 0:
		say(Lang.f("timeskip_log_month", {"rank": q["r"], "n": int(q["n"]), "m": int(q["m"]), "ryo": int(q["ryo"])}), GOOD_COL if int(q["n"]) >= int(q["m"]) else BAD_COL)


func _new_mission() -> Dictionary:
	var r := pick_rank(cfg)
	var kind := String(cfg["kind"])
	if Orgs.is_rogue():
		if kind == "any":
			kind = ROGUE_KINDS.keys().pick_random()
		return {"r": r, "k": kind, "t": (ROGUE_KINDS[kind] as Array).pick_random(), "left": mission_time(r), "dur": mission_time(r)}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var MG = LazyFx.g("MissionGen")
	var want: Array = KINDS[kind] if rank_has(r, kind) else []
	var sp := {}
	for i in 40:
		sp = MG._one(Progress.home(), r, rng)
		if not sp.is_empty() and (want.is_empty() or String(sp["p"]) in want):
			break
	var k := "fight"
	for x in KINDS:
		if String(sp.get("p", "camp")) in KINDS[x]:
			k = x
	return {"r": r, "k": k, "t": sp.get("t", ""), "left": mission_time(r), "dur": mission_time(r)}


func _resolve(m: Dictionary) -> void:
	var r := String(m["r"])
	var risk := String(cfg["risk"])
	var od := odds(r, String(m["k"]), risk)
	var ok := randf() < float(od["ok"])
	var quick: bool = m.get("quick", false)
	if quick:
		_month_add(r)
		_month["n" if ok else "m"] += 1
	if ok:
		var before := int(pr().get("ryo", 0))
		Progress.add_ryo(int(int(Missions.REWARD[r][0]) * float(R_PAY[risk]) * randf_range(0.9, 1.1)))
		stats["ryo"] = int(stats["ryo"]) + int(pr()["ryo"]) - before
		pr()["missions_done"][r] = int(pr()["missions_done"].get(r, 0)) + 1
		stats["done"][r] = int(stats["done"].get(r, 0)) + 1
		if quick:
			_month["ryo"] += int(pr()["ryo"]) - before
		if Orgs.is_rogue():
			Orgs.rogue_job_done({"rank": r}, true)
		else:
			Missions._rep(Progress.home(), int(Missions.REP_GAIN[r]))
		_teach(r)
		if not quick:
			say(Lang.f("timeskip_log_mission_done", {"rank": r, "title": m["t"], "ryo": int(pr()["ryo"]) - before}), GOOD_COL)
		if randf() < float(Missions.GEAR_CHANCE[r]) * 0.4 * sqrt(brevity(r)):
			var G = LazyFx.g("Gear")
			var gid: String = G.random_reward(int(Missions.RANK_IDX[r]) + 1)
			if gid != "" and not G.item(gid).is_empty():
				G.grant(pr(), gid)
				stats["gear"].append(G.item(gid)["name"])
				say(Lang.f("timeskip_log_gear", {"item": G.item(gid)["name"]}), GOOD_COL)
	else:
		stats["failed"] = int(stats["failed"]) + 1
		if not quick:
			say(Lang.f("timeskip_log_mission_failed", {"rank": r, "title": m["t"]}), BAD_COL)
	if not _lost and randf() < float(od["lose"]) and _lose_limb():
		return
	var hp := float(od["hurt"]) / (2.0 - float(od["ok"])) * (1.0 if ok else 2.0)
	if randf() < hp:
		_wound(r)


## Görev, yanındaki genin takımına da tecrübe kazandırır (jōnin ve üstü). Tempo Güçle hızlandığı için görev başına pay
## kısalığın kareköküyle azalır (yaralanmadaki ölçü): çok görev yine çok kazandırır, ama takım bir mevsimde chūnin olmaz.
func _teach(r: String) -> void:
	if Orgs.is_rogue():
		return
	var part := sqrt(brevity(r))
	var F = LazyFx.g("Friends")
	var bond := func() -> int:
		return PupilSquad.ids().reduce(func(n, id): return n + int(F.all().get(id, {}).get("bond", 0)), 0)
	if PupilSquad.comes_on(r):
		var b0: int = bond.call()
		for id in PupilSquad.ids():
			var f: Dictionary = F.all().get(id, {})
			if PupilSquad._in_team(f) and not (stats["pupils"] as Dictionary).has(id):
				stats["pupils"][id] = float(f.get("pupil_lv", 6.0))
		PupilSquad.reward(r, part)
		stats["bond"] = int(stats["bond"]) + int(bond.call()) - b0
		PupilSquad._check_grad()   # chūnin olanlar ayrılır; hepsi ayrılınca köy yeni üç genin verir
	for id in F.party_ids():
		var f: Dictionary = F.all()[id]
		if f.get("student", false) and randf() < part:
			F.student_mission(f, r)


const P_NAME := {"arm_l": "$combat_left_arm$", "arm_r": "$combat_right_arm$", "leg_l": "$combat_left_leg$", "leg_r": "$combat_right_leg$"}
const P_LOST := {"arm_l": "$combat_lost_left_arm$", "arm_r": "$combat_lost_right_arm$", "leg_l": "$combat_lost_left_leg$", "leg_r": "$combat_lost_right_leg$"}
const P_LOG := {"arm_l": "$combat_i_lost_my_left_arm$", "arm_r": "$combat_i_lost_my_right_arm$", "leg_l": "$combat_i_lost_my_left_leg$", "leg_r": "$combat_i_lost_my_right_leg$"}


func _free_part() -> String:
	var ps := P_NAME.keys().filter(func(k): return not (pr().get("limbs", {}) as Dictionary).has(k))
	return String(ps.pick_random()) if not ps.is_empty() else ""


func _set_limb(part: String, kind: String) -> void:
	if not pr().has("limbs"):
		pr()["limbs"] = {}
	pr()["limbs"][part] = {"s": kind, "t": LazyFx.g("Limbs").BREAK_T if kind == "broken" else 0.0}
	pr()["limb_evt"] = Time.get_unix_time_from_system()


func _wound(r: String) -> void:
	if r != "D" and randf() < 0.25:
		var part := _free_part()
		if part != "":
			_set_limb(part, "broken")
			_hurt = 300.0
			stats["broken"] = int(stats["broken"]) + 1
			say(Lang.f("timeskip_log_broken", {"part": P_NAME[part]}), BAD_COL)
			return
	_hurt = randf_range(90.0, 185.0)
	stats["wounds"] = int(stats["wounds"]) + 1
	say(Lang.f("timeskip_log_wounded", {"n": maxi(1, int(round(_hurt / Aging.YEAR * 52.0)))}), BAD_COL)


## Nadir: A / S görevinde kol ya da bacak kaybı (hastanede protez takılır). Bir atlamada en çok bir kez.
func _lose_limb() -> bool:
	var part := _free_part()
	if part == "" or (pr().get("limbs", {}) as Dictionary).values().any(func(e): return String(e.get("s", "")) in ["lost", "prost", "puppet"]):
		return false
	_lost = true
	_set_limb(part, "lost")
	_hurt = 420.0
	stats["lost"].append(P_NAME[part])
	LazyFx.g("Journal").add(P_LOG[part], "milestone")
	say(P_LOST[part], BAD_COL)
	_ask("limb", P_LOST[part], "$timeskip_ask_limb_text$")
	return true


# ---------------------------------------------------------------------- jutsu çalışması
func _study_tick(dt: float) -> void:
	var sh := _share("study")
	if sh <= 0.0:
		return
	if _study.is_empty():
		if _study_wait > 0.0:
			_study_wait -= dt
			return
		var ls := study_list()
		var rich := ls.filter(func(j): return study_cost(j) <= int(pr().get("ryo", 0)))
		if rich.is_empty():
			_study_wait = 120.0
			if not _broke_said:
				_broke_said = true
				say("$timeskip_log_study_none$" if ls.is_empty() else "$timeskip_log_study_poor$", Color(1, 0.75, 0.5))
			return
		var jid := String(cfg["jutsu"]) if String(cfg["jutsu"]) in rich else String(rich[0])
		var old: Dictionary = pr().get("timeskip_study", {})   # önceki atlamada yarım kalan çalışma
		_study = {"id": jid, "left": float(old.get("left", 0.0)) if String(old.get("id", "")) == jid else study_time(jid), "dur": study_time(jid)}
		say(Lang.f("timeskip_log_study", {"jutsu": Data.jutsu[jid]["name"]}))
	_study["left"] = float(_study["left"]) - dt * sh
	doing["study"] = _study
	if float(_study["left"]) > 0.0:
		return
	var id := String(_study["id"])
	_study = {}
	pr().erase("timeskip_study")
	var cost := study_cost(id)
	if int(pr().get("ryo", 0)) < cost or Progress.can_learn(id) != "":
		return
	if Progress.learn(id, false):
		Progress.add_ryo(-cost)
		stats["jutsu"].append(Data.jutsu[id]["name"])
		say(Lang.f("timeskip_log_learned", {"jutsu": Data.jutsu[id]["name"], "ryo": cost}), Color(0.5, 0.85, 1.0))


var _study_wait := 0.0


# ---------------------------------------------------------------------- yakınlarla geçen zaman
func _family(dt: float) -> void:
	_fam_t += dt * _share("family")
	if _fam_t < FAMILY_T:
		return
	_fam_t = 0.0
	var ids := close_ones()
	if ids.is_empty():
		return
	var id := String(cfg["friend"]) if String(cfg["friend"]) in ids else String(ids.pick_random())
	var f: Dictionary = LazyFx.g("Friends").all()[id]
	var b := int(f.get("bond", 0))
	if b >= 100 and String(cfg["friend"]) == "":
		var low := ids.filter(func(x): return int(LazyFx.g("Friends").all()[x].get("bond", 0)) < 100)
		if not low.is_empty():
			id = String(low.pick_random())
			f = LazyFx.g("Friends").all()[id]
			b = int(f.get("bond", 0))
	LazyFx.g("Friends").add_bond(id, 5, true)
	stats["bond"] = int(stats["bond"]) + int(f["bond"]) - b
	say(Lang.f("timeskip_log_family", {"who": Lang.who(f), "bond": int(f["bond"])}), Color(1.0, 0.6, 0.8))
