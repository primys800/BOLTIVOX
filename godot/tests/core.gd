extends SceneTree
var failures := 0
func check(ok: bool, message: String):
	if not ok:
		failures += 1
		push_error("FAIL "+message)
	else:
		print("PASS "+message)
func _initialize():
	for i in range(1,11):
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://levels/level_%03d.json"%i))
		for slots in [2,3,4]:
			var r := BoltRound.new(data,slots)
			for id in data.solution:
				if not r.tap(id):
					break
			check(r.status=="won" and r.reserve.is_empty(),"level %d / %d slots"%[i,slots])
			check(r.letter_balance_ok(),"letter conservation at win %d / %d"%[i,slots])
		var previous: Array=data.words
		var seen: Array=[data.words]
		for variant in range(1,BoltVariants.COUNT):
			var alternate:=BoltVariants.build(data,variant)
			check(not alternate.is_empty(),"retry variant generated %d/%d"%[i,variant])
			if alternate.is_empty():continue
			check(alternate.words!=previous and not seen.has(alternate.words),"new word set %d/%d"%[i,variant])
			seen.append(alternate.words)
			previous=alternate.words
			check(alternate.plates==data.plates and alternate.solution==data.solution and alternate.bolts.size()==data.bolts.size(),"same physical layout %d/%d"%[i,variant])
			check(BoltVariants.build(data,variant)==alternate,"retry deterministic restore %d/%d"%[i,variant])
			for slots in [2,3,4]:
				var retry:=BoltRound.new(alternate,slots)
				for id in alternate.solution:
					if not retry.tap(id):break
				check(retry.status=="won" and retry.letter_balance_ok(),"retry solution %d/%d/%d"%[i,variant,slots])
		# Random legal play, including losing runs, must conserve every letter.
		var rng:=RandomNumberGenerator.new()
		rng.seed=600+i
		for trial in range(32):
			var sim:=BoltRound.new(data,2+trial%3)
			if trial%4==0:sim.expand_reserve()
			var invariant:=true
			while sim.status=="playing":
				var opts: Array=[]
				for b in sim.data.bolts:
					if sim.available(b.id):opts.append(b.id)
				if opts.is_empty():
					invariant=false
					break
				sim.tap(opts[rng.randi_range(0,opts.size()-1)])
				if not sim.letter_balance_ok():
					invariant=false
					break
				if sim.status=="lost" and trial%2==0:
					invariant=invariant and sim.rescue() and sim.letter_balance_ok()
				elif sim.status=="playing" and trial%5==0:sim.clear_reserve()
			check(invariant and sim.letter_balance_ok(),"random conservation %d / %d"%[i,trial])
	var data := {"words":["CAT","DOG","FISHES"],"bolts":[]}
	var letters := "CATDOGFISHES"
	for i in range(letters.length()):
		data.bolts.append({"id":"b"+str(i),"letter":letters.substr(i,1),"wave":0,"blockedBy":[]})
	var r := BoltRound.new(data)
	for i in range(6,10): r.tap("b"+str(i))
	check(r.reserve.size()==4 and r.status=="playing","four reserve letters safe")
	r.tap("b10")
	check(r.status=="lost","fifth letter loses")
	check(not r.tap("b0") and not r.collect("b6") and r.letter_balance_ok(),"failed round rejects repeated collection")
	check(r.rescue() and r.reserve.is_empty() and r.letter_balance_ok(),"second chance")
	check(not r.rescue(),"second chance cannot be applied twice")
	for i in [0,1,2,3,4,5,11]:r.tap("b"+str(i))
	check(r.status=="won","rescue preserves letters")
	r = BoltRound.new(data)
	r.expand_reserve()
	for i in range(6,11):r.tap("b"+str(i))
	check(r.status=="playing","extra reserve slot")
	r.tap("b11")
	check(r.status=="lost","sixth letter loses")
	var p := BoltPlayer.new()
	check(p.level_variant(1)==0,"first attempt original words")
	p.advance_variant(1,0)
	check(p.level_variant(1)==1 and p.level_variant(2)==0,"retry rotation scoped to level")
	p.advance_variant(1,BoltVariants.COUNT-1)
	check(p.level_variant(1)==0,"retry rotation wraps")
	p.lose(100000,false)
	check(p.state.lives==4,"life loss")
	p.refresh(101799)
	check(p.state.lives==4,"no early refill")
	p.refresh(101800)
	check(p.state.lives==5,"30 minute refill")
	p.state.coins=40000
	check(p.buy_infinite(6,101800),"6h infinite")
	var end: int=p.state.infinite_until
	check(p.buy_infinite(12,101800) and p.state.infinite_until==end+43200,"12h stack")
	check(p.buy_infinite(24,101800),"24h infinite")
	p.lose(101800,false)
	check(p.state.lives==5,"infinite protection")
	p.lose(int(p.state.infinite_until)+1,true)
	check(p.state.lives==5,"attempt started with infinite lives protected after expiry")
	p.lose(int(p.state.infinite_until)+2,false)
	check(p.state.lives==4,"new attempt after infinite expires costs life")
	p.refresh(int(p.state.last_seen)+3600)
	check(p.state.lives==5,"offline life catchup")
	# Booster actions preserve every letter and retain a verified winning continuation.
	var sample=JSON.parse_string(FileAccess.get_file_as_string("res://levels/level_001.json"))
	var puzzle:=BoltRound.new(sample,2)
	var path:=puzzle.continuation()
	check(not path.is_empty(),"solver finds hint")
	var plan:=puzzle.shuffle_plan()
	if not plan.is_empty():
		var prior:=puzzle.clone_round()
		check(puzzle.apply("@shuffle:"+JSON.stringify(plan)),"shuffle action replay")
		check(not puzzle.continuation(32).is_empty(),"shuffle remains solvable")
		check(prior.data.bolts.size()==puzzle.data.bolts.size(),"shuffle bolt count")
		check(puzzle.letter_balance_ok(),"shuffle letter conservation")
	var hammered:=false
	puzzle=BoltRound.new(sample,2)
	for plate in sample.plates:
		if puzzle.safe_hammer(int(plate.id)):
			check(puzzle.apply("@hammer:"+str(int(plate.id))),"hammer command")
			check(puzzle.status!="lost","hammer cannot cause instant loss")
			check(puzzle.status=="won" or not puzzle.continuation(32).is_empty(),"hammer preserves solution")
			check(puzzle.letter_balance_ok(),"hammer letter conservation")
			hammered=true
			break
	check(hammered,"at least one hammer target")
	var magnet_test:=BoltRound.new(sample,2)
	var found_magnet:=false
	for b in sample.bolts:
		if magnet_test.safe_magnet(b.id):
			check(magnet_test.apply("@magnet:"+String(b.id)) and magnet_test.letter_balance_ok(),"magnet replay preserves letters")
			check(not magnet_test.magnet(b.id),"magnet cannot collect the same screw twice")
			found_magnet=true
			break
	check(found_magnet,"at least one verified magnet move")
	check(not magnet_test.apply("@hammer:garbage"),"malformed hammer journal rejected")
	# A complete free-play campaign must grant only first-clear rewards.
	var campaign_player:=BoltPlayer.new()
	var expected_coins:=300
	for level in range(1,11):
		var level_data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://levels/level_%03d.json"%level))
		var free_round:=BoltRound.new(level_data,2)
		for move in level_data.solution:
			check(free_round.tap(move),"free campaign move "+str(level)+":"+String(move))
		check(free_round.status=="won" and free_round.letter_balance_ok(),"free campaign clear "+str(level))
		var reward: int=int(level_data.reward)
		check(campaign_player.win(level,reward),"sequential reward "+str(level))
		expected_coins+=reward
		check(not campaign_player.win(level,reward) and campaign_player.state.coins==expected_coins,"no duplicate level reward "+str(level))
	check(campaign_player.state.level==11 and campaign_player.state.lives==5,"entire campaign without buying lives or boosters")
	check(campaign_player.state.coins==expected_coins,"campaign base rewards balance")
	print("CAMPAIGN_BASE_COINS "+str(expected_coins))
	var economy:=BoltPlayer.new()
	economy.checkpoint_economy()
	check(economy.purchase_item("hammer") and economy.state.coins==100 and economy.state.hammer==1,"shop debit and inventory together")
	check(not economy.purchase_item("hammer") and not economy.purchase_item("unknown"),"invalid or unaffordable purchase rejected")
	economy.checkpoint_economy()
	check(economy.state.economy_history.size()==1 and economy.state.economy_history[0].changes.coins==[300,100] and economy.state.economy_history[0].changes.hammer==[0,1],"local audit captures purchase delta")
	economy.checkpoint_economy()
	check(economy.state.economy_history.size()==1,"unchanged checkpoint does not create duplicate audit")
	economy.state.coins=7500
	check(economy.purchase_word() and economy.state.coins==5000 and economy.state.slots==3,"third frame price")
	check(economy.purchase_word() and economy.state.coins==100 and economy.state.slots==4,"fourth frame price and achievement")
	check(not economy.purchase_word() and not economy.purchase_item("lives"),"frame cap and full lives reject spending")
	for i in range(140):
		economy.grant_coins(1)
		economy.checkpoint_economy()
	check(economy.state.economy_history.size()==BoltPlayer.AUDIT_LIMIT,"bounded local economic history")
	var daily:=BoltPlayer.new()
	check(daily.claim_daily(86400),"first daily reward")
	check(daily.state.coins==350,"daily day one 50 coins")
	check(not daily.claim_daily(86410),"no duplicate daily")
	check(daily.claim_daily(86400*4) and daily.state.coins==450,"missed days preserve cycle")
	for d in range(5,10):check(daily.claim_daily(d*86400),"daily cycle")
	check(daily.state.daily_index==7,"seven day cycle")
	check(daily.daily_win(10) and not daily.daily_win(10),"daily puzzle reward once")
	daily.record_result(true,10,20,true,true)
	check(daily.state.wins==1 and daily.success_rate()==100,"stats")
	var balance: int=daily.state.coins
	daily.check_achievements()
	check(daily.state.coins==balance,"achievement grants only once")
	# Special screw contracts: the first campaign does not require advanced types.
	var d2: Dictionary={"words":["AB","CD"],"bolts":[{"id":"ab","letter":"AB","kind":2,"wave":0,"blockedBy":[]},{"id":"c","letter":"C","wave":0,"blockedBy":[]},{"id":"d","letter":"D","wave":0,"blockedBy":[]}]}
	var special:=BoltRound.new(d2)
	check(special.tap("ab") and special.completed==1 and special.removed.size()==1,"double screw atomic two-letter collection")
	special.tap("c")
	special.tap("d")
	check(special.status=="won","double screw puzzle solved")
	var jd: Dictionary={"words":["AB","CD","EF"],"bolts":[]}
	for c in "EABCDF":
		jd.bolts.append({"id":c,"letter":c,"kind":3 if c=="E" else 0,"wave":0,"blockedBy":[]})
	special=BoltRound.new(jd)
	check(special.tap("E") and special.by_id["E"].letter=="A" and special.by_id["A"].letter=="E","joker deterministic donor exchange")
	for c in "BCDAF":special.tap(c)
	check(special.status=="won","joker preserves every required letter")
	var ld: Dictionary={"words":["AB","CD"],"bolts":[{"id":"a","letter":"A","wave":0,"blockedBy":[]},{"id":"b","letter":"B","kind":4,"unlock_after":["a"],"wave":0,"blockedBy":[]},{"id":"c","letter":"C","kind":5,"color_key":"b","wave":0,"blockedBy":[]},{"id":"d","letter":"D","kind":6,"wave":0,"blockedBy":["c"]}]}
	special=BoltRound.new(ld)
	check(not special.available("b") and not special.available("c") and not special.exposed("d"),"locked color locked and hidden screws unavailable")
	check(not special.magnet("b"),"magnet respects lock prerequisite")
	check(not special.magnet("d"),"magnet cannot reveal a hidden screw early")
	special.tap("a")
	check(special.available("b"),"key opens lock")
	special.tap("b")
	check(special.available("c"),"color key opens matching lock")
	special.tap("c")
	check(special.exposed("d"),"hidden screw revealed after prerequisite")
	special.tap("d")
	check(special.status=="won","special prerequisite chain solvable")
	var pair_data: Dictionary={"words":["AB","CD","EFGHIJ"],"bolts":[]}
	for letter in "ABCDEFGHIJ":
		if letter in "IJ":continue
		pair_data.bolts.append({"id":letter,"letter":letter,"wave":0,"blockedBy":[]})
	pair_data.bolts.append({"id":"IJ","letter":"IJ","kind":BoltRound.DOUBLE,"wave":0,"blockedBy":[]})
	var pair:=BoltRound.new(pair_data)
	for letter in "EFGH":pair.tap(letter)
	check(pair.reserve.size()==4 and pair.status=="playing","double boundary fixture starts with four reserve letters")
	check(pair.tap("IJ") and pair.status=="lost" and pair.reserve.size()==6 and pair.letter_balance_ok(),"double overflow preserves both letters")
	check(pair.rescue() and pair.letter_balance_ok(),"double overflow rescue conserves both letters")
	for letter in "ABCD":pair.tap(letter)
	check(pair.status=="won" and pair.letter_balance_ok(),"double overflow rescued puzzle solvable")
	var word_lock:=BoltRound.new({"words":["AB","CD"],"bolts":[{"id":"A","letter":"A","wave":0,"blockedBy":[]},{"id":"B","letter":"B","wave":0,"blockedBy":[]},{"id":"C","letter":"C","kind":BoltRound.LOCK,"unlock_words":1,"wave":0,"blockedBy":[]},{"id":"D","letter":"D","wave":1,"blockedBy":[]}]})
	check(not word_lock.available("C") and not word_lock.magnet("C") and not word_lock.available("D"),"word lock and wave gate enforced")
	word_lock.tap("A")
	word_lock.tap("B")
	check(word_lock.available("C") and not word_lock.available("D"),"word completion unlocks correct screw")
	word_lock.tap("C")
	check(word_lock.available("D"),"next wave unlocks after last screw")
	word_lock.tap("D")
	check(word_lock.status=="won" and word_lock.letter_balance_ok(),"word lock and waves preserve letters")
	var profile:=BoltPlayer.new()
	check(profile.set_profile("Майстер_7",5),"Ukrainian nickname and avatar")
	check(not profile.set_profile("x",8),"invalid profile rejected")
	check(profile.state.profile.nickname=="Майстер_7","invalid profile leaves original")
	check(BoltLocale.ui("SHOP","uk")=="МАГАЗИН","UI localization")
	check(BoltLocale.ui("LEVEL 10","uk")=="РІВЕНЬ 10","numeric label localization")
	check(BoltLocale.ui("CAT","uk")=="CAT","English word unchanged")
	check(BoltLocale.ui("SHOP","en")=="SHOP","English UI retained")
	var cloud_input: Dictionary={"campaign_revision":3,"level":5,"coins":800,"session":{"moves":["x"]},"rank_proofs":{"1":["x"]},"economy_history":[1]}
	var cloud_fields:=BoltSparkStore.backup_fields(cloud_input,2)
	var decoded:=BoltSparkStore.read_backup({"fields":cloud_fields})
	check(decoded.revision==2 and decoded.state.level==5 and decoded.state.coins==800,"Spark backup roundtrip")
	check(not decoded.state.has("rank_proofs") and not decoded.state.has("session") and not decoded.state.has("economy_history"),"Spark backup excludes private local evidence")
	check(BoltSparkStore.read_backup({"fields":{"revision":{"integerValue":"0"},"payload":{"stringValue":"{}"}}}).is_empty(),"Spark invalid backup rejected")
	check(BoltSparkStore.backup_fields({"large":"x".repeat(120001)},1).is_empty(),"Spark backup size bound")
	var restore_player:=BoltPlayer.new()
	var cloud_json=JSON.parse_string(JSON.stringify({"campaign_revision":3,"level":4,"coins":500,"settings":{"music":20,"sfx":40,"language":"uk","reduced":true}}))
	var restored_backup:=restore_player.validated_backup(cloud_json)
	check(not restored_backup.is_empty() and restored_backup.settings.music==20 and restored_backup.settings.sfx==40 and restored_backup.settings.language=="uk","JSON cloud settings roundtrip")
	check(restore_player.validated_backup({"campaign_revision":3,"level":4,"coins":-1}).is_empty(),"negative cloud coins rejected")
	check(restore_player.validated_backup({"campaign_revision":3,"level":4,"coins":12.5}).is_empty(),"fractional cloud coins rejected")
	check(restore_player.validated_backup({"campaign_revision":3,"level":4,"wins":-1}).is_empty(),"negative cloud stats rejected")
	check(restore_player.state.coins==300,"backup validation has no local side effects")
	var remembered={"project":"boltivox","uid":"uid-test","refresh":"test-not-a-real-token"}
	check(BoltAccount.valid_saved_session(remembered,"boltivox"),"remembered account metadata")
	check(not BoltAccount.valid_saved_session(remembered,"different-project"),"session scoped to Firebase project")
	check(not BoltAccount.valid_saved_session({"project":"boltivox","uid":"uid-test","refresh":""},"boltivox"),"empty refresh credential rejected")
	check(BoltAccount.terminal_refresh_error({"error":{"message":"INVALID_REFRESH_TOKEN"}}),"revoked credential requires sign-in")
	check(not BoltAccount.terminal_refresh_error({"error":{"message":"UNAVAILABLE"}}),"temporary network error does not clear account")
	var remembered_account:=BoltAccount.new()
	remembered_account.uid="uid-test"
	remembered_account.refresh_token="test-not-a-real-token"
	check(remembered_account.signed_in() and remembered_account.id_token=="","remembered offline account survives without access token")
	remembered_account.sign_out()
	check(not remembered_account.signed_in(),"sign out clears in-memory identity")
	remembered_account.free()
	quit(1 if failures>0 else 0)
