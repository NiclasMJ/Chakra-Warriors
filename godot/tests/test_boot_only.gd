extends Node
## Açılış sonuna varıldı mı: bitince hemen çıkar (takılma tekrarı için)
func _ready() -> void:
	Game.boot_log("TEST: yükleme bitti")
	get_tree().quit()
