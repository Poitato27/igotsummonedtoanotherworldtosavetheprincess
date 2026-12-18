## Playable build: the tutorial night, the 3D board layout and picking, unit models (stand-ins and the
## model contract checker) and the themed night screen.
extends GutTest

var cs: ContentSet = preload("res://data/run1_content.tres")


func _fight(ns: NightState) -> FightResult:
	var setup: FightSetup = ns.ready_up()
	assert_not_null(setup)
	var sim := CombatSim.new(setup)
	while not sim.is_over():
		sim.step()
	ns.finish_fight(sim.result)
	return sim.result


## Moves a unit from the bench to the first free back-row hex.
func _bench_to_board(ns: NightState, id: StringName) -> bool:
	for sl: int in ns.bench.size():
		if ns.bench[sl] != null and ns.bench[sl].data.id == id:
			for c: int in 7:
				var h: int = Hex.index(Vector2i(c, 7))
				if not ns.board.has(h):
					return ns.move(NightState.Zone.BENCH, sl, NightState.Zone.BOARD, h)
	return false


func _ids(ns: NightState) -> Array:
	return ns.shop.map(func(u: UnitData) -> String: return String(u.id) if u != null else "-")


# ---------------------------------------------------------------- tutorial

func test_tutorial_options_survive_a_save() -> void:
	var o: NightOptions = Tutorial.options()
	var back: NightOptions = NightOptions.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	assert_true(back.tutorial)
	assert_eq(Array(back.forced_tonight), Array(o.forced_tonight))
	assert_eq(back.forced_shops.size(), 3)
	assert_eq(Array(back.forced_shops[1]), Array(o.forced_shops[1]))


func test_tutorial_shops_are_fixed() -> void:
	var o: NightOptions = Tutorial.options()
	var ns := NightState.new(cs, o)
	assert_eq(_ids(ns), Array(o.forced_shops[0]), "first shop")
	assert_false(ns.tonight.has(ns.partner), "the partner is never in the shop")
	ns.buy(0)
	ns.buy(1)
	ns.buy(2)
	_fight(ns)
	assert_eq(_ids(ns), Array(o.forced_shops[1]), "shop after fight 1")
	ns.reroll()
	assert_eq(_ids(ns), Array(o.forced_shops[2]), "the tutorial reroll")


func test_tutorial_first_three_fights_are_won() -> void:
	var ns := NightState.new(cs, Tutorial.options())
	ns.buy(0)
	ns.buy(1)
	ns.buy(2)
	assert_true(_fight(ns).won(), "fight 1")
	ns.buy(0)
	assert_true(_bench_to_board(ns, &"castle_archer"))
	ns.level_up()
	ns.reroll()
	assert_true(_fight(ns).won(), "fight 2")
	assert_true(_fight(ns).won(), "fight 3 (no buys)")


func test_tutorial_walkthrough() -> void:
	var ns := NightState.new(cs, Tutorial.options())
	var t := Tutorial.new()
	t.begin(ns)
	assert_true(t.blocks("reroll", "prep"), "welcome step: only A")
	t.next()
	t.next()
	assert_eq(t.current().wait, "buy:0")
	assert_false(t.blocks("confirm", "prep"))
	assert_true(t.blocks("ready", "prep"))
	ns.buy(0)
	assert_true(t.update(ns, false))
	ns.buy(1)
	assert_true(t.update(ns, false), "second Hilde")
	t.next()
	ns.buy(2)
	assert_true(t.update(ns, false), "Nell")
	t.next()
	assert_eq(t.current().wait, "fight")
	assert_false(t.blocks("ready", "prep"))
	assert_true(t.update(ns, true))
	_fight(ns)
	t.next()
	ns.buy(0)
	assert_true(t.update(ns, false), "third Hilde makes a 2 star")
	t.next()
	assert_eq(t.current().wait, "board:castle_archer")
	assert_true(_bench_to_board(ns, &"castle_archer"))
	assert_true(t.update(ns, false), "Nell on the board")
	assert_true(ns.reroll())
	assert_true(t.update(ns, false), "reroll")
	assert_true(t.update(ns, true), "second fight")
	t.next()
	assert_eq(t.current().mode, "midnight")
	t.next()
	t.next()
	assert_true(t.done())
	assert_false(t.blocks("reroll", "prep"), "free play after the guide")


func test_tutorial_text_names_the_buttons() -> void:
	var t := Tutorial.new()
	t.index = 7
	assert_string_contains(t.text(true), "R2")
	assert_string_contains(t.text(false), "Space")


# ---------------------------------------------------------------- 3D board

func test_hex_layout_is_one_meter_hexes() -> void:
	var a: Vector3 = Board3D.hex_pos(Hex.index(Vector2i(2, 5)))
	for n: int in Hex.neighbors(Hex.index(Vector2i(2, 5))):
		assert_almost_eq(a.distance_to(Board3D.hex_pos(n)), 1.7320508, 0.001, "neighbors are sqrt(3) m apart")
	assert_true(Board3D.hex_pos(Hex.index(Vector2i(3, 7))).z > 0.0, "your side is near the camera")
	assert_true(Board3D.bench_pos(0).z > Board3D.hex_pos(Hex.index(Vector2i(0, 7))).z, "the bench is in front of the board")


