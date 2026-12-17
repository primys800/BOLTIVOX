extends RefCounted
class_name BoltPlayer
const PATH = "user://player.json"
const ITEM_PRICES={"hint":50,"undo":75,"shuffle":120,"magnet":150,"clear":150,"hammer":200,"extra":300,"rescue":250,"lives":300}
const TIME_PRICES={6:5000,12:9000,24:16000}
const AUDIT_FIELDS=["coins","earned","level","slots","lives","next_life","infinite_until","hint","undo","shuffle","hammer","extra","magnet","clear","rescue"]
const AUDIT_LIMIT=128
var audit_baseline: Dictionary={}
var state: Dictionary = {"lives":5,"coins":300,"level":1,"slots":2,"hint":3,"undo":0,"shuffle":0,"hammer":0,"extra":1,"magnet":2,"clear":1,"rescue":0,"next_life":0,"infinite_until":0,"last_seen":0,"session":{},"campaign_revision":3,"legacy_level":1,"schema_version":6,"economy_history":[],"balance_revision":2,"rank_proofs":{},"retry_variants":{},"daily_day":-1,"daily_index":0,"daily_won_day":-1,"daily_streak":0,"daily_total":0,"wins":0,"losses":0,"words_total":0,"bolts_total":0,"earned":0,"boosters_used":0,"streak":0,"best_streak":0,"play_seconds":0,"achievements":{},"clean_wins":0,"hard_clean":0,"settings":{"music":60,"sfx":80,"vibration":true,"quality":"HIGH","reduced":false,"language":"en"},"profile":{"nickname":"Guest","avatar":0}}

func level_variant(id: int) -> int:
	if id<1 or id>10 or not state.retry_variants is Dictionary:return 0
	var value=state.retry_variants.get(str(id),0)
	if not (value is int or value is float) or not is_finite(float(value)):return 0
	return posmod(int(value),BoltVariants.COUNT)

func advance_variant(id: int, current: int):
	if id<1 or id>10:return
	if not state.retry_variants is Dictionary:state.retry_variants={}
	state.retry_variants[str(id)]=posmod(current+1,BoltVariants.COUNT)

func economy_snapshot() -> Dictionary:
	var result: Dictionary={}
	for key in AUDIT_FIELDS:result[key]=int(state[key])
	return result

# This is a bounded local diagnostic history of committed save deltas.
# It is not server evidence or an online currency ledger.
func checkpoint_economy():
	var current:=economy_snapshot()
	if audit_baseline.is_empty():
		audit_baseline=current
		return
	var changes: Dictionary={}
	for key in AUDIT_FIELDS:
		if current[key]!=audit_baseline[key]:changes[key]=[audit_baseline[key],current[key]]
	if not changes.is_empty():
		if not state.economy_history is Array:state.economy_history=[]
		state.economy_history.append({"at":now(),"changes":changes})
		while state.economy_history.size()>AUDIT_LIMIT:state.economy_history.pop_front()
	audit_baseline=current

func word_price() -> int:
	return 2500 if int(state.slots)==2 else (5000 if int(state.slots)==3 else -1)

func purchase_word() -> bool:
	var price:=word_price()
	if price<0 or not spend(price):return false
	state.slots+=1
	check_achievements()
	return true

func purchase_item(key: String) -> bool:
	if not ITEM_PRICES.has(key):return false
	if key=="lives":
		refresh(now())
		if int(state.lives)>=5:return false
	if not spend(int(ITEM_PRICES[key])):return false
	if key=="lives":
		state.lives=5
		state.next_life=0
	else:state[key]+=1
	return true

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
	if not TIME_PRICES.has(hours) or not spend(TIME_PRICES[hours]):
		return false
	state.infinite_until = maxi(int(state.infinite_until),int(state.last_seen))+hours*3600
	return true

