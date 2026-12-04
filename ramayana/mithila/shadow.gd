extends Node2D

static var wash: GradientTexture2D
var footprint:=42.
var reach:=55.
var contact_a:=Vector2(-15.,0.)
var contact_b:=Vector2(17.,-2.)

func _ready() -> void:
	if wash==null:
		wash=GradientTexture2D.new()
		var pigment:=Gradient.new()
		pigment.offsets=PackedFloat32Array([0.,.26,.68,1.])
		pigment.colors=PackedColorArray([Color("65432cb0"),Color("67472e91"),Color("79543d4f"),Color("805d4200")])
		wash.gradient=pigment
		wash.width=96
		wash.height=48
		wash.fill=GradientTexture2D.FILL_RADIAL
		wash.fill_from=Vector2(.5,.5)
		wash.fill_to=Vector2(1.,.5)

func contacts(first: Vector2, second: Vector2) -> void:
	contact_a=first
	contact_b=second
	queue_redraw()

func _draw() -> void:
	if wash:
		draw_texture_rect(wash,Rect2(-footprint-reach,-8.,footprint*2.+reach,17.),false,Color(1,1,1,.64))
		for point in [contact_a,contact_b]:
			draw_texture_rect(wash,Rect2(point.x-17.,point.y-3.8,37.,7.6),false)
