## One seed formula for every random stream (GDD §8b):
## stream seed = hash(run_seed, stream_id, night, fight, retry_index); night_seed = hash(run_seed, night).
class_name RngStreams
extends RefCounted

enum Stream {
	TONIGHTS_UNITS = 1,
	SHOP = 2,
	WAVES = 3,
	NIGHT_EFFECT = 4,
	ENEMY_TYPE = 5,
	MIDNIGHT_BONUS = 6,
	RELICS = 7,
	EVENTS = 8,
	COMBAT = 9,
	LAST_NIGHT = 10,
	ASKS = 11,
}


static func stream_seed(run_seed: int, stream_id: int, night: int, fight: int, retry_index: int = 0) -> int:
	return DetHash.hash_ints([run_seed, stream_id, night, fight, retry_index])


static func night_seed(run_seed: int, night: int) -> int:
	return DetHash.hash_ints([run_seed, night])


static func make(run_seed: int, stream_id: int, night: int, fight: int, retry_index: int = 0) -> Pcg32:
	var s: int = stream_seed(run_seed, stream_id, night, fight, retry_index)
	return Pcg32.new(s, stream_id)
