extends Node2D

# Ringkasan akhir hari (settlement malam): log terjual otomatis, pengeluaran dipotong,
# lalu lanjut ke hari berikutnya atau ke ending.

var _result: Dictionary = {}

func _ready() -> void:
	_result = DayCycle.settle_night()
	if int(_result["revenue"]) > 0:
		AudioManager.play_sfx("coin")
	_show_report(_result)


func _show_report(result: Dictionary) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	
	var lines: Array[String] = []
	lines.append("day %d finished" % result["day"])
	lines.append("logs sold: %d  (+%d)" % [result["logs"], result["revenue"]])
	lines.append("mandatory expense: -%d" % result["mandatory"])
	if result["random"] > 0:
		lines.append("%s: -%d" % [result["random_event"], result["random"]])
	lines.append("gold: %d" % result["final_gold"])
	if not result["survived"]:
		lines.append("cannot afford expenses!")
	
	var report := Label.new()
	report.text = "\n".join(lines)
	report.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	report.add_theme_font_size_override("font_size", 28)
	layer.add_child(report)
	report.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	report.offset_top = 30.0


func _on_button_pressed() -> void:
	var ending: String = _result.get("ending", "")
	if ending != "":
		DayCycle.finish_game(ending)
		return
	
	DayCycle.begin_next_day()
	GameManager.go_back()
