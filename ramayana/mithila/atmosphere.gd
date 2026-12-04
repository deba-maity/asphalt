extends Node2D

const ART:=preload("res://mithila/catalog.gd")
var scene:=""
var quality:=0
var clock:=0.
var flames: Array[Texture2D]=[]
var altar:=Vector2(640.,526.)
var seeds:=PackedVector2Array()
var glints:=PackedFloat32Array()
var prints: Array[Vector4]=[]
var last_facing: Array[int]=[]

func dust(point: Vector2,facing: int,strength: float) -> void:
	if prints.size()>=6:
		prints.pop_front()
		last_facing.pop_front()
	prints.append(Vector4(point.x,point.y,clock,strength))
	last_facing.append(facing)

func make(id: String) -> void:
	scene=id
	if scene=="wedding":
		for i in [1,3]: flames.append(ART.texture("flame-"+str(i)))
	var random:=RandomNumberGenerator.new()
	random.seed=171063
	for i in 55:
		seeds.append(Vector2(random.randf(),random.randf()))
		glints.append(random.randf_range(0.,TAU))

func advance(t: float, tier: int) -> void:
	clock=t
	while not prints.is_empty() and clock-prints[0].z>.49:
		prints.pop_front()
		last_facing.pop_front()
	quality=tier
	queue_redraw()

func _draw() -> void:
	for j in prints.size():
		var step:=prints[j]
		var age:=clampf((clock-step.z)/.49,0.,1.)
		for i in [2,3,5][quality]:
			var speck:=Vector2(step.x,step.y)+Vector2(-last_facing[j]*(3.+i*3.2)*age,-sin(age*PI)*(.8+i*1.27)*step.w)
			draw_circle(speck,1.2+age*(.9+.40*i),Color(.73,.51,.27,.20*(1.-age)),true,-1.,true)
	if scene=="wedding":
		draw_fire()
	elif scene=="road" and quality>0:
		# Sparse opaque leaves give depth cues during a walking camera move.
		var count:=7 if quality==1 else 14
		for i in count:
			var p:=seeds[i]
			var cycle:=fposmod(p.y+clock*(.043+p.x*.021),1.)
			var x:=p.x*1880.+cycle*155.+sin(6.*cycle+glints[i])*16.
			var y:=-60.+cycle*490.
			var extent:=Vector2(2.1+2.4*p.y,0.).rotated(glints[i]+2.2*cycle)
			draw_line(Vector2(x,y)-extent,Vector2(x,y)+extent,Color("d49948") if i%3==0 else Color("63713e"),1.5,true)

func draw_fire() -> void:
	if flames.is_empty(): return
	var flutter:=sin(clock*4.7)+.40*sin(clock*10.1)
	var h:=39.+3.*flutter
	var w:=32.+2.3*sin(clock*5.1)
	var left:=altar+Vector2(-10.,.5)
	var right:=altar+Vector2(10.,1.)
	draw_texture_rect(flames[1],Rect2(left-Vector2(14.,h*.68),Vector2(26.,h*.68)),false,Color(1,1,1,.94))
	draw_texture_rect(flames[0],Rect2(right-Vector2(w*.5,h),Vector2(w,h)),false)
	for i in [4,11,20][quality]:
		var p:=seeds[i+12]
		var age:=fposmod(p.y+clock*(.26+p.x*.21),1.)
		var at:=altar+Vector2((p.x-.5)*47.+sin(age*4.+glints[i])*5.+age*12.,-8.-age*78.)
		draw_circle(at,lerpf(1.5,.45,age),Color(1.,.67,.23,pow(1.-age,1.4)),true,-1.,true)
