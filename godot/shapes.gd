extends RefCounted
class_name BoltShapes
const DATA = {
	# Original rocket silhouette parts. Actual drilled solids, not a background.
	"rocket_nose": {"outline":[Vector2(0,-85),Vector2(24,-67),Vector2(49,-40),Vector2(70,-8),Vector2(82,35),Vector2(76,69),Vector2(-76,69),Vector2(-82,35),Vector2(-70,-8),Vector2(-49,-40),Vector2(-24,-67)],"holes":[Vector2(0,-31),Vector2(-44,34),Vector2(44,34)]},
	"rocket_body": {"outline":[Vector2(-65,-67),Vector2(65,-67),Vector2(78,-54),Vector2(78,54),Vector2(65,67),Vector2(-65,67),Vector2(-78,54),Vector2(-78,-54)],"holes":[Vector2(-43,-31),Vector2(43,-31),Vector2(-43,31),Vector2(43,31)]},
	"rocket_fins": {"outline":[Vector2(-54,-72),Vector2(54,-72),Vector2(69,-38),Vector2(122,-10),Vector2(142,48),Vector2(121,64),Vector2(68,47),Vector2(55,66),Vector2(-55,66),Vector2(-68,47),Vector2(-121,64),Vector2(-142,48),Vector2(-122,-10),Vector2(-69,-38)],"holes":[Vector2(-99,30),Vector2(-50,-9),Vector2(0,34),Vector2(50,-9),Vector2(99,30)]},
	"ring": {"outline": [Vector2(-45,-20),Vector2(-20,-45),Vector2(20,-45),Vector2(45,-20),Vector2(45,20),Vector2(20,45),Vector2(-20,45),Vector2(-45,20)], "holes": [Vector2(0,0)]},
	"capsule": {"outline": [Vector2(-94,-25),Vector2(-72,-44),Vector2(72,-44),Vector2(94,-25),Vector2(94,25),Vector2(72,44),Vector2(-72,44),Vector2(-94,25)], "holes": [Vector2(-48,0),Vector2(48,0)]},
	"triangle": {"outline": [Vector2(0,-67),Vector2(110,51),Vector2(-110,51)], "holes": [Vector2(0,-23),Vector2(-53,24),Vector2(53,24)]},
	"elbow": {"outline": [Vector2(-106,-64),Vector2(-35,-64),Vector2(-35,-12),Vector2(107,-12),Vector2(107,62),Vector2(-106,62)], "holes": [Vector2(-70,-29),Vector2(-70,29),Vector2(70,23)]},
	"square": {"outline": [Vector2(-105,-59),Vector2(105,-59),Vector2(105,59),Vector2(-105,59)], "holes": [Vector2(-65,-29),Vector2(65,-29),Vector2(-65,29),Vector2(65,29)]},
	"diamond": {"outline": [Vector2(0,-69),Vector2(137,0),Vector2(0,69),Vector2(-137,0)], "holes": [Vector2(0,-32),Vector2(-78,0),Vector2(78,0),Vector2(0,32)]},
	"cross": {"outline": [Vector2(-37,-65),Vector2(37,-65),Vector2(37,-38),Vector2(141,-38),Vector2(141,38),Vector2(37,38),Vector2(37,65),Vector2(-37,65),Vector2(-37,38),Vector2(-141,38),Vector2(-141,-38),Vector2(-37,-38)], "holes": [Vector2(-108,0),Vector2(-54,0),Vector2(0,0),Vector2(54,0),Vector2(108,0)]},
	"zigzag": {"outline": [Vector2(-151,-31),Vector2(-95,-31),Vector2(-55,-62),Vector2(20,-62),Vector2(60,-31),Vector2(151,-31),Vector2(151,31),Vector2(90,31),Vector2(50,62),Vector2(-20,62),Vector2(-60,31),Vector2(-151,31)], "holes": [Vector2(-117,0),Vector2(-57,-25),Vector2(0,0),Vector2(57,25),Vector2(117,0)]}
}
static func geometry(key: String) -> Dictionary:
	var source: Dictionary=DATA.get(key, DATA["capsule"])
	if not key.begins_with("rocket_"):return source
	# Small smooth corner fillets, preserving the actual hole centers.
	var outline: Array=source.outline
	var rounded: Array=[]
	for i in range(outline.size()):
		var v: Vector2=outline[i]
		var before: Vector2=outline[posmod(i-1,outline.size())]
		var after: Vector2=outline[(i+1)%outline.size()]
		var a:=v.move_toward(before,minf(9.0,v.distance_to(before)*0.25))
		var b:=v.move_toward(after,minf(9.0,v.distance_to(after)*0.25))
		for j in range(5):
			var t:=float(j)/4.0
			rounded.append(a.lerp(v,t).lerp(v.lerp(b,t),t))
	return {"outline":rounded,"holes":source.holes}
