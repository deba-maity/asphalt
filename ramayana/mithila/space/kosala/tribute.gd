extends RefCounted
# Rama gathers fruit. Lakshmana crushes it with the plums and carries
# the offering on the way down. The tray persists across checkpoints.
const TREE:=Vector3(-28.,.0,-15.)
const BOWL:=TREE+Vector3(.144,.0,.026)
const FRUIT:=TREE+Vector3(-.299,.046,.436)
const TRAY:=TREE+Vector3(.251,.0,-.423)
const PEOPLE:=["rama","lakshmana","sita","bharata","shatrughna"]
const SIDES:=[Vector3(-.834,.0,.317),Vector3(.816,.0,-.053),Vector3(.377,.0,-1.611),Vector3(1.957,.0,.106),Vector3(-1.276,.0,-1.524)]
var w
var tray:MeshInstance3D
var fruit:MeshInstance3D
var stone:MeshInstance3D
var pestle:MeshInstance3D
var meal:MeshInstance3D
var offering:MeshInstance3D
var darbha:MeshInstance3D
var fresh:Array[MeshInstance3D]=[]
var before:Dictionary={}
var touched:=false
var ground:=false
var placed:=false
var beats:=0
var gap:=.0
var next:=.153

func build(journey) -> void:
	w=journey
	var p=w.props
	var scatter:MeshInstance3D=p.part("forage",p.root,TREE,.0,false)
	scatter.scale=Vector3(1.19,1.,1.36)
	var tree:MeshInstance3D=w.district.object("Mango",TREE+Vector3(-1.917,.0,-.497))
	tree.scale=Vector3.ONE*1.69
	var rng:=RandomNumberGenerator.new()
	rng.seed=3177
	for i in 11:
		var spread:=Vector3(-1.44+rng.randf()*.458,.045,rng.randf_range(-.931,.91))
		var fallen:MeshInstance3D=p.part("ingudi_fruit",p.root,TREE+spread,.0,false)
		fallen.rotation.y=1.68*sin(7.522*i)
		fallen.rotation.z=1.361
	fruit=p.part("ingudi_fruit",p.root,FRUIT,.0,false)
	tray=p.part("small_tray",p.root,TRAY,.0,false)
	stone=p.part("grindstone",p.root,BOWL,.0,false)
	pestle=p.part("pestle",p.root,TREE+Vector3(.382,.0,.314),.0,false)
	meal=p.part("pulp",p.root,BOWL+Vector3.UP*.094,.0,false)
	offering=p.part("pinda",tray,Vector3(.0,.086,.0),.0,false)
	darbha=p.part("darbha",tray,Vector3(.0,.021,.0),.0,false)
	darbha.scale=Vector3(.58,.71,.477)
	for k in 6:
		var colour:MeshInstance3D=p.part("red_fig" if k%2==0 else "ingudi_fruit",stone,Vector3(.07*sin(k*1.766),.154,.07*cos(k*1.766)),.0,false)
		colour.scale=Vector3.ONE*(.604 if k%2==0 else 1.)
		colour.rotation.x=1.217
		fresh.append(colour)
	set_tool()
	w.view.has_shown=false

func set_tool() -> void:
	pestle.position=TREE+Vector3(.391,.073,.243)
	pestle.rotation=Vector3(1.482,-.114,.0)

func update_leg() -> void:
	var first:bool=w.leg==0
	fruit.visible=first
	meal.hide()
	for item in fresh:item.visible=first
	tray.visible=w.leg<2
	offering.visible=not first
	darbha.visible=not first
	set_tool()
	if w.leg==1:bear()

func centre(who) -> Vector3:
	var target:Vector3=w.props.family.bind_point(who,"spine_03",Vector3(.0,-.134,.409))
	return w.props.hands.balance(who,target,.196)

func bear() -> void:
	var brother=w.view.actors.lakshmana
	var focus:=centre(brother)
	tray.position=focus-Vector3.UP*.044
	tray.rotation.y=brother.rotation.y
	w.props.hands.carry(brother,focus,.196,1.,.236)
	brother.bends.sample()

