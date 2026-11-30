extends Control
var gender := "Masculino"
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var ink=Color("e0c27a")
	var center=Vector2(size.x*0.45,size.y*0.43)
	draw_arc(center,7,0,TAU,32,ink,1.8,true)
	if gender == "Masculino":
		draw_line(center+Vector2(5,-5),center+Vector2(13,-13),ink,1.8,true)
		draw_line(center+Vector2(8,-13),center+Vector2(13,-13),ink,1.8,true)
		draw_line(center+Vector2(13,-13),center+Vector2(13,-8),ink,1.8,true)
	else:
		draw_line(center+Vector2(0,7),center+Vector2(0,16),ink,1.8,true)
		draw_line(center+Vector2(-4,12),center+Vector2(4,12),ink,1.8,true)
