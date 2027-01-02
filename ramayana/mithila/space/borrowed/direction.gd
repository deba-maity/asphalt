extends "res://mithila/space/dandaka/direction.gd"

func role(group,name:String) -> String:
	var aliases:Dictionary=group.walk.segment.get("roles",{})
	return aliases.get(name.to_lower(),name.to_lower())

func gather(group) -> Array:
	var names_here:Array=[]
	for row in group.walk.lines:
		var id:=role(group,row[0])
		if id in group.cast and id not in names_here:names_here.append(id)
	for id in [group.view.lead]+Array(group.companions):
		if id not in names_here and names_here.size()<4:names_here.append(id)
	return names_here

func change(group) -> void:
	super.change(group)
	var hero:=role(group,group.walk.lines[group.walk.line][0])
	if hero in names:
		speaker=hero
		if listener==speaker and names.size()>1:listener=names[0] if speaker!=names[0] else names[1]

var trap:Node3D
var captor
var restraint:=preload("res://mithila/space/kosala/grip.gd").new()

func begin(group) -> void:
	super.begin(group)
	if scene!="boundbrothers":return
	trap=Node3D.new()
	group.walk.district.root.add_child(trap)
	captor=preload("res://mithila/space/borrowed/longarms.gd").new()
	captor.create(trap,anchor+Vector3(.0,.0,-6.35))

func play(group,dt:float) -> void:
	if captor:
		restraint.restore()
		group.walk.props.family.restore()
		for i in 2:
			var who=group.cast[["rama","lakshmana"][i]]
			who.position=anchor+Vector3((-1. if i==0 else 1.)*1.373,.0,-.531)
			who.rotation.y=PI
	super.play(group,dt)
	if not captor:return
	var age:float=group.walk.acting_clock
	for i in 2:
		var who=group.cast[["rama","lakshmana"][i]]
		var side:=(-1. if i==0 else 1.)
		var pull:=.07*sin(age*2.38+i*.483)
		var here:Vector3=who.position
		group.walk.props.family.body(who).lower(.164+pull,.331,false,false)
		captor.grasp(i,here+Vector3(side*.474,1.036-pull,-.557),.843,-.44)
		restraint.carry(who,here+Vector3(side*.162,1.131-pull,-.356),.128,.94,.72)
	captor.recoil(age,group.cast[speaker].position,.0,false)

func camera(group,dt:float) -> void:
	if not captor:
		super.camera(group,dt)
		return
	var sign_x:=1. if speaker=="rama" else -1.
	group.walk.view.frame(anchor+Vector3(sign_x*.582,2.83,4.42),anchor+Vector3(-sign_x*.33,1.531,-2.611),49.,dt,instant)
	instant=false

func end(group) -> void:
	if captor:
		restraint.restore()
		group.walk.props.family.restore()
		trap.queue_free()
		trap=null
		captor=null
	super.end(group)
