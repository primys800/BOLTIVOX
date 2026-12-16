extends RefCounted
class_name BoltRound
var data: Dictionary
var active: Array = []
var reserve: Array = []
var protected_letters: Array = []
var removed: Dictionary = {}
var slots: int = 2
var capacity: int = 5
var completed: int = 0
var next_word: int = 0
var status: String = "playing"
var by_id: Dictionary = {}

func _init(level: Dictionary, count: int = 2):
	data = level
	slots = clampi(count,2,4)
	for b in data.bolts:
		by_id[b.id] = b
	fill()

func fill():
	while active.size() < slots and next_word < data.words.size():
		var word: String = data.words[next_word]
		var filled: Array = []
		filled.resize(word.length())
		filled.fill(false)
		active.append({"word":word,"filled":filled})
		next_word += 1

func put(c: String) -> bool:
	for frame in active:
		for i in range(frame.word.length()):
			if not frame.filled[i] and frame.word.substr(i,1) == c:
				frame.filled[i] = true
				return true
	return false

func settle():
	var changed := true
	while changed:
		changed = false
		for i in range(active.size()-1,-1,-1):
			if not active[i].filled.has(false):
				active.remove_at(i)
				completed += 1
				changed = true
		fill()
		for pool in [reserve, protected_letters]:
			var i := 0
			while i < pool.size():
				if put(pool[i]):
					pool.remove_at(i)
					changed = true
				else:
					i += 1

func check():
	if reserve.size() >= capacity:
		status = "lost"
	elif completed == data.words.size() and removed.size() == data.bolts.size():
		status = "won"

func wave() -> int:
	var result := 9999
	for b in data.bolts:
		if not removed.has(b.id):
			result = mini(result,int(b.wave))
	return -1 if result == 9999 else result

func available(id: String) -> bool:
	if status != "playing" or not by_id.has(id) or removed.has(id):
		return false
	var b: Dictionary = by_id[id]
	if int(b.wave) != wave():
		return false
	for dep in b.blockedBy:
		if not removed.has(dep):
			return false
	return true

func needed(letter: String) -> bool:
	for frame in active:
		for i in range(frame.word.length()):
			if not frame.filled[i] and frame.word.substr(i,1) == letter:
				return true
	return false

func collect(id: String) -> bool:
	removed[id] = true
	for c in String(by_id[id].letter):
		if not put(c):
			reserve.append(c)
		settle()
	check()
	return true

func tap(id: String) -> bool:
	return collect(id) if available(id) else false

func magnet(id: String) -> bool:
	if status != "playing" or not by_id.has(id) or removed.has(id):
		return false
	var b: Dictionary = by_id[id]
	if int(b.wave) != wave() or not needed(b.letter):
		return false
	return collect(id)

func clear_reserve() -> bool:
	if status != "playing" or reserve.is_empty():
		return false
	protected_letters.append_array(reserve)
	reserve.clear()
	settle()
	check()
	return true

func rescue() -> bool:
	if status != "lost":
		return false
	status = "playing"
	return clear_reserve()

func expand_reserve() -> bool:
	if status != "playing" or capacity >= 6:
		return false
	capacity += 1
	return true

func expand_words() -> bool:
	if status != "playing" or slots >= 4:
		return false
	slots += 1
	settle()
	check()
	return true

func apply(action: String) -> bool:
	match action:
		"@slot": return expand_reserve()
		"@word": return expand_words()
		"@clear": return clear_reserve()
		"@rescue": return rescue()
	if action.begins_with("@magnet:"):
		return magnet(action.substr(8))
	return tap(action)