func win(level: int, reward: int) -> bool:
	if level<1 or level>10 or level != int(state.level) or reward<0:
		return false
	state.coins += reward
	state.earned += reward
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
			if int(parsed.get("balance_revision",1))<2:
				# Preserve progress/currency. Old proofs on the two rebalanced layouts
				# must be replayed before being submitted against the new layouts.
				if parsed.get("rank_proofs") is Dictionary:
					parsed.rank_proofs.erase("4")
					parsed.rank_proofs.erase("10")
				parsed["balance_revision"]=2
			for k in state:
				if parsed.has(k):
					if k in ["settings","profile"] and parsed[k] is Dictionary:
						for field in state[k]:
							if parsed[k].has(field):state[k][field]=parsed[k][field]
					else:state[k] = parsed[k]
	state.schema_version=6
	var clean_variants: Dictionary={}
	for id in range(1,11):
		var value:=level_variant(id)
		if value!=0:clean_variants[str(id)]=value
	state.retry_variants=clean_variants
	if not state.economy_history is Array:state.economy_history=[]
	while state.economy_history.size()>AUDIT_LIMIT:state.economy_history.pop_front()
	audit_baseline=economy_snapshot()
	refresh(now())
	save()

func save():
	checkpoint_economy()
	var file := FileAccess.open(PATH+".tmp",FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(state))
	file.flush()
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(PATH+".tmp"),ProjectSettings.globalize_path(PATH))

# Calendar is UTC, shared across devices. Offline timestamps are not trusted server time.
func day(t: int) -> int:
	return int(floor(float(maxi(t,int(state.last_seen)))/86400.0))

func daily_available(t: int) -> bool:
	return day(t)>int(state.daily_day)

func grant_coins(amount: int):
	state.coins+=amount
	state.earned+=amount

func claim_daily(t: int) -> bool:
	if not daily_available(t):return false
	var index:=int(state.daily_index)%7
	match index:
		0:grant_coins(50)
		1:grant_coins(100)
		2:state.hint+=1
		3:grant_coins(150)
		4:
			state.undo+=1
			state.shuffle+=1
		5:grant_coins(250)
		6:
			grant_coins(300)
			state.magnet+=1
			state.hammer+=1
	state.daily_index=int(state.daily_index)+1
	state.daily_day=day(t)
	return true

func daily_level(d: int) -> int:
	return posmod(d,10)+1

func daily_win(d: int) -> bool:
	if d<=int(state.daily_won_day):return false
	state.daily_streak=int(state.daily_streak)+1 if d==int(state.daily_won_day)+1 else 1
	state.daily_won_day=d
	state.daily_total+=1
	grant_coins(100+posmod(d,5)*50)
	return true

func record_result(won: bool, words: int, bolts: int, clean: bool, hard: bool):
	state.words_total+=maxi(0,words)
	state.bolts_total+=maxi(0,bolts)
	if won:
		state.wins+=1
		state.streak+=1
		state.best_streak=maxi(int(state.best_streak),int(state.streak))
		if clean:state.clean_wins+=1
		if hard:state.hard_clean+=1
	else:
		state.losses+=1
		state.streak=0
	check_achievements()

func check_achievements():
	var goals: Dictionary={"first":state.level>=2,"ten":state.level>=11,"fifty":state.level>=51,"hundred":state.level>=101,"fivehundred":state.level>=501,"words":state.words_total>=100,"bolts":state.bolts_total>=1000,"streak":state.best_streak>=10,"hard":state.hard_clean>0,"clean":state.clean_wins>0,"four":state.slots==4,"daily":state.daily_total>=7}
	var awards: Dictionary={"first":25,"ten":100,"fifty":250,"hundred":500,"fivehundred":1000,"words":75,"bolts":150,"streak":150,"hard":100,"clean":25,"four":100,"daily":150}
	for k in goals:
		if goals[k] and not state.achievements.has(k):
			state.achievements[k]=true
			grant_coins(int(awards[k]))

func set_setting(key: String, value):
	if state.settings.has(key):
		state.settings[key]=value

func success_rate() -> int:
	var total:=int(state.wins)+int(state.losses)
	return int(round(100.0*float(state.wins)/float(total))) if total>0 else 0