func test_mouse_picks_the_hex_and_bench_under_it() -> void:
	var b := Board3D.new()
	add_child_autofree(b)
	await wait_process_frames(1)
	for i: int in [Hex.index(Vector2i(0, 4)), Hex.index(Vector2i(3, 5)), Hex.index(Vector2i(6, 7)), Hex.index(Vector2i(4, 1))]:
		var hit: Dictionary = b.pick(b.to_screen(Board3D.hex_pos(i)))
		assert_eq(hit["zone"], "board")
		assert_eq(hit["index"], i)
	var bh: Dictionary = b.pick(b.to_screen(Board3D.bench_pos(5)))
	assert_eq(bh["zone"], "bench")
	assert_eq(bh["index"], 5)


func test_board_and_bench_are_on_screen_above_the_shop() -> void:
	var b := Board3D.new()
	add_child_autofree(b)
	await wait_process_frames(1)
	var vp: Vector2 = b.get_viewport().get_visible_rect().size
	var scale: float = vp.y / 800.0
	for i: int in [Hex.index(Vector2i(0, 0)), Hex.index(Vector2i(6, 0)), Hex.index(Vector2i(0, 7)), Hex.index(Vector2i(6, 7))]:
		var p: Vector2 = b.to_screen(Board3D.hex_pos(i))
		assert_between(p.y, 0.0, 652.0 * scale, "hex %d is on screen above the shop" % i)
	for s: int in [0, 8]:
		assert_lt(b.to_screen(Board3D.bench_pos(s)).y, 652.0 * scale, "bench slot %d is above the shop bar" % s)


# ---------------------------------------------------------------- unit models

func test_painted_units_use_their_painting_or_a_shield_token() -> void:
	assert_true(UnitModel.painted, "the painted look is on (3D models dropped)")
	for u: UnitData in cs.units:
		var m := UnitModel.new()
		add_child_autofree(m)
		m.setup(u, 2, false)
		assert_false(m.real_model)
		var sp: Sprite3D = m.find_child("Paint", true, false) as Sprite3D
		assert_not_null(sp, "%s has a sprite" % u.id)
		if ResourceLoader.exists(UnitModel.PAINT_DIR % String(u.id)) and not UnitModel.NOT_FULL_BODY.has(u.id):
			assert_eq(sp.texture.resource_path, UnitModel.PAINT_DIR % String(u.id))
		elif UnitModel.NOT_FULL_BODY.has(u.id):
			assert_eq(sp.texture.resource_path, "", "%s: cut-off painting uses the shield token on the field" % u.id)
		assert_gt(m.top_height, 1.0)
		m.play("attack", 0.5)
		m.play("die")
		assert_true(m.dead)
	assert_true(ResourceLoader.exists(UnitModel.PAINT_DIR % "knight_commander"), "Isolde has her painting")


func test_every_unit_gets_its_real_model() -> void:
	UnitModel.painted = false
	for u: UnitData in cs.units:
		var m := UnitModel.new()
		add_child_autofree(m)
		m.setup(u, 2, false)
		assert_true(m.real_model, "%s loads art/units3d/%s/%s.glb, not the stand-in" % [u.id, u.id, u.id])
		assert_gt(m.top_height, 1.5)
		m.play("attack", 0.5)
		m.play("die")
		assert_true(m.dead)
	for e: UnitData in cs.enemy_templates + cs.elite_templates:
		var em := UnitModel.new()
		add_child_autofree(em)
		em.setup(e, 1, true, Color.RED)
		assert_true(em.enemy)
	UnitModel.painted = true


func test_model_check_on_a_stand_in() -> void:
	UnitModel.painted = false
	var m := UnitModel.new()
	add_child_autofree(m)
	m.setup(cs.enemy_templates[0], 1, true, Color.RED)   # enemies still use stand-ins
	assert_false(m.real_model)
	m.get_node("Rig").scale = Vector3.ONE
	var rig: Node3D = m.get_node("Rig")
	rig.scale = Vector3.ONE
	var problems: String = "\n".join(UnitModelCheck.check(rig, "big"))
	assert_string_contains(problems, "No skeleton")
	assert_string_contains(problems, "No animations")
	assert_false(problems.contains("Height"), problems)
	assert_false(problems.contains("Origin"), problems)
	UnitModel.painted = true


