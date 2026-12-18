extends RefCounted

# The Chitrakuta meadow is an alternative to helping Sita at the water.
# Tracks stop at the edge of the shade. Out in the grass the buck
# changes direction often and keeps checking the approach to the grove.
const DEER=preload("res://mithila/space/kosala/chital.gd")
const START:=Vector3(32.,.0,13.)
const GLADE:=[Vector3(35.831,.0,-8.313),Vector3(30.72,.0,-6.947),
	Vector3(26.762,.0,-10.36),Vector3(34.893,.0,-11.61)]
var w
var stag:=DEER.new()
var stage:=0
var alarm:=.0
var grazing:=.0
var footprints:MultiMeshInstance3D
var alert:=.0

func build(journey) -> void:
	w=journey
	stag.build(w.props,w.props.root,true,.847,"buck")
	stag.deer.position=GLADE[0]
	stag.deer.rotation.y=-1.376
	stag.pose(.24,.0,.21,.0,START)
	var prints:=MultiMesh.new()
	prints.transform_format=MultiMesh.TRANSFORM_3D
	prints.mesh=w.props.PARTS.get_meta("hoofprint")
	prints.instance_count=77
	for i in prints.instance_count:
		var t:=float(i)*.479
		var shift:=minf(1.,t*.091)
		var x:=32.471-.598*cos(t*.621)-13.69*(1.-shift)
		var z:=24.36-t*.861
		var dir:=Basis(Vector3.UP,PI-.179*sin(.621*t)-(.781 if shift<.999 else .0))
		var v:=Vector3(x,.016,z)+dir.x*(.091 if i%2 else -.091)
		prints.set_instance_transform(i,Transform3D(dir.scaled(Vector3(1.427,1.,1.433)),v))
	footprints=MultiMeshInstance3D.new()
	footprints.multimesh=prints
	footprints.material_override=w.props.material
	footprints.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.props.root.add_child(footprints)

func update_leg() -> void:
	var visible:bool=w.leg==w.props.shelter.OFFERING
	stag.deer.visible=visible
	footprints.visible=visible

func animate_stag(dt:float,quiet:bool) -> void:
	if not stag.deer.visible:return
	var current:=stag.deer.position
	var gap:float=w.hero.position.distance_to(current)
	if quiet and gap>42.:return
	var now:=stag.time
	alarm=maxf(.0,alarm-dt)
	grazing=maxf(.0,grazing-dt)
	if gap<5.7 or alarm>.0:
		if gap<5.7:alarm=1.71
		grazing=.0
		if w.hero.position.distance_to(GLADE[stage])<10.6:stage=(stage+2)%GLADE.size()
	var pace:=.0
	var turn:Vector3=GLADE[stage]
	if grazing<=.0:
		if current.distance_to(turn)<.144:
			var step:=1 if sin(now*1.74)>.09 else -1
			stage=posmod(stage+step,GLADE.size())
			if alarm<=.0:grazing=2.946+1.154*sin(now*.347)
		else:
			pace=stag.advance(turn,5.796 if alarm>.0 else .88,dt)
	alert=1. if alarm>.0 else .0
	var attention:=maxf(alert,.817*(1.-smoothstep(5.1,10.,gap)))
	var lower:=smoothstep(.334,1.196,grazing)
	stag.pose(dt,pace,lower,attention,w.hero.position)
