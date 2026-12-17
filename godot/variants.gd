extends RefCounted
class_name BoltVariants

# Four alternate word sets plus the original per level. The count and lengths
# of words, screw IDs, shapes, layers, kinds and the reference route stay intact.
const COUNT=5
const BANK={
	3:["HAT","CUP","MAP","BEE","FOX","OWL","ANT","BAT","PIG","HEN","POT","JAR","NET","BOX","KEY","RUG","BED","FAN","BUN","TEA","EGG","ICE","SEA","BOW","TOY","JET","VAN","WEB","BAG","RAY","LOG","OAK","PEA","ZIP","CAP","MUG","GEM","TOP","MAT","JAM"],
	4:["BOAT","KITE","BELL","FORK","MINT","SAND","WAVE","FIRE","SNOW","GOLD","WOOD","IRON","GEAR","BOLT","RING","LENS","FROG","DEER","BEAR","SEAL","CRAB","SWAN","DOVE","CAKE","RICE","PEAR","BEAN","SALT","MILK","SOUP","LIME","ROSE","LILY","FERN","PALM","HILL","CAVE","PATH","PARK","POND","RAIN","WIND","LAMP","BOOK","DRUM","SONG","NEST","COAT"],
	5:["ROBOT","LIGHT","CLOCK","CHAIR","TABLE","PLANT","BRICK","STONE","WATER","CLOUD","FLAME","RIVER","OCEAN","BEACH","SHELL","GRASS","FIELD","FRUIT","LEMON","MANGO","MELON","OLIVE","BERRY","BREAD","HONEY","SUGAR","CREAM","PEACH","GRAPE","PIANO","FLUTE","MUSIC","PAINT","BRUSH","PAPER","GLASS","SPOON","PLATE","TRAIN","TRUCK","WHEEL","CROWN","QUEEN","TOWER","EAGLE","TIGER","ZEBRA","PANDA","HORSE","WHALE","SHARK","SNAKE","MOUSE","OTTER","ROBIN","MAPLE","CEDAR","DAISY"]
}

static func build(base: Dictionary, variant: int) -> Dictionary:
	if base.is_empty():return {}
	if variant==0:return base.duplicate(true)
	if variant<0 or variant>=COUNT:return {}
	var result:=base.duplicate(true)
	var words: Array=[]
	var used: Dictionary={}
	for original in base.words:
		var length: int=String(original).length()
		if not BANK.has(length):return {}
		var pool: Array=[]
		for word in BANK[length]:
			if not base.words.has(word):pool.append(word)
		if pool.size()<base.words.size()*4:return {}
		var start:=posmod(int(base.id)*3+(variant-1)*int(base.words.size())+words.size(),pool.size())
		for j in range(pool.size()):
			var word: String=pool[(start+j)%pool.size()]
			if not used.has(word):
				words.append(word)
				used[word]=true
				break
	if words.size()!=base.words.size():return {}
	result.words=words
	var letters: String=""
	for word in words:letters+=String(word)
	var by_id: Dictionary={}
	for b in result.bolts:
		if String(b.letter).length()!=1 or int(b.get("kind",0)) not in [BoltRound.NORMAL,BoltRound.ICE]:return {}
		by_id[b.id]=b
	if letters.length()!=by_id.size() or base.solution.size()!=by_id.size():return {}
	# Assign the new letters to the original route's physical screw IDs.
	# A route that removes letters in this order has a complete free solution.
	var assigned: Dictionary={}
	for i in range(base.solution.size()):
		var id: String=base.solution[i]
		if not by_id.has(id) or assigned.has(id):return {}
		assigned[id]=true
		by_id[id].letter=letters.substr(i,1)
	result.retry_variant=variant
	result.erase("difficulty_sample")
	return result
