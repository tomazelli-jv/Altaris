extends Control
## A node map; no world art dependency. Cards under it provide accessible alternatives.
signal destination_selected(id: String)
var locations: Dictionary = {}
var current: String = ""
var positions: Dictionary = {}

func _ready():
	custom_minimum_size=Vector2(0,260)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	mouse_filter=Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)

func _draw():
	if locations.is_empty(): return
	positions.clear()
	var ids=locations.keys()
	var center=size*0.5
	var rx=maxf(50.0,center.x-85.0)
	var ry=maxf(35.0,center.y-45.0)
	for i in range(ids.size()):
		var angle=TAU*float(i)/float(ids.size())-PI/2.0
		positions[ids[i]]=center+Vector2(cos(angle)*rx,sin(angle)*ry)
	draw_rect(Rect2(Vector2.ZERO,size),Color("12232b"))
	for id in locations:
		for destination in locations[id].routes:
			if not positions.has(destination): continue
			var active=id==current or destination==current
			draw_line(positions[id],positions[destination],Color("a58956") if active else Color("475962"),2.0,true)
	var font=get_theme_default_font()
	for id in locations:
		var pos: Vector2=positions[id]
		var active=id==current
		draw_circle(pos,15.0,Color("c7aa6d") if active else Color("426b68"))
		draw_circle(pos,6.0,Color("f4e2b6") if active else Color("9fc6bd"))
		var title=locations[id].name
		var w=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
		var x=clampf(pos.x-w*0.5,4.0,maxf(4.0,size.x-w-4.0))
		draw_string(font,Vector2(x,pos.y+31),title,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("e8e9e5"))

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		for id in positions:
			if event.position.distance_to(positions[id])<=25 and locations[current].routes.has(id):
				destination_selected.emit(id)
				accept_event()
				return
