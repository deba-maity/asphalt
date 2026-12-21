extends "res://mithila/space/kosala/company.gd"
# Wardrobe keys refer to fitted bodies. A speaker's public name and voice
# always come from this book, including when a performer plays a second part.
func _init() -> void:
	take=preload("res://mithila/space/dandaka/direction.gd").new()

func dress(id:String,world,props) -> void:
	super.dress(id,world,props)
	var who=world.actors[id]
	var costume:={"guha":"viradha" if props.w.area=="viradha" else "trishira" if props.w.area=="trishira" else "dushana",
		"warden":"khara","kaikeyi":"shurpanakha","vasishtha":"agastya","ferryman":"axe"}
	if props.w.area=="janasthana":costume.pilot="trident"
	if id in costume:preload("res://mithila/space/dandaka/harness.gd").new().fit(who,costume[id],props)
	var battle:bool=props.w.area in ["viradha","janasthana","trishira","khara","lances"]
	if id=="guha" and props.w.area=="viradha":
		who.scale*=Vector3(2.41,2.05,2.26)
		who.portrait.material_override.set_shader_parameter("face_shape",Vector4(.28,.16,.008,.02))
	elif id=="kaikeyi":
		who.portrait.material_override.set_shader_parameter("likeness",Vector4(-.17,.06,.11,.19))
		who.portrait.material_override.set_shader_parameter("face_shape",Vector4(.055,.12,.005,-.008))
	elif battle and id in ["guha","pilot","warden","ferryman"]:
		who.scale*=Vector3(1.21,1.14,1.22) if id=="warden" else Vector3(1.08,1.05,1.12)
	else:return
	for mesh:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		for j in mesh.mesh.get_surface_count():
			var cloth:=mesh.get_active_material(j) as ShaderMaterial
			if not cloth or not cloth.shader or not cloth.shader.resource_path.ends_with("brocade.gdshader"):continue
			if id=="kaikeyi":
				cloth.set_shader_parameter("dye",Vector3(.21,.105,.32))
				cloth.set_shader_parameter("fold_trim",Vector4(.86,.40,.14,1.12))
			else:
				var tone:Vector3={"guha":Vector3(.225,.094,.061),"warden":Vector3(.276,.025,.042),"pilot":Vector3(.03,.21,.17),"ferryman":Vector3(.29,.18,.06)}[id]
				cloth.set_shader_parameter("silk_colour",tone)
				cloth.set_shader_parameter("border_colour",Vector3(.79,.48,.22))

func change_cast(first:bool) -> void:
	companions.clear()
	var standard:=["lakshmana","sita"] if view.lead=="rama" else ["rama","sita"]
	companions.assign(walk.target.get("company",standard))
	invited.clear()
	hosts.clear()
	var host:String=walk.target.person
	if host!="" and host not in companions and host!=view.lead:
		invited.append(host)
		var person=cast[host]
		person.stop()
		var side:Vector2=(walk.at()-walk.target_point).normalized()
		if side.length()<.2:side=Vector2.DOWN
		var mark:=host_mark(walk.paths,walk.target)
		person.position=mark
		person.rotation.y=atan2(side.x,side.y)
		hosts[host]=Waiter.new(float(walk.leg)*.731,person.rotation.y)
		if walk.target.task=="bough":
			person.position=walk.place(walk.target_point)+preload("res://mithila/space/dandaka/rescue.gd").LEDGE
			hosts[host].home=person.position
			hosts[host].facing=-.324
	for id:String in cast:
		var actor=cast[id]
		var active:bool=id==view.lead or id in companions or id in invited
		var newly:bool=active and not actor.visible
		showing(id,active)
		actor.set_meta("waiting_host",id in invited)
		actor.walk_clearance=walk.paths
		if id in companions and (first or newly or actor.position.distance_to(hero.position)>8.):
			actor.stop()
			actor.position=arrival_mark(companions.find(id))
			actor.rotation.y=hero.rotation.y

func forest_path() -> bool:
	return walk.view.lead=="rama" and companions.size()>=2 and companions[0]=="lakshmana" and companions[1]=="sita" and walk.area in ["atri","agastya","torrent","dandaka"]

func update(dt:float,initial:=false) -> void:
	super.update(dt,initial)
	if walk.props.porter:walk.props.porter.update()
