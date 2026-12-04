extends RefCounted

# Isolate parts of the same forest frame at a fixed camera and a fixed render scale.
const CASES:=["complete","no-canopies","no-understory","no-ground","no-actors","no-contact","no-water","sky-and-interface","interface","complete-repeat"]
var index:=-1
var since:=0.
var changed:=0.
var restore: Dictionary={}
var sky_mode:=Environment.BG_SKY

func tick(director,delta: float) -> bool:
	var stage=director.stage
	if index<0:
		director.profile.adaptive=false
		director.budget.current=.72
		director.budget.apply_scale(director.get_window())
		sky_mode=stage.camera.environment.background_mode
		stage.hero.position=Vector3(1.,0.,-18.4)
		stage.yaw=-.13
		stage.mark=2
		stage.place_sign()
		for item: GeometryInstance3D in stage.find_children("*","GeometryInstance3D",true,false):
			restore[item]=item.layers
		change(stage)
	since+=delta
	changed+=delta
	if since>=9.:
		change(stage)
		if index>=CASES.size(): return true
	return false

func change(stage) -> void:
	index+=1
	since=0.
	changed=0.
	for item: GeometryInstance3D in restore:
		if is_instance_valid(item): item.layers=restore[item]
	stage.camera.environment.background_mode=sky_mode
	if index>=CASES.size(): return
	var id: String=CASES[index]
	if id=="interface": stage.camera.environment.background_mode=Environment.BG_COLOR
	for item: GeometryInstance3D in restore:
		if not is_instance_valid(item): continue
		var omit:=false
		match id:
			"no-canopies":
				for c: Node3D in stage.grove.canopies: omit=omit or c.is_ancestor_of(item)
			"no-understory":
				omit=item.get_parent()==stage.grove
			"no-ground":
				omit=str(item.name)=="Earth"
			"no-actors":
				omit=stage.hero.is_ancestor_of(item) or stage.deer.is_ancestor_of(item)
			"no-contact": omit=item==stage.shadow or item==stage.deer_shadow
			"no-water": omit=str(item.name) in ["RiverLight","ShallowRun"]
			"sky-and-interface","interface": omit=true
		if omit: item.layers=0

func bucket() -> String:
	if index<0 or index>=CASES.size() or changed<1.4: return "settle"
	return CASES[index]
