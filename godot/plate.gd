extends RigidBody2D
class_name BoltPlate
var tint: Color = Color.CORNFLOWER_BLUE
var dims := Vector2(350,78)
var joints: Dictionary = {}
var holes: Array[Vector2] = []
var released := false

func _draw():
	var rect := Rect2(-dims/2,dims)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0.11,0.07,0.04,0.8)
	shadow.set_corner_radius_all(20)
	draw_style_box(shadow,Rect2(rect.position+Vector2(0,7),rect.size))
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = tint.lightened(0.52)
	style.set_border_width_all(4)
	style.set_corner_radius_all(20)
	draw_style_box(style,rect)
	draw_line(rect.position+Vector2(23,9),Vector2(rect.end.x-23,rect.position.y+9),tint.lightened(0.7),3,true)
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
