extends RefCounted

# The last frame of the gate shot and the following walk share one clock.
# The carrier keeps walking if control returns before he reaches the island.
const REEDS=preload("res://mithila/space/dandaka/carving.gd")
const BANK:=Vector2(30.018,5.814)
const FAR:=Vector2(30.018,-21.014)
const PACE:=1.553
const START:=1.941
const STRAW:=Color("c7a048")
const RUSH:=Color("8c7f35")
const DRY:=Color("67412c")
var porter
var stream:MeshInstance3D
var flotsam:Array[Node3D]=[]
var homes:=PackedVector3Array()
var washed:=false
var crossing:=false
var passed:=false
var clock:=-1.
var covered:=.0
var velocity:=.0
var opening:=.0

func setup(d,cleared:bool) -> void:
	porter=d.crowd.people[1].back()
	porter.carrier=true
	porter.welcome=.0
	porter.dye=Color(.563,.0,.0,.48)
	porter.plant(FAR if cleared else BANK,PI if not cleared else 1.86)
	passed=cleared
	covered=BANK.distance_to(FAR) if cleared else .0
	stream=d.middle_channel
	for i in 17:
		var bundle:=REEDS.new()
		var k:=.811+.411*cos(42.51*i)
		for j in 5:
			var a:=Vector3(-.185*k,.013*(j%2),.031*j)
			var b:=Vector3(.173*k+.11*sin(j*1.74),.032*cos(j*1.67),.024*j-.036)
			bundle.rod(a,b,.007+.003*(j%3),.005,RUSH if j%2 else STRAW,5)
			bundle.oval(b,Vector3(.063,.007,.026),RUSH.lightened(.18*j/5.),6)
		bundle.rod(Vector3(-.264,.0,-.041),Vector3(.292,.018,.086),.029,.022,DRY,7)
		var debris:=bundle.finish(d.root)
		var p:=Vector3(30.14+4.35*absf(cos(i*.92)),.08,-.493-i*.367)
		homes.append(p)
		flotsam.append(debris)
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
		mat.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
		debris.material_override=mat
		debris.position=p
		debris.rotation.y=i*3.187
	if cleared:arrive()

# A deliberate scene skip and a reload on the far side share one outcome.
# Advance the carrier across the edit together with the water and debris.
func arrive() -> void:
	clock=START+BANK.distance_to(FAR)/PACE
	covered=BANK.distance_to(FAR)
	porter.home=FAR
	porter.facing=PI-1.284
	porter.carrier=false
	porter.dye.b=.0
	porter.plant(FAR,porter.facing)
	drain(4.)
	passed=true
	crossing=false

func start() -> void:
	clock=.0
	covered=.0
	crossing=false
	passed=false

func drain(t:float) -> void:
	opening=t
	for i in flotsam.size():
		var piece:=flotsam[i]
		var p:=homes[i]
		var u:=smoothstep(.24+i*.063,1.884+i*.112,t)
		# The flow gathers before the opening. Stalks leave the channel at
		# the same height as the water, then pass below the sill.
		var a:=p.lerp(Vector3(34.51+.67*sin(i*1.715),.0,.867),minf(1.,u*1.21))
		a.z+=smoothstep(.77,1.,u)*1.477
		a.y=stream.position.y+.014+.017*sin(i*1.712+t*5.31)-.71*smoothstep(.715,1.,u)
		piece.rotation.y=i*3.187-u*(1.74+.94*sin(i*1.14))
		piece.rotation.x=.136*sin(4.71*t+i)
		piece.position=a
		piece.visible=u<.995
	if t>3.82:washed=true

func tick(w,dt:float) -> void:
	if not porter or passed:return
	if clock<.0:
		if w.hero.position.z<26.:
			for i in flotsam.size():
				flotsam[i].position.y=stream.position.y+.009+.015*sin(i*.84+w.clock*2.76)
		return
	clock+=dt
	if not washed:drain(clock)
	if clock<START or stream.position.y>.0:return
	crossing=true
	var length:=BANK.distance_to(FAR)
	var at:=BANK.move_toward(FAR,covered)
	var nearest:=INF
	for body in [w.hero,w.view.actors.lakshmana]:
		var offset:=Vector2(body.position.x,body.position.z)-at
		if absf(offset.x)<.686 and offset.y<.0:nearest=minf(nearest,-offset.y)
	var pace:=PACE*smoothstep(.744,1.577,nearest)*smoothstep(-.233,.744,length-covered)
	velocity=move_toward(velocity,pace,dt*4.76)
	covered=minf(length,covered+dt*velocity)
	at=BANK.move_toward(FAR,covered)
	var ease:=smoothstep(length-1.07,length,covered)
	porter.plant(at,PI-1.284*ease)
	porter.dye.g=fposmod(covered/porter.height,1.)
	porter.dye.b=minf(1.,velocity/PACE)*(1.-ease)
	if covered>=length-.01:
		porter.home=FAR
		porter.carrier=false
		porter.facing=PI-1.284
		porter.dye.b=.0
		passed=true
		crossing=false
