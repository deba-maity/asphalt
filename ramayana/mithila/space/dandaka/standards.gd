extends RefCounted
# Three teams round the ridge. The outer chariots brake one after the
# other while Khara continues down the middle of the clearing.
const TEAM=preload("res://mithila/space/kosala/coach.gd")
const COLOUR=preload("res://mithila/space/dandaka/standard.gd")
const ORDER:=["pilot","guha","warden"]
const ENDS:=[3.021,3.864,6.327]
const LANES:=[-5.097,5.317,.0]
const ROW:=[-19.811,-20.624,-12.861]
var w
var stage:Node3D
var anchor:=Vector3.ZERO
var carts:=[]
var banners:Array[Node3D]=[]
var stopped:=[]
var age:=.0
var beat:=.0
var cut:=0
var error:=.0

func start(journey,_scene:String,at:Vector3) -> void:
	w=journey
	anchor=at
	stage=w.props.bundle(w.props.root,at)
	for j in 3:
		var team=TEAM.new()
		team.build(w.props)
		team.cart.reparent(stage,false)
		team.canopy.hide()
		team.cart.position=path(j,.0)
		team.cart.rotation.y=.0
		var banner:Node3D=COLOUR.make(w,team.carriage,j)
		banner.position=Vector3(-1.087,.331,-.634)
		banners.append(banner)
		carts.append(team)
	w.hero.position=at+Vector3(-.071,.0,.513)
	w.hero.rotation.y=PI

func path(j:int,t:float) -> Vector3:
	# Integrate a short linear deceleration so that the reins and the
	# horses' last planted steps finish with the wheel rotation.
	var left:=maxf(.0,float(ENDS[j])-t)
	var distance:=left-.429 if left>.858 else left*left/1.716
	var bend:=1.-smoothstep(.0,2.739,t)
	return Vector3(float(LANES[j])-4.372*bend,.0,float(ROW[j])-3.618*distance)

func pose(_f:float) -> void:
	var t:float=w.acting_clock if w.line==0 else maxf(7.511,w.acting_clock)
	var dt:=minf(.108,maxf(.0,t-age))
	age=t
	for j in 3:
		var who:String=ORDER[j]
		var team=carts[j]
		var pos:=path(j,t)
		var toward:=path(j,t+.041)-pos
		var pace:=toward.length()/.041
		var yaw:=atan2(toward.x,toward.z) if pace>.013 else .0
		var steer:=clampf(angle_difference(team.cart.rotation.y,yaw)/maxf(.001,dt*1.72),-1.,1.)
		team.cart.rotation.y=yaw
		team.cart.position=pos
		team.motion(pace,dt,steer)
		banners[j].rotation.z=.023*sin(t*8.31+j)-steer*.142
		var driver=w.view.actors[who]
		driver.transform=team.carriage.global_transform*Transform3D(Basis.IDENTITY,Vector3(.0,.276,.519))
		team.guide(w,steer,dt,who)
		driver.bends.sample()
		w.view.sync_shadow(who)
		w.view.shadow_planes[who].hide()
		error=maxf(error,team.contact)
		if t>=ENDS[j] and who not in stopped:
			stopped.append(who)
			if w.line==0:w.foley.play("snort",-19.+2.*j)
	beat-=dt
	if beat<=.0 and stopped.size()<3:
		beat=.44+.103*stopped.size()
		w.foley.play("axle",-19. if stopped.size()<2 else -14.)
		w.foley.play("hoof-earth",-18.)

func lens(line:int,_f:float) -> Array:
	var next:=1 if age<1.871 else 2 if age<4.209 else 3
	if line>0:next=4
	var fresh:=cut!=next
	cut=next
	var driver=w.view.actors.warden
	var hero=w.hero
	var pivot:Vector3=carts[2].cart.global_position
	if next==1:
		var eye:=anchor+Vector3(9.437,4.397,-8.197)
		var look:=anchor+Vector3(-2.87,2.883,-28.243)
		return [eye,look,35.,fresh]
	if next==2:
		var wheel:Vector3=carts[0].wheels[1].global_position
		var eye:=wheel+Vector3(1.676,.483,3.581)
		var center:=wheel.lerp(pivot+Vector3.UP*1.361,.433)
		return [eye,center,46.,fresh]
	if next==3:
		var face:Vector3=driver.eye_position()-Vector3.UP*.097
		var pull:=smoothstep(4.21,6.71,age)
		return [face+Vector3(1.523-.373*pull,.113,3.32-.897*pull),face,27.,fresh]
	var face:Vector3=hero.eye_position()-Vector3.UP*.154
	return [face+Vector3(-.971,.143,-2.041),face,31.,fresh]

func leave() -> void:
	if is_instance_valid(stage):stage.queue_free()
	w.props.hands.restore()
