extends RefCounted
# The wingtips fold back against the breast. A single morph keeps each
# primary attached to the same shoulder throughout the landing.
const SKIN=preload("res://mithila/space/dandaka/plumage.gdshader")
const MODEL="res://mithila/space/dandaka/dandaka-jatayu.glb"
var root:Node3D
var neck:Node3D
var head:Node3D
var jaw:Node3D
var legs:Node3D
var wings:Array[MeshInstance3D]=[]
var age:=.0
var nod:=.0
var descent=preload("res://mithila/space/dandaka/descent.gd").new()

func build(p) -> Node3D:
	root=p.bundle(p.root,Vector3.ZERO)
	descent.build(p)
	root.hide()
	var bird:PackedScene=load(MODEL)
	var actor:Node3D=bird.instantiate()
	root.add_child(actor)
	var material:=ShaderMaterial.new()
	material.shader=SKIN
	for part:MeshInstance3D in actor.find_children("*","MeshInstance3D"):
		part.material_override=material
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		match part.name:
			"Ruff":neck=part
			"Gaze":head=part
			"Mandible":jaw=part
			"Talons":legs=part
			"West","East":wings.append(part)
	assert(neck and head and jaw and legs and wings.size()==2)
	preload("res://mithila/space/ensemble/companions.gd").raptor(actor,"Jatayu")
	return root

func tick(w,dt:float) -> void:
	age+=dt
	if w.phase=="activity" and w.tasks.mode=="soar":return
	var speaking:bool=w.phase=="scene" and w.line<w.lines.size() and w.lines[w.line][0]=="Jatayu"
	var t:float=w.line_clock if speaking else .0
	var q:=absf(sin(12.4*t)*.76+.24*sin(21.1*t))
	var strength:=.0 if not speaking else smoothstep(.0,.17,t)*(1.-smoothstep(w.line_time-.22,w.line_time,t))
	nod=lerpf(nod,strength*(.035+.09*sin(5.72*t)),minf(1.,dt*7.4))
	jaw.rotation.x=.013+.331*w.director.audio.jaw_opening("Jatayu",strength*q)
	head.rotation.y=.135*sin(1.93*age)+.141*cos(2.77*age)
	head.rotation.x=.146+.068*sin(2.2*age)+nod
	neck.rotation.x=.021*sin(1.92*age)+.59*nod
	neck.rotation.y=.072*cos(age*.83)
	var spread:=.0
	if w.phase=="scene" and w.passage=="wing":spread=descent.approach(w,root)
	var fan:=maxf(spread,.043*pow(maxf(.0,sin(.912*age)),7.))
	legs.rotation.x=spread*1.1
	for wing in wings:
		var s:=signf(wing.position.x)
		wing.set_blend_shape_value(0,fan)
		wing.rotation.z=s*fan*(.112+.315*sin(5.7*age))
		wing.rotation.x=.01*cos(age*2.3)