func valid_nickname(value: String) -> bool:
	var s:=value.strip_edges()
	if s.length()<3 or s.length()>16:return false
	for c in s:
		var code: int=c.unicode_at(0)
		if c in [" ","_","-"]:continue
		if code>=48 and code<=57:continue
		if code>=65 and code<=90:continue
		if code>=97 and code<=122:continue
		if code>=0x0410 and code<=0x044F:continue
		if c in "ІіЇїЄєҐґ":continue
		return false
	return true

func set_profile(name: String, avatar: int) -> bool:
	if not valid_nickname(name) or avatar<0 or avatar>7:return false
	state.profile.nickname=name.strip_edges()
	state.profile.avatar=avatar
	return true

func record_proof(id: int, moves: Array):
	if id<1 or id>10:return
	for move in moves:
		if not move is String or String(move).begins_with("@"):return
	state.rank_proofs[str(id)]=moves.duplicate()

func validated_backup(data: Dictionary) -> Dictionary:
	# Only recognized local save fields, bounded values and known nested schema.
	# This never grants verified rank; rank remains server-owned.
	if int(data.get("campaign_revision",0))!=3:return {}
	var level: int=int(data.get("level",0))
	if level<1 or level>11:return {}
	var copy: Dictionary=state.duplicate(true)
	for k in copy:
		if not data.has(k) or k in ["schema_version","session","rank_proofs","economy_history","retry_variants"]:continue
		var value=data[k]
		if k=="settings":
			if not value is Dictionary: return {}
			for key in copy.settings:
				if not value.has(key):continue
				var setting=value[key]
				if copy.settings[key] is int:
					if (setting is int or setting is float) and is_finite(float(setting)):copy.settings[key]=int(clampf(float(setting),0.0,100.0))
				elif typeof(setting)==typeof(copy.settings[key]):copy.settings[key]=setting
		elif k=="profile":
			if not value is Dictionary:return {}
			var name:String=String(value.get("nickname",""))
			var avatar:int=int(value.get("avatar",-1))
			if not valid_nickname(name) or avatar<0 or avatar>7:return {}
			copy.profile={"nickname":name,"avatar":avatar}
		elif k=="achievements":
			if not value is Dictionary or value.size()>64:return {}
			copy[k]=value.duplicate(true)
		elif copy[k] is int:
			if not (value is int or value is float):return {}
			if not is_finite(float(value)) or float(value)!=floor(float(value)) or float(value)>100000000000.0 or float(value)<-1.0:return {}
			copy[k]=int(value)
	if int(copy.lives)<0 or int(copy.lives)>5 or int(copy.slots)<2 or int(copy.slots)>4:return {}
	for key in ["coins","hint","undo","shuffle","hammer","extra","magnet","clear","rescue","earned","wins","losses","words_total","bolts_total","boosters_used","streak","best_streak","play_seconds","clean_wins","hard_clean","daily_index","daily_streak","daily_total","last_seen","next_life","infinite_until"]:
		if int(copy[key])<0:return {}
	copy.settings.music=clampi(int(copy.settings.music),0,100)
	copy.settings.sfx=clampi(int(copy.settings.sfx),0,100)
	if not copy.settings.language in ["uk","en"]:copy.settings.language="en"
	if not copy.settings.quality in ["LOW","HIGH"]:copy.settings.quality="HIGH"
	copy.session={}
	# Retain only replay evidence from the local save. Never trust a remote proof queue.
	copy.rank_proofs=state.rank_proofs.duplicate(true)
	return copy

func import_backup(data: Dictionary) -> bool:
	var copy:=validated_backup(data)
	if copy.is_empty():return false
	var safety:=FileAccess.open("user://pre_cloud_restore.json",FileAccess.WRITE)
	if safety==null:return false
	safety.store_string(JSON.stringify(state))
	safety.close()
	state=copy
	state.economy_history=[]
	audit_baseline=economy_snapshot()
	refresh(now())
	save()
	return true
