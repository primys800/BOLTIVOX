extends RefCounted
class_name BoltShapes
const DATA = {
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
	return DATA.get(key, DATA["capsule"])
