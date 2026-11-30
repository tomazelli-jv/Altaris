extends Control
## Original procedural fantasy silhouettes; replace this component with final art later.
var subject := "Guerreiro"
var compact := false
const GOLD = Color("c8a45a")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw() -> void:
	var w = size.x
	var h = size.y
	if w < 1 or h < 1: return
	draw_rect(Rect2(Vector2.ZERO,size),Color("111326"))
	var center = Vector2(w*.5,h*.48)
	var radius = minf(w*.43,h*.42)
	for i in range(10,0,-1):
		draw_circle(center,radius*float(i)/10.0,Color(0.34,0.24,0.43,0.025))
	draw_arc(center,radius*.91,0,TAU,64,Color(0.78,0.64,0.35,.32),1.0)
	draw_arc(center,radius*.77,0,TAU,64,Color(0.78,0.64,0.35,.13),1.0)
	var s = minf(w/300.0,h/360.0)
	var base = Vector2(w*.5,h*.92)
	var ink = Color("262038")
	var shade = Color("3a304c")
	var edge = Color("a38b65")
	var head = base+Vector2(0,-235)*s
	draw_circle(head,23*s,shade)
	var body = PackedVector2Array([base+Vector2(-80,0)*s,base+Vector2(-64,-118)*s,base+Vector2(-38,-185)*s,base+Vector2(-18,-202)*s,base+Vector2(18,-202)*s,base+Vector2(38,-185)*s,base+Vector2(64,-118)*s,base+Vector2(80,0)*s])
	draw_colored_polygon(body,ink)
	var mantle = PackedVector2Array([base+Vector2(-64,-145)*s,base+Vector2(-22,-196)*s,base+Vector2(0,-132)*s,base+Vector2(22,-196)*s,base+Vector2(64,-145)*s,base+Vector2(45,-105)*s,base+Vector2(-45,-105)*s])
	draw_colored_polygon(mantle,shade)
	draw_line(base+Vector2(-37,-183)*s,base+Vector2(0,-132)*s,edge,1.2*s)
	draw_line(base+Vector2(37,-183)*s,base+Vector2(0,-132)*s,edge,1.2*s)
	match subject:
		"Guerreiro", "Anão":
			draw_line(base+Vector2(72,-5)*s,base+Vector2(112,-265)*s,edge,5*s)
			draw_line(base+Vector2(77,-89)*s,base+Vector2(110,-85)*s,GOLD,4*s)
			draw_arc(base+Vector2(-57,-112)*s,39*s,0,TAU,32,edge,3*s)
		"Mago", "Elfo":
			draw_colored_polygon(PackedVector2Array([head+Vector2(-38,-4)*s,head+Vector2(0,-79)*s,head+Vector2(38,-4)*s]),ink)
			draw_line(base+Vector2(82,0)*s,base+Vector2(108,-264)*s,edge,4*s)
			draw_circle(base+Vector2(108,-272)*s,9*s,GOLD)
		"Arqueiro", "Orc":
			draw_arc(base+Vector2(68,-132)*s,92*s,-1.25,1.25,32,edge,4*s)
			draw_line(base+Vector2(97,-219)*s,base+Vector2(97,-45)*s,GOLD,1*s)
			draw_line(base+Vector2(25,-135)*s,base+Vector2(120,-135)*s,edge,2*s)
		"Curandeiro", "Humano":
			draw_line(base+Vector2(84,0)*s,base+Vector2(105,-247)*s,edge,4*s)
			draw_arc(base+Vector2(105,-261)*s,18*s,0,TAU,32,GOLD,3*s)
			draw_line(base+Vector2(94,-261)*s,base+Vector2(116,-261)*s,GOLD,2*s)
			draw_line(base+Vector2(105,-272)*s,base+Vector2(105,-250)*s,GOLD,2*s)
	if not compact:
		draw_line(Vector2(w*.16,h*.94),Vector2(w*.84,h*.94),Color(0.78,0.64,0.35,.3),1.0)
