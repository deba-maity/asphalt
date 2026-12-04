extends Node2D

const ART:=preload("res://mithila/catalog.gd")
const MESH:=preload("res://mithila/painted_mesh.gd")
const LATCH:=1.92
const BREAK:=3.22
const END:=4.96
const GRIP_UV:=Vector2(.894,.502)
const TOP:=Vector2(.091,.024)
const BOTTOM:=Vector2(.093,.974)
var upper
var lower
var dims:=Vector2.ZERO
var load_amount:=0.
var time:=0.
var split:=0.
var taut_center:=Vector2.ZERO
var lower_nock:=Vector2.ZERO
var upper_nock:=Vector2.ZERO
var support:=Vector2.ZERO
var pulled:=0.
var resting_on_side:=false

func make() -> void:
	var tex:=ART.texture("shiva-bow")
	dims=tex.get_size()*(364./tex.get_height())
	upper=half(tex,0.,GRIP_UV.y)
	lower=half(tex,GRIP_UV.y,1.)
	pose(0.,Vector2.ZERO)

func half(tex: Texture2D, start: float, finish: float):
	var strip=MESH.new()
	add_child(strip)
	strip.grid(tex,3,18)
	for i in strip.uv.size():
		var uv: Vector2=strip.uv[i]
		strip.uv[i]=Vector2(uv.x,lerpf(start,finish,uv.y))
	return strip

func shape(uv: Vector2, broken_half: bool) -> Vector2:
	var p:=(uv-GRIP_UV)*dims
	var tip:=pow(absf(uv.y-GRIP_UV.y)*2.,1.7)
	p.x-=tip*load_amount*13.
	if resting_on_side: p.x*=lerpf(.36,1.,smoothstep(.84,1.72,time))
	p.y*=1.-tip*load_amount*.055
	if broken_half and split>0.:
		var f:=smoothstep(0.,.52,split)
		var fall:=smoothstep(.15,1.42,split)
		var settle:=sin(maxf(0.,split-.96)*14.)*exp(-5.5*maxf(0.,split-.96))
		p=p.rotated(.88*f+.27*fall+.036*settle)
		p+=Vector2(78.*f+43.*fall,-29.*sin(PI*f)+139.*fall)
	return p

func pose(t: float, stance: Vector2) -> void:
	time=t
	var lift:=smoothstep(.82,LATCH,t)
	var raise:=smoothstep(1.31,2.07,t)
	var tension:=smoothstep(1.97,BREAK,t)
	split=maxf(0.,t-BREAK)
	var relax:=smoothstep(BREAK,BREAK+.085,t)
	var rest:=smoothstep(3.53,END,t)
	var kick:=sin(split*29.)*exp(-8.*split)
	load_amount=tension*(1.-relax)
	pulled=tension
	position=stance+Vector2(78.+8.*lift+20.*tension-22.*rest,-124.-91.*lift-34.*raise-11.*tension+64.*rest+6.*kick)
	rotation=-1.48+1.30*lift+.20*raise-.43*rest+.044*kick
	for strip in [upper,lower]:
		for i in strip.uv.size():
			strip.posed[i]=shape(strip.uv[i],strip==upper)
		strip.queue_redraw()
	upper_nock=shape(TOP,true)
	lower_nock=shape(BOTTOM,false)
	var upper_intact:=shape(TOP,false)
	taut_center=(upper_intact+lower_nock)*.5+Vector2(-22.*load_amount,-7.*load_amount)
	support=shape(Vector2(.88,.405),false)
	queue_redraw()

func in_scene(local_point: Vector2) -> Vector2:
	return transform*local_point

func _draw() -> void:
	var shade:=Color("493325")
	var light:=Color("e1c18a")
	if split<=.001:
		var string:=PackedVector2Array([upper_nock,taut_center,lower_nock])
		draw_polyline(string,shade,2.,true)
		draw_polyline(string,light,.88,true)
	else:
		var sag:=smoothstep(0.,.68,split)
		var center:=upper_nock.lerp(lower_nock,.51)+Vector2(-5.,36.+47.*sag)
		var string:=PackedVector2Array()
		for i in 17:
			var f:=i/16.
			string.append(upper_nock.bezier_interpolate(upper_nock.lerp(center,.69),lower_nock.lerp(center,.76),lower_nock,f))
		draw_polyline(string,light,1.25,true)
		if split<.49:
			for i in 7:
				var vel:=Vector2(-48.+i*21.,-48.-13.*(i%3))
				var chip:=vel*split+Vector2(0.,165.*split*split)
				draw_line(chip,chip+Vector2(4.9,1.5).rotated(i*.91+split*7.),Color(.89,.70,.30,1.-split/.49),1.8,true)
