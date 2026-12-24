extends RefCounted
# Lakshmana carries one end and Rama counters the load. Both hands follow
# the same timber as the player changes its inclination and seating.
const POSTS:=[-.895,.895]
const KIN:=["rama","lakshmana"]
const TARGETS:=[Vector2(-.18,-.79),Vector2(.68,-.43),Vector2(-.65,.16)]
const NEED:=[
	"Raise the forked posts. Keep the feet in their sockets.",
	"Guide the lintel onto the forks.",
	"Slide the last leaves beneath the upper course."]
var w
var p
var tools:Node3D
var timber:Array[MeshInstance3D]=[]
var boards:Array[MeshInstance3D]=[]
var bundle:MeshInstance3D
var cursor:=Vector2(.61,.61)
var step:=0
var last:=-1
var lift:=.0
var centered:=false
var err:=.0
var grip_error:=.0
var ready:=false
var residuals:=[.0,.0,.0]

func prepare(owner_walk) -> void:
	w=owner_walk
	p=w.props
	tools=p.bundle(p.home,Vector3.ZERO)
	for s in POSTS:
		timber.append(p.porter.pole(tools,0 if s<.0 else 3))
		boards.append(p.part("stool",tools,Vector3(s,.0,2.54)))
	bundle=p.part("leaf_wrap",tools,Vector3(-1.88,.076,2.77))
	ready=true

func gap() -> Vector2:return TARGETS[step]-cursor

func update(dt:float,i:int,input:Vector2) -> void:
	if not ready:return
	step=mini(i,2)
	var transition:=last!=step
	if transition:
		for item in p.cabin:item.show()
		for index in [0,1,2,3,4,5]:p.cabin[index].visible=step>=[1,1,2,1,2,2][index]
		for pole in timber:pole.visible=step==0
		for board in boards:board.visible=step!=0
		if step==2:bundle.hide()
		last=step
	cursor=(cursor+input*(1.114*dt)).limit_length(1.)
	var error:=gap()
	err=error.length()
	centered=err<.217
	lift=1.-smoothstep(.085,1.42,err)
	var post:=Vector3.ZERO
	var view:Vector3
	var center:Vector3
	var origin:Vector3=p.home.position
	if step==0:
		post=Vector3(.0,.118,2.)
		center=origin+Vector3(.0,1.11,2.3)
		view=center+Vector3(-2.88,1.164,4.419)
	elif step==1:
		post=Vector3(-error.x*.266,2.155-.53*(1.-lift),2.+.191*(1.-lift))
		var cross:MeshInstance3D=p.cabin[3]
		cross.position=post
		cross.rotation.z=-.127*error.y
		center=origin+Vector3(.0,1.66,2.21)
		view=center+Vector3(.57,.49,4.142)
	else:
		p.cabin[3].rotation=Vector3.ZERO
		p.cabin[3].position=Vector3(.0,2.155,2.)
		var sheet:MeshInstance3D=p.cabin[5]
		var hinge:=Vector3(3.074,2.16,1.292)
		var angle:=Basis(Vector3.BACK,-.468*(1.-lift))
		post=hinge+Vector3(.218*(1.-lift),-.476*(1.-lift),-.24*error.x)
		sheet.transform=Transform3D(angle,post-angle*hinge)
		center=origin+Vector3(3.041,1.857,1.31)
		view=center+Vector3(3.38,1.47,3.41)
	for j in 2:
		var s:=1. if j==1 else -1.
		var id:String=KIN[j]
		var person=w.view.actors[id]
		var hold:Vector3
		var along:=Vector3.RIGHT
		var feet:Vector3
		if step==0:
			var pole:=timber[j]
			var a:=.526*(1.-lift)
			var axis:=Vector3(.13*error.x,cos(a),sin(a)).normalized()
			var base:=Vector3(POSTS[j],-.215*lift,2.)
			pole.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)),base)
			hold=base+axis*((1.24+.17*lift-base.y)/axis.y)
			feet=Vector3(hold.x+s*.211,.0,hold.z+.364)
			along=axis
		elif step==1:
			hold=p.cabin[3].transform*Vector3(s*.66,-.077,.028)
			feet=Vector3(hold.x,.233,hold.z+.38)
			boards[j].position=feet-Vector3.UP*.233
		else:
			hold=post+Vector3(.0,-.079,s*.46)
			feet=Vector3(3.421,.233,hold.z)
			boards[j].position=feet-Vector3.UP*.233
			boards[j].rotation.y=PI*.5
			along=Vector3.BACK
		person.position=origin+feet
		person.rotation.y=atan2(hold.x-feet.x,hold.z-feet.z)
		person.acting("promise/Raise",dt,1.06+lift*.593,w.clock,{},.0,"resolve",origin+hold)
		var across:=Vector3.RIGHT if step==0 else Vector3.UP
		for k in 4:
			for sign_x in [-1.,1.]:
				var target:Vector3=origin+hold+along*sign_x*(.103 if step==0 else .167)
				var correction:Vector3=p.hands.slot(person,sign_x>0.).correction(target,across,along)
				if step==0:correction.y=.0
				person.position-=correction
		if step>0:
			var board:=boards[j]
			board.position=person.position-origin-Vector3.UP*person.position.y
			board.scale.y=person.position.y/.233
		for sign_x in [-1.,1.]:
			var target:Vector3=origin+hold+along*sign_x*(.103 if step==0 else .167)
			var gap_to:float=p.hands.touch(person,sign_x>0.,target,across,along,1.,.687)
			grip_error=maxf(grip_error,gap_to)
			residuals[step]=maxf(residuals[step],gap_to)
		w.view.sync_shadow(id)
	var sita=w.view.actors.sita
	sita.position=origin+(Vector3(2.837,.0,2.819) if step<2 else Vector3(2.033,.0,3.154))
	sita.rotation.y=-1.837 if step<2 else 1.619
	sita.acting("promise/GatherHands",dt,w.clock,w.clock,{},.0,"warm",origin+post,true)
	w.view.sync_shadow("sita")
	w.view.frame(view,center,37.,dt,transition)

func complete() -> void:
	p.cabin[5].transform=Transform3D.IDENTITY
	p.cabin[3].rotation=Vector3.ZERO
	p.cabin[3].position=Vector3(0,2.155,2.)
	for item in p.cabin:item.show()
	tools.hide()
	tools.queue_free()
	ready=false

func hud(g) -> void:
	var middle:=Vector2(163.,g.size.y*.538)
	var goal:Vector2=middle+TARGETS[step]*91.
	var point:=middle+cursor*91.
	g.draw_circle(middle,121.,Color("071911a7"),true,-1,true)
	g.draw_arc(middle,105.,.0,TAU,61,Color("ccbc8a"),1.31,true)
	g.draw_line(point,goal,Color("edd499"),1.7,true)
	g.draw_arc(goal,20.,.0,TAU,32,g.MINT if centered else g.GOLD,3.,true)
	g.diamond(point,10.,g.CREAM)
	var label:String="Move the stick" if w.touch else "%s    ·    Align timber"%w.move_keys()
	if centered:label="Fasten now"
	g.text_ink(label,middle+Vector2(.0,149.),19,g.MINT if centered else g.CREAM,305.,true)
