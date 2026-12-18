## GUT pre-run hook (.gutconfig.json): the shared Game.profile is a player past the tutorial (no tutorial run,
## no tips, every buy open), as most tests expect. tests/unit/test_tutorial.gd makes its own new players.
extends GutHookScript


func run() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var g: Node = tree.root.get_node_or_null("Game") if tree != null else null
	var p: Variant = g.get("profile") if g != null else null
	if p is Profile:
		(p as Profile).guided = false
		(p as Profile).castle_built = true
		(p as Profile).tutorial_done = true
