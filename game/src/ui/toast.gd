## A short note on a parchment slip that fades out ("You need 3 more gold.").
class_name Toast
extends PeriodPanel


static func show_text(host: Control, text: String, at: Vector2 = Vector2(-1, -1)) -> void:
	for c: Node in host.get_children():
		if c is Toast:
			c.queue_free()
	var t := Toast.new()
	t.radius = 10.0
	t.pad = Vector4(18, 10, 18, 10)
	var l := Period.label(text, Period.SMALL, Period.INK, Period.BOLD_FONT)
	t.add_child(l)
	host.add_child(t)
	t.reset_size()
	var pos: Vector2 = at
	if pos.x < 0.0:
		pos = Vector2((host.size.x - t.size.x) * 0.5, host.size.y * 0.5 - 150.0)
	t.position = pos
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = t.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(t, "modulate:a", 0.0, 0.5)
	tw.tween_callback(t.queue_free)
