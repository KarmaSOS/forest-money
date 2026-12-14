extends RefCounted
## Memutar animasi ikon item (kalau item punya icon_frames) pada TextureRect / Sprite2D.
## Dipakai di hotbar, tangan player, dan pop up info. Ikon tanpa frame tetap diam.

static func attach(target: Node, item: ItemData) -> void:
	if target == null or item == null or item.icon_frames.size() < 2:
		return
	var old: Node = target.get_node_or_null("IconAnimator")
	if old != null:
		old.queue_free()
	var timer := Timer.new()
	timer.name = "IconAnimator"
	timer.wait_time = 1.0 / maxf(item.icon_fps, 1.0)
	timer.autostart = true
	target.add_child(timer)
	var step: Array[int] = [0]
	timer.timeout.connect(func() -> void:
		step[0] = (step[0] + 1) % item.icon_frames.size()
		target.set("texture", item.icon_frames[step[0]]))
