extends RefCounted
class_name BoltPlayer
const PATH = "user://player.json"
var state: Dictionary = {"lives":5,"coins":300,"level":1,"slots":2,"hint":3,"undo":0,"shuffle":0,"hammer":0,"extra":1,"magnet":2,"clear":1,"rescue":0,"next_life":0,"infinite_until":0,"last_seen":0,"session":{},"campaign_revision":3,"legacy_level":1}

func now() -> int:
	return maxi(int(Time.get_unix_time_from_system()),int(state.last_seen))

func refresh(t: int):
	t = maxi(t,int(state.last_seen))
	state.last_seen = t
	state.lives = clampi(int(state.lives),0,5)
	if state.lives >= 5:
		state.next_life = 0
		return
	if state.next_life <= 0:
		state.next_life = t+1800
	while state.lives < 5 and t >= state.next_life:
		state.lives += 1
		state.next_life += 1800
	if state.lives == 5:
		state.next_life = 0

func infinite(t: int) -> bool:
	return int(state.infinite_until) > maxi(t,int(state.last_seen))

func lose(t: int, protection: bool):
	refresh(t)
	if protection or infinite(t) or state.lives <= 0:
		return
	if state.lives == 5:
		state.next_life = int(state.last_seen)+1800
	state.lives -= 1

func spend(price: int) -> bool:
	if price < 0 or state.coins < price:
		return false
	state.coins -= price
	return true

func buy_infinite(hours: int, t: int) -> bool:
	refresh(t)
	var prices := {6:5000,12:9000,24:16000}
	if not prices.has(hours) or not spend(prices[hours]):
		return false
	state.infinite_until = maxi(int(state.infinite_until),int(state.last_seen))+hours*3600
	return true

func win(level: int, reward: int) -> bool:
	if level != int(state.level):
		return false
	state.coins += reward
	state.level += 1
	return true

func load_save():
	if FileAccess.file_exists(PATH):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			if int(parsed.get("campaign_revision",1)) < 3:
				parsed["legacy_level"] = int(parsed.get("level",1))
				parsed["level"] = 1
				parsed["session"] = {}
				parsed["campaign_revision"] = 3
			for k in state:
				if parsed.has(k):
					state[k] = parsed[k]
	refresh(now())
	save()

func save():
	var file := FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state))
	file.flush()
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH+".tmp"),ProjectSettings.globalize_path(PATH))
