extends Control

var settled := false

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	size=Vector2(32,32)
	hide()

func place(at: Vector2,ready_to_loose: bool) -> void:
	position=at-size*.5
	if settled!=ready_to_loose:
		settled=ready_to_loose
		queue_redraw()
	show()

func _draw() -> void:
	var center:=size*.5
	var ink:=Color("f2cf83") if settled else Color("eee9d5")
	for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var from: Vector2=center+direction*(4. if settled else 6.)
		var to: Vector2=center+direction*(9. if settled else 11.)
		draw_line(from,to,Color("111d1ae0"),3.,true)
		draw_line(from,to,ink,1.25,true)
	draw_circle(center,1.3,ink)
