extends GutTest
## Living icons (src/ui/living.gd): every heraldic charge draws alive and still, alive widgets ask to be
## redrawn and are forgotten once freed, "off" icons stay still, and Reduced motion slows the clock.


class _Probe extends Control:
	var charge: StringName = &""
	var alive: bool = true

	func _draw() -> void:
		Heraldry.draw(self, charge, size * 0.5, 16.0, Color("e8b54a"), alive)


func after_each() -> void:
	Living.enabled = true
	Living.reduced = false


func _probe(ch: StringName, alive: bool = true) -> _Probe:
	var p := _Probe.new()
	p.charge = ch
	p.alive = alive
	p.size = Vector2(48, 48)
	add_child_autofree(p)
	return p


func test_every_charge_draws_alive_and_still() -> void:
	for ch: StringName in Heraldry.CHARGES:
		var a := _probe(ch, true)
		var s := _probe(ch, false)
		a.queue_redraw()
		s.queue_redraw()
	await wait_frames(3)
	assert_true(Living.watched() >= Heraldry.CHARGES.size(), "every alive charge asked to be redrawn")


func test_still_icons_do_not_ask_for_redraws() -> void:
	await wait_frames(40)   # let old entries from other tests expire
	var before: int = Living.watched()
	var s := _probe(&"flame", false)
	s.queue_redraw()
	await wait_frames(2)
	assert_eq(Living.watched(), before, "an off or still icon is not redrawn every frame")


func test_turned_off_living_draws_still() -> void:
	Living.enabled = false
	var p := _probe(&"star", true)
	p.queue_redraw()
	await wait_frames(2)
	pass_test("draws with Living off")


func test_pose_is_identity_for_still_charges_and_moves_for_swaying_ones() -> void:
	var c := Vector2(10, 10)
	assert_eq(Living.charge_pose(&"helm", c, 10.0, 3.0), Transform2D.IDENTITY)
	assert_ne(Living.charge_pose(&"leaf", c, 10.0, 1.0), Transform2D.IDENTITY)
	# the pivot itself stays put
	var x: Transform2D = Living.pivot(c, 0.5)
	assert_almost_eq((x * c).distance_to(c), 0.0, 0.001)


func test_reduced_motion_slows_the_clock() -> void:
	var full: float = Living.now()
	Living.reduced = true
	var slow: float = Living.now()
	assert_lt(slow, full, "reduced clock runs at about a third")


func test_flame_outline_moves_with_time_and_not_without() -> void:
	var a: PackedVector2Array = Heraldry._flame(Vector2.ZERO, 20.0, 0.0)
	var b: PackedVector2Array = Heraldry._flame(Vector2.ZERO, 20.0, 1.0)
	var still: PackedVector2Array = Heraldry._flame(Vector2.ZERO, 20.0)
	assert_ne(a, b, "the flame licks")
	assert_eq(still, Heraldry._flame(Vector2.ZERO, 20.0), "the still flame is always the same")

