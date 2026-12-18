extends RefCounted

# A two-handed water offering, aligned with the actor at either river.
# The fall length changes with the height of the palms above the surface.
const RIVER:=-.18
var w
var pool:MeshInstance3D
var thread:MeshInstance3D
var reflection:=ShaderMaterial.new()
var beads:Array[MeshInstance3D]=[]
var water:=false
var poured:=false
var gap:=.0
var next:=.0
var centre:=Vector3.ZERO

func build(journey) -> void:
	w=journey
	var p=w.props
	pool=p.part("cupped",p.root,Vector3.ZERO,.0,false)
	thread=p.part("stream",p.root,Vector3.ZERO,.0,false)
	for k in 9:beads.append(p.part("drops",p.root,Vector3.ZERO,.0,false))
	reflection.shader=preload("res://mithila/space/kosala/libation.gdshader")
	pool.material_override=reflection
	thread.material_override=reflection
	for bead in beads:bead.material_override=reflection
	dry()

func dry() -> void:
	thread.hide()
	pool.hide()
	for bead in beads:bead.hide()

func reach(actor,left:bool,spot:Vector3,normal:Vector3,direction:Vector3,amount:float,grasp:float) -> void:
	var miss:float=w.props.hands.touch(actor,left,spot,normal,direction,amount,grasp)
	if amount>.995:gap=maxf(gap,miss)

func offer(man,spot:Vector3,f:float) -> void:
	var family=w.props.family
	var side:Vector3=man.global_basis.x.normalized()
	var ahead:Vector3=man.global_basis.z.normalized()
	reflection.set_shader_parameter("clock",w.clock)
	var dip:=smoothstep(.023,.24,f)
	var lift:=smoothstep(.267,.546,f)
	var turn:=smoothstep(.59,.721,f)
	var empty:=smoothstep(.658,.84,f)
	var lower:=smoothstep(.864,1.,f)
	var low:=dip*(1.-lift)
	family.body(man).lower(low,.643,true,false,.064)
	family.body(man).bow(.087+.123*turn+.213*lower)
	var weight:=smoothstep(.015,.196,f)*(1.-lower)
	var palms=w.props.hands
	centre=spot+Vector3.UP*(1.14+.17*lift-.23*turn+.05*empty)+ahead*(.42+.086*turn)
	centre.y=lerpf(centre.y,RIVER-.061,low)
	centre+=ahead*(.2*low)
	var normal:=Vector3.UP.rotated(side,.375*turn-.083*lift)
	var straight:=ahead.rotated(side,.65*turn-.341*lift)
	var normals:=[normal+side*.487,normal-side*.487]
	var span:=.052+.035*empty
	for step in 3:
		for k in 2:
			var offset:=side*(span if k==1 else -span)
			centre+=palms.slot(man,k==1).correction(centre+offset,normals[k],straight)
	for k in 2:
		var offset:=side*(span if k==1 else -span)
		reach(man,k==1,centre+offset,normals[k],straight,weight,.201-.104*turn)
	man.bends.sample()
	if not water and f>.21 and centre.y<RIVER+.014:
		water=true
		w.foley.play("eddy",-21.)
		w.props.ripples.splash(centre,-ahead*.28,.412,12)
	pool.visible=f>.233 and f<.85 and centre.y>RIVER-.03
	pool.position=centre+normal*.019
	pool.scale=Vector3(.843,.814,.946)*maxf(.024,1.-empty)
	pool.rotation.x=.226*turn
	var volume:=smoothstep(.635,.684,f)*(1.-smoothstep(.739,.842,f))
	var fall:=centre+ahead*.063-Vector3.UP*.015
	var dist:=maxf(.03,fall.y-RIVER)
	var length:=smoothstep(.638,.701,f)
	var slip:=smoothstep(.811,.869,f)
	thread.visible=volume>.001
	thread.position=fall-Vector3.UP*slip*dist
	thread.scale=Vector3(volume,dist*maxf(.001,length-slip),volume)
	for i in beads.size():
		var bead:=beads[i]
		var s:=(f-.627-.025*i)/.077
		bead.visible=s>.0 and s<1.
		if not bead.visible:continue
		bead.position=fall+Vector3(s*.063*cos(i*5.),-dist*s*s,s*.091*sin(i*1.631))
		bead.scale=Vector3(.63+.15*sin(i),.681+s*.82,.63)
	if f>.686 and f<.907 and f>next:
		if not poured:w.foley.play("eddy",-24.)
		poured=true
		w.props.ripples.splash(fall,ahead*.071,.207,4)
		next=f+.024
	var wake:=RIVER+.053-centre.y
	var pulse:=maxf(smoothstep(.0,.095,wake),volume*length)
	w.district.water.set_shader_parameter("rings",Vector4(fall.x,fall.z,pulse,1.))
