## The reading-time rule (GDD §10): every timed text stays up max(its timer, (1 s + 0.3 s × words) × Line
## display time). BBCode tags don't count as words.
class_name ReadingTime
extends RefCounted


static func words(text: String) -> int:
	var re := RegEx.new()
	re.compile("\\[[^\\]]*\\]")
	var plain: String = re.sub(text, " ", true)
	var n: int = 0
	for w: String in plain.split(" ", false):
		for part: String in w.split("\n", false):
			if part.strip_edges() != "":
				n += 1
	return n


static func seconds(text: String, timer: float, line_time: float = 1.0) -> float:
	return maxf(timer, (1.0 + 0.3 * float(words(text))) * line_time)
