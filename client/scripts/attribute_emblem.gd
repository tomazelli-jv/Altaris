extends Control
## Small geometric emblems drawn locally for the attribute list.
var index := 0
func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(32,32)

func _draw() -> void:
	var c=size/2.0
	var gold=Color("c8a45a")
	draw_circle(c,14,Color("252038"))
	draw_arc(c,12,0,TAU,24,Color(0.78,0.64,0.35,0.65),1.0)
	match index % 4:
		0: draw_line(c+Vector2(-5,5),c+Vector2(5,-5),gold,2.0)
		1:
			draw_line(c+Vector2(-6,0),c+Vector2(6,0),gold,1.5)
			draw_line(c+Vector2(0,-6),c+Vector2(0,6),gold,1.5)
		2: draw_arc(c,5,0,TAU,20,gold,1.5)
		3:
			draw_line(c+Vector2(-5,4),c+Vector2(0,-5),gold,1.5)
			draw_line(c+Vector2(0,-5),c+Vector2(5,4),gold,1.5)
