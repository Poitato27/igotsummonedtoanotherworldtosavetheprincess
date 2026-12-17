## M6 part 2: heart scenes in pages, what she remembers (Heart 4 ask line and worry, Heart 5 recall) (GDD §7).
extends GutTest

const K = preload("res://tests/fight_test_kit.gd")

const ROMANCE: Array[String] = ["knight_commander", "court_mage", "merc_captain", "royal_physician",
	"flame_spellblade", "gate_warden", "wildfire_scout", "winter_duchess"]

var cs: ContentSet
var dc: DayContent


func before_all() -> void:
	cs = K.run1()
	dc = load("res://data/day_content.tres")


func test_every_heart_has_a_scene_in_pages() -> void:
	for id: String in ROMANCE:
		for h: int in range(1, 6):
			var k: String = "chat_%s_heart%d" % [id, h]
			var pages: PackedStringArray = ChatBook.scene_pages(k)
			assert_gt(pages.size(), 1, "%s has a scene in pages" % k)
			for p: String in pages:
				assert_false(p.contains("{"), "%s: every placeholder is filled" % k)
				assert_false(p.contains("[ADULT"), "%s: the adult mark never shows" % k)
				assert_lt(p.split(" ", false).size(), 170, "%s: a page fits the panel" % k)


func test_step_chats_have_no_scene() -> void:
	assert_eq(ChatBook.scene_pages("chat_elven_ranger_step1").size(), 0)


func test_adult_text_takes_the_marks_place() -> void:
	var pages: PackedStringArray = ChatBook.scene_pages("chat_knight_commander_heart3", {}, "PACK TEXT")
	assert_true("\n".join(pages).contains("PACK TEXT"))


func test_fade_to_black_stays_on_its_page() -> void:
	for p: String in ChatBook.scene_pages("chat_knight_commander_heart4"):
		assert_ne(p.strip_edges(), "[Fade to black.]", "Fade to black is never a page on its own")


func test_heart4_worry_main_when_none_heard() -> void:
	assert_eq(ChatBook.heart4_worry(&"knight_commander", {}), "iron_rain")


func test_heart4_worry_most_heard_and_tie() -> void:
	assert_eq(ChatBook.heart4_worry(&"knight_commander", {"worries": {"storm": 2, "holy_night": 1}}), "storm")
	assert_eq(ChatBook.heart4_worry(&"knight_commander", {"worries": {"storm": 1, "holy_night": 1}}), "iron_rain", "tie: her main worry")
	var txt: String = ChatBook.scene_text("chat_knight_commander_heart4", {"worries": {"storm": 2}})
	assert_true(txt.contains(str(WritingTable.find("heart4_worry.csv", "key", "h4w_knight_commander_storm")["text"])))


func test_heart4_sentence() -> void:
	var general: String = str(WritingTable.find("heart_lines.csv", "key", "knight_commander_h4_general")["text"])
	assert_eq(ChatBook.heart4_sentence(&"knight_commander", {}), general)
	var s: String = ChatBook.heart4_sentence(&"knight_commander", {"asks": {"3": 2, "1": 2}})
	assert_true(s.contains("won with me in the front row"), "tie: the lower template")
	var view: Dictionary = ChatBook.view("chat_knight_commander_heart4", cs, {"asks": {"3": 1}})
	assert_true(str(view["text"]).begins_with(s.substr(0, 3)), "her Heart 4 sentence comes first")
	assert_true(str(view["text"]).contains("won with me still standing"))


func test_heart5_recall_by_heart2_reply() -> void:
	var a: String = str(WritingTable.find("heart_lines.csv", "key", "knight_commander_h5_recall_a")["text"])
	var b: String = str(WritingTable.find("heart_lines.csv", "key", "knight_commander_h5_recall_b")["text"])
	assert_true(ChatBook.scene_text("chat_knight_commander_heart5", {}).contains(a))
	assert_true(ChatBook.scene_text("chat_knight_commander_heart5", {"h2": 1}).contains(b))


func test_profile_memory_round_trip() -> void:
	var p := Profile.new()
	p.remember(&"court_mage", "asks", "2")
	p.remember(&"court_mage", "asks", "2")
	p.remember(&"court_mage", "worries", "storm")
	p.remember_heart2(&"court_mage", 1)
	p.remember_heart2(&"court_mage", 0)
	var q: Profile = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	var m: Dictionary = ChatBook.memory(&"court_mage", q)
	assert_eq(int(m["asks"]["2"]), 2)
	assert_eq(int(m["worries"]["storm"]), 1)
	assert_eq(int(m["h2"]), 1, "the first Heart 2 reply is kept")


func test_run_memory_adds_and_folds() -> void:
	var p := Profile.new()
	var run: RunState = RunState.start(cs, dc, p, &"knight_commander", 7)
	run.ask_log.append(1)
	run.worry_log.append("storm")
	var back: RunState = RunState.from_dict(cs, dc, JSON.parse_string(JSON.stringify(run.to_dict())))
	assert_eq(back.ask_log, [1] as Array[int])
	var m: Dictionary = ChatBook.memory(&"knight_commander", p, back)
	assert_eq(int(m["asks"]["1"]), 1, "this run counts while it runs")
	assert_eq(ChatBook.memory(&"court_mage", p, back)["asks"], {}, "only for your partner")
	back.fold_memory(p)
	assert_eq(int(ChatBook.memory(&"knight_commander", p)["worries"]["storm"]), 1)
	assert_eq(back.worry_log.size(), 0)
