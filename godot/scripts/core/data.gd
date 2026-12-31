extends Node
## Statik oyun verisi (autoload "Data"). Jutsu/klan/eşya tabloları research/ JSON'larından derlenmiş data/*.json'dan yüklenir.

const RANKS := ["$talk_academy_student$", "Genin", "Chūnin", "Jōnin", "ANBU", "$misc_kage_candidate$", "Kage"]

var jutsu = {}
var clans = {}
var items = {}
var skills = {}   # yetenek ağacı: {branches, nodes, sp_per_level, ...}


func _ready() -> void:
	for pair in [["jutsu", "res://data/jutsu.json"], ["clans", "res://data/clans.json"], ["items", "res://data/items.json"], ["skills", "res://data/skills.json"]]:
		if FileAccess.file_exists(pair[1]):
			var d = JSON.parse_string(FileAccess.get_file_as_string(pair[1]))
			if d != null:
				set(pair[0], d)
	for k in LegendPaths.EXTRA_JUTSU:   # efsane yollarının veri dosyasında olmayan teknikleri
		if not jutsu.has(k):
			jutsu[k] = LegendPaths.EXTRA_JUTSU[k].duplicate(true)
			jutsu[k]["id"] = k
	LazyFx.g("Modlar").jutsu_ekle(jutsu)   # oyuncunun kendi jutsuları
	bind_text()


## Betikte tanımlı tekniklerin anlamı: Türkçesi "meaning", İngilizcesi "name_en" (veri dosyasındakiler zaten anahtar)
func bind_text() -> void:
	for id in jutsu:
		var e = jutsu[id]
		if e is Dictionary and String(e.get("meaning", "")) != "" and String(e.get("name_en", "")) != "" and not Lang.has_token(String(e["meaning"])):
			e["meaning"] = Lang.pick(String(e["meaning"]), String(e["name_en"]))
	LazyFx.g("JuinForms").desc_sync()


func xp_for_level(lv: int) -> int:
	# yumuşak eğri: düşman ve görev XP'si de seviyeyle büyüdüğü için yüksek seviyeler tıkanmaz
	return int(40.0 + 11.0 * pow(lv, 1.55))   # Sv.10 ~430, Sv.24 ~1.5k, Sv.50 ~4.6k, Sv.99 ~13.5k
