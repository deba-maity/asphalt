extends RefCounted
# Viradha carries his captives by the waist. Both brothers close their
# hands on a forearm. Each palm is solved in its own skeleton's space.
var error:=.0
var grasp:=.0

func hold(w,giant,who,side:float,age:float,force:float,loosen:=.0) -> Vector3:
	var hands=w.props.hands
	var left:=side>.0
	var arm=hands.slot(giant,left)
	var root:Vector3=giant.position
	var x:Vector3=giant.global_basis.x.normalized()*side
	var z:Vector3=giant.global_basis.z.normalized()
	var shoulder:Vector3=giant.rig.to_global(giant.rig.get_bone_global_pose(arm.upper).origin)
	var pull:=sin(force*PI*.5)
	var shake:=.027*sin(age*8.)+.018*sin(age*19.26)
	var place:=shoulder+x*(.36+.174*pull)+z*(.892+.088*pull)-Vector3.UP*(.486+.361*pull+shake)
	var normal:=(-x+Vector3.UP*.21-z*.1).normalized()
	var along:Vector3=(Vector3.UP*.24+z).normalized()
	place+=arm.correction(place,normal,along)
	var residual:float=hands.touch(giant,left,place,normal,along,1.-loosen,.68)
	if loosen<=.001:error=maxf(error,residual)
	var wrist:Vector3=giant.rig.to_global(giant.rig.get_bone_global_pose(arm.palm).origin)
	var bar:Vector3=giant.rig.to_global(giant.rig.get_bone_global_pose(arm.fore).origin)
	var lever:=wrist.lerp(bar,.126)
	var pos:=place+x*.107-z*.161-Vector3.UP*1.194
	var ground:=root+x*1.61+z*1.535
	who.position=pos.lerp(ground,loosen)
	who.rotation.y=giant.rotation.y-side*lerpf(1.172,2.621,loosen)
	who.rotation.z=side*(.127+.157*pull+.067*sin(age*5.8))*(1.-loosen)
	who.rotation.x=(.096*sin(age*4.12)+.18*pull)*(1.-loosen)
	var grip:Vector3=hands.balance(who,lever+Vector3.UP*.083,.142)
	var clearance:float=hands.carry(who,grip,.142,1.-loosen,.741)
	if loosen<=.001:grasp=maxf(grasp,clearance)
	return place

func seize(w,giant,age:float,force:float,loosen:=.0) -> void:
	hold(w,giant,w.view.actors.sita,-1.,age,force,loosen)
	w.view.sync_shadow("sita")

func brothers(w,giant,age:float,force:float,index:int,loosen:=.0) -> Vector3:
	var target:=Vector3.ZERO
	for id in ["rama","lakshmana"]:
		var other:bool=id=="lakshmana"
		var side:=1. if other else -1.
		var active:bool=other==(index==0)
		var wrist:=hold(w,giant,w.view.actors[id],side,age+(1. if other else .0),force*(1. if active else .46),loosen)
		if active:target=wrist
		w.view.sync_shadow(id)
	return target

func spear(w,giant,weapon,age:float,force:float) -> Vector3:
	var center:=Vector3(.653,2.29,.813)
	var lunge:=smoothstep(.37,.96,force)
	center+=Vector3(-.183*lunge,.14*cos(5.7*age)-.41*lunge,.19*lunge)
	weapon.global_position=giant.global_position+giant.global_basis.orthonormalized()*center
	weapon.rotation=Vector3(.51+1.39*lunge,giant.rotation.y-.15,-.325+.29*lunge)
	var palm:Vector3=weapon.global_position
	var direction:Vector3=weapon.global_basis.y
	var normal:=Vector3.LEFT
	var hand=w.props.hands.slot(giant,true)
	palm+=hand.correction(palm,normal,direction)
	weapon.global_position=palm
	error=maxf(error,w.props.hands.touch(giant,true,palm,normal,direction,1.,.874))
	return palm+direction*1.157
