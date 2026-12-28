extends "res://mithila/space/kosala/company.gd"
# Wardrobe keys refer to fitted bodies. A speaker's public name and voice
# always come from this book, including when a performer plays a second part.
# Sash and dhoti retain each commander's colours under the breastplate.
const WAR_CLOTH:={
	"khara":[Vector3(.46,.094,.105),Vector3(.354,.064,.083)],
	"trishira":[Vector3(.091,.337,.334),Vector3(.178,.229,.321)],
	"viradha":[Vector3(.31,.174,.084),Vector3(.348,.181,.105)],
	"dushana":[Vector3(.53,.127,.067),Vector3(.111,.237,.213)],
	"axe":[Vector3(.3,.168,.061),Vector3(.371,.25,.164)],
	"trident":[Vector3(.043,.247,.201),Vector3(.348,.156,.121)]
}

func _init() -> void:
	take=preload("res://mithila/space/dandaka/direction.gd").new()

func dress(id:String,world,props) -> void:
	super.dress(id,world,props)
	var who=world.actors[id]
	var costume:={"guha":"viradha" if props.w.area=="viradha" else "trishira" if props.w.area=="trishira" else "dushana",
		"warden":"khara","kaikeyi":"shurpanakha","vasishtha":"agastya","ferryman":"axe"}
	if props.w.area=="janasthana":costume.pilot="trident"
	if props.w.area in ["atri","viradha","dandaka","janasthana","trishira","khara","lances","torrent","homefire","ascent","sage","agastya","sharabhanga","sutikshna","panchavati"]:
		var names:={"mother":"anasuya","potter":"mala","bharadvaja":"sutikshna","valmiki":"atri" if props.w.area=="atri" else "sharabhanga","prince":"tumburu" if props.w.area=="viradha" else "prince","guha":costume.guha,"warden":"khara","kaikeyi":"shurpanakha","vasishtha":"agastya"}
		if props.w.area in ["dandaka","torrent"]:names.pilot="venu"
		if props.w.area=="janasthana":
			names.pilot="mahakapala"
			names.ferryman="pramathi"
		if names.has(id):who.studio_fit.assign(who,names[id])
	preload("res://mithila/space/dandaka/forest_costumes.gd").identity(who,id,costume.get(id,""),props)
	if id in costume:preload("res://mithila/space/dandaka/harness.gd").new().fit(who,costume[id],props)
	var battle:bool=props.w.area in ["viradha","janasthana","trishira","khara","lances"]
	if id=="guha" and props.w.area=="viradha":
		who.scale*=Vector3(2.41,2.05,2.26)
	elif id=="kaikeyi":
		# These adjustments sit under Shurpanakha's own sculpt in atelier.
		# Keep the profile continuous from the nose to the moving lower lip.
		who.portrait.material_override.set_shader_parameter("likeness",Vector4(.079,.076,-.027,.046))
		who.portrait.material_override.set_shader_parameter("face_shape",Vector4(.006,-.008,.00035,.0021))
	elif battle and id in ["guha","pilot","warden","ferryman"]:
		who.scale*=Vector3(1.21,1.14,1.22) if id=="warden" else Vector3(1.08,1.05,1.12)
	else:return
	for mesh:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh:continue
		for j in mesh.mesh.get_surface_count():
			var cloth:=mesh.get_active_material(j) as ShaderMaterial
			if not cloth or not cloth.shader or not cloth.shader.resource_path.ends_with("brocade.gdshader"):continue
			if id=="kaikeyi":
				var fabric=cloth.get_shader_parameter("needlework")
				var blouse:bool=fabric and fabric.resource_path.ends_with("sita-choli-weave.webp")
				cloth.set_shader_parameter("dye",Vector3(.122,.149,.26) if blouse else Vector3(.36,.082,.196))
				if not blouse:
					cloth.set_shader_parameter("sari_weave",2)
					cloth.set_shader_parameter("fold_trim",Vector4(.75,.365,.124,1.12))
			else:
				var kit:Array=WAR_CLOTH[costume.get(id,"trident")]
				cloth.set_shader_parameter("silk_colour",kit[0])
				cloth.set_shader_parameter("border_colour",kit[1])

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
