extends RefCounted

# Keep the entire movement rectangle clear. Both high branches reach in
# from outside the grove and end directly above the falling-comb marks.
const TREES:=[
	[-46.22,21.517,.921,1.132],[-46.82,36.21,-.826,1.384],
	[-46.754,40.129,2.131,.894],[-40.17,19.739,.13,1.128],
	[-35.172,17.684,2.416,1.348],[-29.12,19.791,-1.03,1.082],
	[-23.38,18.194,-.463,1.349],[-19.85,20.164,-2.19,.912],
	[-11.893,31.931,-2.847,.989],[-10.826,17.441,-.428,1.211]]
const ARMS:=[-.253,2.867]
const START:=Vector3(-37.,.0,37.)
const FINISH:=Vector3(-23.,.0,30.)
const EXTENT:=12.971
const SOCKET:=5.208
const TWIG_HEIGHT:=1.977

static func origin(start:Vector3,ahead:Vector3,side:Vector3,i:int) -> Vector3:
	return start+ahead*(4.26+7.08*i)+side*(2*i-1)*2.212+Vector3.UP*(SOCKET-TWIG_HEIGHT)

static func populate(w,root:Node3D) -> void:
	var start:=START
	var ahead:=start.direction_to(FINISH)
	var side:=ahead.cross(Vector3.UP)
	var scenery=w.district.scenery
	var shade:ShaderMaterial
	if not scenery.site_maps.has("honey-run"):
		shade=ShaderMaterial.new()
		shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
		shade.set_shader_parameter("edge",42.)
	if not w.view.stage_branches:w.view.stage_branches=w.props.material.duplicate()
	w.view.stage_branches.set_shader_parameter("garden_wood",true)
	var elders:Array[Transform3D]=[]
	var border:Array[Transform3D]=[]
	for i in 2:
		var turn:=Basis(Vector3.UP,ARMS[i])
		var at:=origin(start,ahead,side,i)-Vector3.UP*(SOCKET-TWIG_HEIGHT)
		elders.append(Transform3D(turn,at-turn.x*EXTENT))
	for row in TREES:
		var turn:=Basis(Vector3.UP,row[2]).scaled(Vector3.ONE*row[3])
		border.append(Transform3D(turn,Vector3(row[0],.0,row[1])))
	for label:String in ["Mahua","OrchardArm"]:
		var poses:Array=elders if label=="OrchardArm" else border
		scenery.group(root,label+"Wood",poses).material_override=w.view.stage_branches
		scenery.group(root,label+"Crown",poses).material_override=w.props.leaves_in_view()
		if shade:
			var shadows:MultiMeshInstance3D=scenery.group(root,label+"Shade",poses)
			shadows.material_override=shade
			shadows.extra_cull_margin=11.
	var angle:=atan2(-ahead.x,-ahead.z)
	var gate:=start+ahead*27.573
	scenery.prop(root,"HoneyLane",start,angle)
	scenery.prop(root,"HoneyGate",gate,angle)
	if shade:
		var footprint:MeshInstance3D=scenery.prop(root,"HoneyGateShade",gate,angle)
		footprint.material_override=shade
		footprint.extra_cull_margin=4.
	var islands:Array[Transform3D]=[]
	for i in 2:
		var sign_x:=2*i-1
		for j in 15:
			var advance:float=-3.652+2.14*j+.423*sin(4.218*j+1.37*i)
			# Both falling combs can travel just beyond the catching area.
			var travel:=clampf(1.-absf(advance-(4.26+7.08*i))*.234,.0,1.)
			var width:=5.486+.784*sin(advance*1.144)+travel*2.486
			var p:=start+ahead*advance+side*width*sign_x
			if p.z>40.168:continue
			var turn:=angle+PI*.5+.439*sin(advance*1.763)
			var size:=1.025+.231*cos(3.427*j+2.012*i)
			islands.append(Transform3D(Basis(Vector3.UP,turn).scaled(Vector3(size,size*.643,size)),p))
	for j in border.size():
		var p:=border[j].origin+Vector3(.66,.0,.411)
		islands.append(Transform3D(Basis(Vector3.UP,1.211*j).scaled(Vector3(1.232,.751,1.232)),p))
	scenery.group(root,"BloomRoot",islands)
	scenery.group(root,"BloomSpray",islands).material_override=w.props.leaves_in_view()
	if shade:scenery.group(root,"BloomShade",islands).material_override=shade

static func twig(w,root:Node3D,at:Vector3) -> MeshInstance3D:
	var cane:MeshInstance3D=w.district.scenery.prop(root,"CombTwig",at+Vector3.UP*TWIG_HEIGHT)
	cane.material_override=w.view.stage_branches
	swing(cane,at)
	return cane

static func swing(cane:MeshInstance3D,tip:Vector3) -> void:
	# The last shoot bends between its socket and the swinging comb.
	# Its end is the point of separation when the harvest begins.
	var up:=cane.position-tip
	var right:=up.cross(Vector3.BACK).normalized()
	cane.basis=Basis(right,up,right.cross(up).normalized())

static func witness(w,root:Node3D,at:Vector3,fresh:bool,angle:float) -> void:
	var key:="FreshCombBed" if fresh else "SpentCombBed"
	w.district.scenery.prop(root,key,at,angle)
	var light:MeshInstance3D=w.district.scenery.prop(root,key+"Shade",at,angle)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
	light.material_override=shade