func follow(initial:bool) -> void:
	if (initial or w.phase=="roam") and w.leg==1:bear()

func begin() -> void:
	for j in PEOPLE.size():
		var who=w.view.actors[PEOPLE[j]]
		before[PEOPLE[j]]=who.transform
		who.position=TREE+SIDES[j]
		who.rotation.y=atan2(-SIDES[j].x,-SIDES[j].z)
		who.stop()
		who.travelling=false
	w.view.has_shown=false

func finish() -> void:
	for id in PEOPLE:w.view.actors[id].transform=before[id]
	w.view.has_shown=false
	set_tool()

func palm(who,left:bool,point:Vector3,grip:float,amount:float,along:Vector3=Vector3.ZERO) -> void:
	var forward:Vector3=who.global_basis.z.normalized()
	var axis:Vector3=who.global_basis.x.normalized()
	var direction:Vector3=(Vector3.DOWN*.851+forward*.496) if along.is_zero_approx() else along
	var error:float=w.props.hands.touch(who,left,point,axis,direction,amount,grip)
	if amount>.998:gap=maxf(gap,error)
	who.bends.sample()

func prepare(dt:float,f:float) -> void:
	var a=w.view.actors
	var family=w.props.family
	var rama=a.rama
	var brother=a.lakshmana
	for j in PEOPLE.size():
		var who=a[PEOPLE[j]]
		var target:Vector3=fruit.position if f<.342 else BOWL
		var clip:String="promise/GatherHands" if j>1 else who.rest_clip
		if not who.player.has_animation(clip):clip=who.rest_clip
		who.acting(clip,dt,w.acting_clock+f*8.617+.493*j,w.clock,{},.0,"loss",target,true)
		w.view.sync_shadow(PEOPLE[j])
	var low:=smoothstep(.0,.13,f)
	var pluck:=smoothstep(.088,.232,f)
	var deliver:=smoothstep(.263,.402,f)
	var release:=smoothstep(.397,.453,f)
	var pick:=pluck*(1.-release)
	rama.rotation.y=1.472+.592*deliver
	rama.position=TREE+SIDES[0]+Vector3(.404*deliver,.0,-.052*deliver)
	family.body(rama).lower(low,.314+1.031*pluck-.291*deliver-.708*release,true,false,.213*pick)
	family.body(rama).bend("neck_01",-.316*pick)
	family.body(rama).bend("Head",-.197*pick)
	fruit.position=FRUIT.lerp(BOWL+Vector3(.003,.171,.021),deliver)+Vector3.UP*.201*sin(deliver*PI)
	var transfer:=fruit.position
	transfer.y+=.054*smoothstep(.369,.424,f)
	if f>.409:
		fruit.position.y=lerpf(.172,.119,smoothstep(.418,.51,f))
	if f<.449:palm(rama,false,transfer,.39,pick)
	else:rama.bends.sample()
	fruit.visible=f<.538
	touched=touched or pick>.993
	var lean:=smoothstep(.194,.385,f)
	var grasp:=smoothstep(.309,.431,f)
	var lift:=smoothstep(.431,.517,f)
	var crush:=clampf((f-.517)/.271,.0,1.)
	var up:=smoothstep(.789,.886,f)
	var let_go:=smoothstep(.866,.902,f)
	var transfer_pulse:=smoothstep(.791,.875,f)
	var sit:=smoothstep(.079,.244,f)
	brother.position=TREE+SIDES[1]+Vector3(-.078,.0,-.043)*lift*(1.-up)
	brother.rotation.y=-1.479+.224*lean-.417*up
	family.body(brother).lower(sit,.21+1.104*lean-.23*lift-.172*let_go+.314*transfer_pulse,true,false,.187*lean-.093*lift+.099*transfer_pulse)
	family.body(brother).bend("neck_01",-.36*lean)
	family.body(brother).bend("Head",-.147*lean)
	var handle:=TREE+Vector3(.371,.088,.417)
	var action:=cos(6.*PI*crush)
	var point:=BOWL+Vector3(.0,.463+.137*action,.0)
	var goal:=handle.lerp(point,lift*(1.-up))
	goal.y+=sin(lift*PI)*.083+sin(up*PI)*.163
	var take:=grasp*(1.-let_go)
	pestle.rotation=Vector3(1.482*(1.-lift+up),-.114,.031*sin(6.*PI*crush))
	pestle.position=goal-pestle.basis.y*.179
	if take>.001:palm(brother,true,goal,.78,take,Vector3(-.71,-.61,.281))
	else:brother.bends.sample()
	var progress:=smoothstep(.0,.744,crush)
	for item in fresh:item.visible=progress<.617
	meal.visible=progress>.16 and f<.851
	meal.scale=Vector3.ONE*(.397+.876*progress)
	if crush>next and beats<3:
		w.foley.play("timber",-17.)
		beats+=1
		next+=.333
	ground=crush>=.94

	var scoop:=smoothstep(.776,.881,f)
	var drop:=smoothstep(.954,.992,f)
	var balls:=smoothstep(.849,.974,f)
	darbha.show()
	offering.visible=f>=.851
	var fill:=BOWL+Vector3(.0,.141,-.009)
	var put:=TRAY+Vector3(.0,.086,.0)
	var lump:=fill.lerp(put,balls)+Vector3.UP*.169*sin(PI*balls)
	offering.global_position=lump
	if scoop>.0:
		var amount:=scoop*(1.-drop)
		palm(brother,false,lump+Vector3.UP*.054,.487,amount)
	placed=balls>=.978
	var at:=TREE+Vector3(.0,.693,.0)
	var eye:=at+Vector3(-.479+.73*f,.817,3.394-1.653*f)
	var fov:=36.
	if f>.161 and f<.414:
		at=transfer.lerp(BOWL,.214)+Vector3.UP*.058
		eye=at+Vector3(.676,.714,.42)
		fov=31.
	elif f>.499 and f<.811:
		at=BOWL+Vector3(.0,.271,.0)
		eye=at+Vector3(-.125,.841,1.119)
		fov=32.
	elif f>=.811:
		at=TRAY+Vector3(.0,.147,.066)
		eye=at+Vector3(-.259,.991,-1.263)
		fov=29.
	w.view.frame(eye,at,fov,dt,true)