func test_model_check_passes_a_model_that_follows_the_contract() -> void:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.6, 1.75, 0.4)
	mi.mesh = box
	mi.position = Vector3(0, 0.875, 0)
	root.add_child(mi)
	var sk := Skeleton3D.new()
	for bone: String in UnitModelCheck.BONES:
		sk.add_bone(bone)
	root.add_child(sk)
	var ap := AnimationPlayer.new()
	var lib := AnimationLibrary.new()
	for a: String in UnitModelCheck.ANIMS:
		lib.add_animation(a, Animation.new())
	ap.add_animation_library("", lib)
	root.add_child(ap)
	assert_eq(UnitModelCheck.check(root).size(), 0, "\n".join(UnitModelCheck.check(root)))
	mi.position = Vector3(0, 1.2, 0)
	assert_string_contains("\n".join(UnitModelCheck.check(root)), "Origin")
	root.free()


# ---------------------------------------------------------------- night screen

func _screen(o: NightOptions) -> NightScreen:
	NightScreen.saving = false
	NightScreen.pending_options = o
	var scene: NightScreen = load("res://scenes/night/night_screen.tscn").instantiate()
	add_child_autofree(scene)
	return scene


func test_tutorial_screen_guides_and_blocks() -> void:
	var ns: NightScreen = _screen(Tutorial.options())
	await wait_process_frames(2)
	assert_not_null(ns.tutorial)
	ns._enter_prep()
	assert_true(ns._tutor_box.visible, "the guide shows in prep")
	assert_true(ns._tutorial_blocks("reroll"))
	assert_true(ns._msg_box.visible, "a hint says what to do")
	ns._tutor_next()
	ns._tutor_next()
	ns.prep.point_at_shop(3)
	assert_true(ns._tutorial_blocks("confirm"), "only the card the guide points at")
	ns.prep.point_at_shop(0)
	assert_false(ns._tutorial_blocks("confirm"))
	assert_eq(ns._shop.highlight, "card0")
	ns.prep.confirm()
	assert_eq(ns.tutorial.index, 3, "buying Hilde moved the guide on")
	NightScreen.saving = true


func test_every_combo_fits_1280x800() -> void:
	var st: Settings = Settings.current()
	var keep: Vector2i = Vector2i(st.ui_scale, st.text_size)
	for c: Vector2i in Settings.allowed_combos():
		st.ui_scale = c.x
		st.text_size = c.y
		var o := NightOptions.setup(2)
		o.run_seed = 4
		var ns: NightScreen = _screen(o)
		await wait_process_frames(1)
		ns._enter_prep()
		ns._apply_look()
		await wait_process_frames(2)
		var tag: String = "UI %d%% / text %d%%" % [c.x, c.y]
		for box: Control in [ns._traits_box, ns._info_box]:
			var r: Rect2 = box.get_global_rect()
			assert_lte(r.end.y, 652.0, "%s: %s ends above the shop" % [tag, box.name])
			assert_lte(r.end.x, 1280.0, tag)
		var stage: Control = ns._stage_info.get_parent().get_parent()
		assert_lte(stage.get_global_rect().end.x, 1280.0, tag + ": stage bar fits")
		var lf: Font = ns._legend.get_theme_font("font")
		var lw: float = lf.get_string_size(ns._legend.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ns._legend.get_theme_font_size("font_size")).x
		assert_lte(lw, 1252.0, tag + ": legend fits")
		ns.queue_free()
		await wait_process_frames(1)
	st.ui_scale = keep.x
	st.text_size = keep.y
	NightScreen.saving = true


func test_every_real_model_follows_the_contract() -> void:
	var all: Array[UnitData] = cs.units.duplicate()
	all.append_array(cs.recruits)
	all.append_array(cs.cut_units)
	for u: UnitData in all:
		var path: String = UnitModel.MODEL_DIR % [String(u.id), String(u.id)]
		assert_true(ResourceLoader.exists(path), "model file for %s" % u.id)
		if not ResourceLoader.exists(path):
			continue
		var inst: Node = (load(path) as PackedScene).instantiate()
		add_child_autofree(inst)
		var problems: PackedStringArray = UnitModelCheck.check(inst, "romance" if u.is_romance() else "unit")
		assert_eq(problems.size(), 0, "%s: %s" % [u.id, "; ".join(problems)])


func test_purse_income_and_run1_hides_level_up() -> void:
	var o := NightOptions.new()
	o.run_number = 1
	var ns := NightState.new(cs, o)
	var inc: Vector2i = ns.next_fight_income()
	assert_eq(inc.x, cs.config.gold_per_fight, "lose pays the fight gold")
	assert_eq(inc.y, cs.config.gold_per_fight + cs.config.gold_per_win, "win adds the win gold")
	assert_eq(ns.level_ups_allowed(), 0, "run 1 has no Level Up (the pennant hides)")


func test_bond_text_is_one_format() -> void:
	var dc: DayConfig = load("res://data/day_content.tres").config
	var her: UnitData = null
	for u: UnitData in cs.units:
		if u.is_romance() and u.romance_no == 1:
			her = u
	assert_not_null(her)
	assert_eq(BondRules.bar_text(dc, her, 36), "Heart 1 · 36 / 100")
	assert_eq(BondRules.run_text(dc, 14), "+14 this run (max 40)")
