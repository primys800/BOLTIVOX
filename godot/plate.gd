extends RigidBody2D
class_name BoltPlate
var tint: Color = Color.CORNFLOWER_BLUE
var dims := Vector2(350,78)
var joints: Dictionary = {}
var holes: Array[Vector2] = []
var released := false
var art_index := 0
const ART = [preload("res://art/plate_0.svg"),preload("res://art/plate_1.svg"),preload("res://art/plate_2.svg"),preload("res://art/plate_3.svg"),preload("res://art/plate_4.svg"),preload("res://art/plate_5.svg")]

func _draw():
	var rect := Rect2(-dims/2,dims)
	draw_texture_rect(ART[art_index%ART.size()],rect,false)
	for pos in holes:
		draw_circle(pos,19,Color(0.16,0.11,0.08,0.8))
		draw_arc(pos,19,0,TAU,32,tint.lightened(0.45),3,true)

func release_bolt(id: String):
	if joints.has(id):
		var joint: PinJoint2D = joints[id]
		joint.node_a = NodePath("")
		joint.node_b = NodePath("")
		joint.queue_free()
		joints.erase(id)
	if joints.is_empty() and not released:
		released = true
		apply_central_impulse(Vector2(8,35))