func pose(line:int,f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	for j in PEOPLE.size():
		var who=a[PEOPLE[j]]
		who.position=TREE+SIDES[j]
		who.rotation.y=atan2(-SIDES[j].x,-SIDES[j].z)
	offering.show()
	darbha.show()
	tray.rotation.y=-1.554
	var lift:=smoothstep(.311,.732,f) if line==0 else 1.
	var take:=smoothstep(.0,.314,f) if line==0 else 1.
	var low:=1.-smoothstep(.671,1.,f) if line==0 else .0
	var brother=a.lakshmana
	var stoop:=1.-lift
	brother.rotation.y=-1.326-.817*stoop
	b.body(brother).lower(low,.323+1.038*stoop,true,false,.199*stoop)
	b.body(brother).bend("neck_01",-.344*stoop)
	b.body(brother).bend("Head",-.198*stoop)
	b.body(a.rama).lower(low,.302,true,false)
	a.rama.bends.sample()
	var point:Vector3=(TRAY+Vector3.UP*.044).lerp(centre(brother),lift)
	var fitted:Vector3=w.props.hands.balance(brother,point,.196)
	var move:=point.lerp(fitted,take)
	tray.position=move-Vector3.UP*.044
	tray.rotation.y=brother.rotation.y
	w.props.hands.carry(brother,move,.196,take,.143)
	brother.bends.sample()
	for id in PEOPLE:w.view.sync_shadow(id)

func lens(line:int,f:float) -> Array:
	if line==0:
		var at:=tray.position+Vector3.UP*(.218+.164*f)
		return [at+Vector3(-.329,1.135-.743*f,1.543+1.637*f),at,33.2,1]
	if line==2:
		var at:=TREE+Vector3(.0,1.221,-.634)
		return [at+Vector3(-.411+f*1.726,.373,4.893),at,33.7,3]
	return []
