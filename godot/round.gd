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
var ever_reserved := false
var next_word: int = 0
var status: String = "playing"
var by_id: Dictionary = {}

func _init(level: Dictionary, count: int = 2):
	data = level.duplicate(true)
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
			ever_reserved=true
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
	if action.begins_with("@shuffle:"):
		var plan=JSON.parse_string(action.substr(9))
		return apply_shuffle(plan) if plan is Dictionary else false
	if action.begins_with("@hammer:"):
		return hammer(int(action.substr(8)))
	return tap(action)

# A copy of the exact logical state, used for bounded solution checks. No player inventory is copied.
func clone_round() -> BoltRound:
	var copy:=BoltRound.new(data,slots)
	copy.active=active.duplicate(true)
	copy.reserve=reserve.duplicate()
	copy.protected_letters=protected_letters.duplicate()
	copy.removed=removed.duplicate()
	copy.capacity=capacity
	copy.completed=completed
	copy.ever_reserved=ever_reserved
	copy.next_word=next_word
	copy.status=status
	return copy

# Returns a concrete winning continuation, or [] if the bounded search cannot find one.
# A rejected search does not establish that the puzzle is impossible.
func continuation(attempts: int=24) -> Array:
	if status!="playing":return []
	var rng:=RandomNumberGenerator.new()
	rng.seed=123761+removed.size()*139+reserve.size()*17
	for trial in range(attempts):
		var sim:=clone_round()
		var result: Array=[]
		while sim.status=="playing":
			var opts: Array=[]
			var best: float=-10000.0
			var choice: String=""
			for b in sim.data.bolts:
				if not sim.available(b.id):continue
				var score: float=0.0
				for c in String(b.letter):
					if sim.needed(c):score+=12.0
				for frame in sim.active:
					if frame.filled.count(false)==1 and frame.word.contains(b.letter):score+=8.0
				for child in sim.data.bolts:
					if sim.removed.has(child.id) or not child.blockedBy.has(b.id):continue
					var missing: int=0
					for dep in child.blockedBy:
						if not sim.removed.has(dep):missing+=1
					if missing==1:
						score+=2.0
						if sim.needed(child.letter):score+=4.0
				score+=rng.randf()*float(3+trial%5*4)
				if score>best:
					best=score
					choice=b.id
				opts.append(b.id)
			if opts.is_empty():break
			if trial==0:
				for id in data.get("solution",[]):
					if opts.has(id):
						choice=id
						break
			if not sim.tap(choice):break
			result.append(choice)
		if sim.status=="won":return result
	return []

func apply_shuffle(plan: Dictionary) -> bool:
	if status!="playing" or plan.size()<2:return false
	var before: Array=[]
	var after: Array=[]
	for id in plan:
		if not by_id.has(id) or removed.has(id) or int(by_id[id].wave)!=wave():return false
		before.append(String(by_id[id].letter))
		after.append(String(plan[id]))
	before.sort()
	after.sort()
	if before!=after:return false
	for id in plan:by_id[id].letter=String(plan[id])
	return true

func shuffle_plan() -> Dictionary:
	if status!="playing":return {}
	var ids: Array=[]
	var letters: Array=[]
	for b in data.bolts:
		if not removed.has(b.id) and int(b.wave)==wave():
			ids.append(b.id)
			letters.append(b.letter)
	if ids.size()<2:return {}
	for trial in range(16):
		var shuffled:=letters.duplicate()
		shuffled.shuffle()
		if shuffled==letters:continue
		var plan: Dictionary={}
		for i in range(ids.size()):plan[ids[i]]=shuffled[i]
		var sim:=clone_round()
		if sim.apply_shuffle(plan) and not sim.continuation(12).is_empty():return plan
	return {}

func hammer(plate: int) -> bool:
	if status!="playing":return false
	var ids: Array=[]
	for b in data.bolts:
		if int(b.plate)==plate and not removed.has(b.id) and int(b.wave)==wave():
			if not available(b.id):return false
			ids.append(b.id)
	if ids.is_empty():return false
	for id in ids:
		removed[id]=true
		for c in String(by_id[id].letter):
			if not put(c):protected_letters.append(c)
			settle()
	check()
	return true

func safe_hammer(plate: int) -> bool:
	var sim:=clone_round()
	if not sim.hammer(plate):return false
	return sim.status=="won" or not sim.continuation(24).is_empty()
