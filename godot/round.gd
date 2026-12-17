extends RefCounted
class_name BoltRound
const NORMAL=0
const ICE=1
const DOUBLE=2
const JOKER=3
const LOCK=4
const COLOR_LOCK=5
const HIDDEN=6
const SPRING=7
const CHAIN=8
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

func lock_met(b: Dictionary) -> bool:
	for dep in b.get("unlock_after",[]):
		if not removed.has(dep):return false
	var key: String=b.get("color_key","")
	if key!="" and not removed.has(key):return false
	return completed>=int(b.get("unlock_words",0))

func exposed(id: String) -> bool:
	if not by_id.has(id) or removed.has(id):return false
	var b: Dictionary=by_id[id]
	if int(b.wave)!=wave() or not lock_met(b):return false
	for dep in b.get("blockedBy",[]):
		if not removed.has(dep):return false
	return true

func available(id: String) -> bool:
	return status=="playing" and exposed(id)

# Ordinary workshop levels may expose a screw while the original blocker is
# still hanging from another pin. The live scene MUST check its actual position
# before using this permission. Ranked replays retain the deterministic route.
func swing_available(id: String) -> bool:
	if data.get("figure","")!="gear" or status!="playing" or not by_id.has(id) or removed.has(id):return false
	var b: Dictionary=by_id[id]
	if int(b.wave)!=wave() or not lock_met(b):return false
	if int(b.get("kind",NORMAL))==HIDDEN and not exposed(id):return false
	return true

func tap_swing(id: String) -> bool:
	return collect(id) if swing_available(id) else false

func needed(letter: String) -> bool:
	for frame in active:
		for i in range(frame.word.length()):
			if not frame.filled[i] and frame.word.substr(i,1) == letter:
				return true
	return false

# A wildcard owns one backing letter. If a different letter is chosen, swap the
# backing letter with a remaining donor, preserving the full campaign multiset.
func joker_offer(id: String) -> Dictionary:
	var b: Dictionary=by_id[id]
	var own: String=b.letter
	if needed(own):return {"letter":own,"donor":"","index":-1}
	for frame in active:
		for i in range(frame.word.length()):
			if frame.filled[i]:continue
			var c: String=frame.word.substr(i,1)
			for donor in data.bolts:
				if donor.id==id or removed.has(donor.id):continue
				var at: int=String(donor.letter).find(c)
				if at>=0:return {"letter":c,"donor":donor.id,"index":at}
	return {"letter":own,"donor":"","index":-1}

func resolve_letters(id: String) -> String:
	var b: Dictionary=by_id[id]
	if int(b.get("kind",NORMAL))!=JOKER:return b.letter
	var offer:=joker_offer(id)
	if offer.donor!="":
		var donor: Dictionary=by_id[offer.donor]
		var old: String=donor.letter
		var at: int=offer.index
		donor.letter=old.substr(0,at)+String(b.letter)+old.substr(at+1)
		b.letter=offer.letter
	return b.letter

func helps(id: String) -> bool:
	if not by_id.has(id) or removed.has(id):return false
	var b: Dictionary=by_id[id]
	var letters: String=joker_offer(id).letter if int(b.get("kind",NORMAL))==JOKER else b.letter
	for c in letters:
		if needed(c):return true
	return false

func collect(id: String, protected: bool=false) -> bool:
	if status!="playing" or not by_id.has(id) or removed.has(id):return false
	var letters:=resolve_letters(id)
	removed[id]=true
	# Both letters on a double screw form one transaction; check loss only at end.
	for c in letters:
		if not put(c):
			if protected:protected_letters.append(c)
			else:
				reserve.append(c)
				ever_reserved=true
		settle()
	if not protected:check()
	return true

func tap(id: String) -> bool:
	return collect(id) if available(id) else false

func magnet(id: String) -> bool:
	if status!="playing" or not by_id.has(id) or removed.has(id):return false
	var b: Dictionary=by_id[id]
	if int(b.wave)!=wave() or not lock_met(b) or not helps(id):return false
	# A hidden screw is not a magnet target until its reveal condition is met.
	if int(b.get("kind",NORMAL))==HIDDEN and not exposed(id):return false
	return collect(id)

func safe_magnet(id: String) -> bool:
	var sim:=clone_round()
	if not sim.magnet(id):return false
	return sim.status=="won" or not sim.continuation(24).is_empty()

func clear_reserve() -> bool:
	if status != "playing" or reserve.is_empty():
		return false
	protected_letters.append_array(reserve)
	reserve.clear()
	settle()
	check()
	return true

func rescue() -> bool:
	if status != "lost" or reserve.size()<capacity:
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
	if action.begins_with("@swing:"):
		# Local save/undo only. The live scene checked the physical opening.
		return tap_swing(action.substr(7))
	if action.begins_with("@magnet:"):
		return magnet(action.substr(8))
	if action.begins_with("@shuffle:"):
		var plan=JSON.parse_string(action.substr(9))
		return apply_shuffle(plan) if plan is Dictionary else false
	if action.begins_with("@hammer:"):
		var index:=action.substr(8)
		return hammer(int(index)) if index.is_valid_int() and int(index)>=0 else false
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
				var letters: String=sim.joker_offer(b.id).letter if int(b.get("kind",NORMAL))==JOKER else b.letter
				for c in letters:
					if sim.needed(c):score+=12.0
				for frame in sim.active:
					if frame.filled.count(false)==1 and frame.word.contains(letters):score+=8.0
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
		if String(by_id[id].letter).length()!=String(plan[id]).length():return false
		before.append(String(by_id[id].letter))
		after.append(String(plan[id]))
	before.sort()
	after.sort()
	if before!=after:return false
	for id in plan:by_id[id].letter=String(plan[id])
	return true

func shuffle_plan() -> Dictionary:
	if status!="playing":return {}
	var groups: Dictionary={}
	for b in data.bolts:
		if not removed.has(b.id) and int(b.wave)==wave():
			var length:=String(b.letter).length()
			if not groups.has(length):groups[length]=[]
			groups[length].append(b.id)
	for trial in range(16):
		var plan: Dictionary={}
		for length in groups:
			var ids: Array=groups[length]
			var letters: Array=[]
			for id in ids:letters.append(by_id[id].letter)
			var shuffled:=letters.duplicate()
			shuffled.shuffle()
			for i in range(ids.size()):
				if shuffled[i]!=letters[i]:plan[ids[i]]=shuffled[i]
		if plan.size()<2:continue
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
		collect(id,true)
	check()
	return true

func safe_hammer(plate: int) -> bool:
	var sim:=clone_round()
	if not sim.hammer(plate):return false
	return sim.status=="won" or not sim.continuation(24).is_empty()

# Mechanical integrity: all unfilled words must be represented exactly by
# uncollected screws and the two letter pools. Useful across random play and replay.
func letter_balance_ok() -> bool:
	var missing: Dictionary={}
	for frame in active:
		for i in range(frame.word.length()):
			if not frame.filled[i]:
				var c: String=frame.word.substr(i,1)
				missing[c]=int(missing.get(c,0))+1
	for i in range(next_word,data.words.size()):
		for c in String(data.words[i]):missing[c]=int(missing.get(c,0))+1
	var present: Dictionary={}
	for b in data.bolts:
		if not removed.has(b.id):
			for c in String(b.letter):present[c]=int(present.get(c,0))+1
	for pool in [reserve,protected_letters]:
		for c in pool:present[c]=int(present.get(c,0))+1
	return present==missing and completed+active.size()==next_word and next_word<=data.words.size()
