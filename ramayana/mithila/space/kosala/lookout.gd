extends RefCounted
# A short look through a deliberately restricted field of view. Each
# discovery uses the world position of the actual marker in the district.
const CLUES:={
	"echo":["Trace the rustle in the reeds","Listen for water beyond the bank"],
	"avenue":["Find the blue sign above the steps","Find the lotus over the market"],
	"ganga":["Locate the white water over the rocks","Find the pennant on the far bank"],
	"hills":["Locate the sun over the eastern pass","Find the leaf by the bamboo grove"],
	"army":["Find the sun standard of Kosala","Identify the tree on the second banner","Find the king’s elephant. Look above the saddle."]
}
var w
var eye:=Vector3.ZERO
var aim:=Vector2.ZERO
var wanted:=Vector2.ZERO
var key:=""
var index:=0
var error:=Vector2.ZERO
var located:=[]
var subject:=Vector3.ZERO
var zoom:=.0
var held:=.0
var confirmation:=.0
var found:=""
var centred:=false
var elapsed:=.0

func start(owner_walk) -> void:
	w=owner_walk
	key=w.target.view
	index=0
	zoom=.0
	elapsed=.0
	confirmation=.0
	held=.0
	located.clear()
	var height:float={"echo":2.472,"avenue":16.5,"ganga":9.1,"hills":13.6,"army":15.3}[key]
	eye=w.place(w.target_point)+Vector3.UP*height
	if key=="army":eye=w.props.ridge.climb.VIEWPOINT
	locate()
	var offset:=.32 if key=="army" else .47
	aim=wanted+Vector2(offset,.085)
	photograph(.0)

func locate() -> void:
	if key=="army" and index==2:
		# The third clue is an absence. Aim at the actual lead elephant's
		# saddle once the column halts, without adding a phantom marker.
		var column=w.props.ridge.marching
		column.halt()
		subject=column.front*Vector3(.0,3.336,.0)
	else:
		var node:MeshInstance3D=w.props.targets[key][index]
		var box:=node.get_aabb()
		subject=node.to_global(box.get_center()+Vector3.UP*box.size.y*.19)
	if key=="echo":subject=Vector3(-34.,-.116,-36.66) if index==0 else Vector3(-19.,-.113,-36.73)
	var delta:=subject-eye
	wanted=Vector2(atan2(delta.x,-delta.z),asin(-delta.normalized().y))
	error=Vector2(angle_difference(aim.x,wanted.x),wanted.y-aim.y)
	centred=false
	held=.0

func drag(relative:Vector2) -> void:
	if confirmation<=.0:aim+=relative*.0036

func centre() -> void:
	if centred and confirmation<=.0:
		held=1.
	else:
		w.message_for("Follow the gold pointer to the landmark.",2.)

func photograph(dt:float) -> void:
	aim.x=wrapf(aim.x,-PI,PI)
	aim.y=clampf(aim.y,-.29,1.47)
	var axis:=Vector3(sin(aim.x)*cos(aim.y),-sin(aim.y),-cos(aim.x)*cos(aim.y))
	w.view.frame(eye,eye+axis*28.,43.-20.*zoom,dt,true,false)

func tick(dt:float,raw:Vector2) -> bool:
	elapsed+=dt
	w.acting.update(dt)
	if key=="echo":w.acting.showing("prince",false)
	if key=="army":
		w.view.actors.lakshmana.hide()
		w.view.shadow_planes.lakshmana.hide()
	if confirmation>.0:
		confirmation-=dt
		aim.x=lerp_angle(aim.x,wanted.x,1.-exp(-dt*8.))
		aim.y=lerpf(aim.y,wanted.y,1.-exp(-dt*8.))
		zoom=move_toward(zoom,1.,dt*1.47)
		if confirmation<=.0:
			confirmation=.0
			index+=1
			if index==CLUES[key].size():
				if key=="army":w.view.actors.lakshmana.show()
				if key=="echo":w.acting.showing("prince",true)
				w.chosen[key]=located.duplicate()
				return true
			locate()
			elapsed=.0
	else:
		if raw.length()>.06:w.director.played_seconds+=dt
		aim+=raw*Vector2(1.28,.82)*dt
		error=Vector2(angle_difference(aim.x,wanted.x),wanted.y-aim.y)
		centred=error.length()<.109
		held=held+dt if centred else .0
		zoom=move_toward(zoom,minf(.33,held),dt*1.86)
		if held>=.47:
			found="No white parasol" if key=="army" and index==2 else w.props.LOOKOUT[key][index][0]
			if key!="echo":w.director.audio.effect("promise-arrival",-18.)
			located.append(found)
			confirmation=2.21 if key=="army" and index==2 else 1.39
	photograph(dt)
	return false
