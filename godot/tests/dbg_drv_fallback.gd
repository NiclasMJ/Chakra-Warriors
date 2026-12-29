extends Node
## Sürücü geri dönüşü: durum geçişleri (önceki kayıt yerine gerçek logs/ klasörü okunur; yalnız durum mantığı)
func _ready() -> void:
	var k: String = Game.DRV_FALLBACK_KEY
	var old = Game.settings.get(k, null)
	print("ONCEKI uzunluk ", Game._prev_log_text().length(), " | menü: ", Game._prev_log_text().find("menü açıldı") >= 0, " | d3d12: ", Game._prev_log_text().find("| d3d12 |") >= 0)
	for c in [["d3d12", "", 0], ["d3d12", "d3d12", 0], ["d3d12", "d3d12", 3], ["vulkan", "vulkan", 0], ["vulkan", "", 1], ["vulkan", "", 2], ["vulkan", "vulkan", 2]]:
		Game.settings[k] = c[2]
		var r = Game._d3d12_fallback(c[0], c[1])
		print("GECIS ", c, " -> '", r, "' durum ", Game.settings[k])
	if old == null:
		Game.settings.erase(k)
	else:
		Game.settings[k] = old
	Game._save_settings_now()
	get_tree().quit()
