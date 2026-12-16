extends RigidBody2D
class_name BoltPlate
var tint: Color = Color.CORNFLOWER_BLUE
var dims := Vector2(360,160)
var joints: Dictionary = {}
var holes: Array[Vector2] = []
var faces: Dictionary = {}
var released := false
var art_index := 0
var shape_key := "capsule"
var texture: Texture2D
const BOLT = preload("res://art/bolt.svg")
func prepare():
	texture = load("res://art/shapes/%s_%d.svg" % [shape_key,art_index])
func _draw():
	if texture != null:
		draw_texture_rect(texture,Rect2(-dims/2,dims),false)
	for id in faces:
		var face: Dictionary = faces[id]
		var pos: Vector2 = face.pos
		var color := Color(0.64,0.87,1.0) if face.ice else Color.WHITE
		draw_texture_rect(BOLT,Rect2(pos-Vector2(25,25),Vector2(50,50)),false,color)
		var font := ThemeDB.fallback_font
		var letter: String = face.letter
		var width := font.get_string_size(letter,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
		draw_string(font,pos+Vector2(-width/2.0,8),letter,HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("#38271e"))
func release_bolt(id: String):
	faces.erase(id)
	queue_redraw()
	if joints.has(id):
		var joint: PinJoint2D = joints[id]
		joint.node_a = NodePath("")
		joint.node_b = NodePath("")
		joint.queue_free()
		joints.erase(id)
	if joints.is_empty() and not released:
		released = true
		apply_central_impulse(Vector2(8,35))
