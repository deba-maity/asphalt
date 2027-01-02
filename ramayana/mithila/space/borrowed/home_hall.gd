extends RefCounted
# The hall of Dasharatha at the end of the exile. Receive the four sea
# bearers as Shatrughna, return to the throne as Rama, then play as Sita.
const ROOM:=Vector3(164.,.0,.0)
const SET=preload("res://mithila/space/borrowed/embassy_set.gd")
const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const LAMP=preload("res://mithila/space/kosala/lamplight.gd")
const CLOTH=preload("res://mithila/space/dandaka/silk.gd")
const PEARLS=preload("res://mithila/space/borrowed/home_pearls.gd")
const QUEENS:=["kausalya","mother","kaikeyi"]
const MOTHERS:=["kausalya","sumitra","kaikeyi"]
const WELCOME:=[Vector3(-1.732,.0,-.872),Vector3(.0,.0,-1.243),Vector3(1.764,.0,-.828)]
const SEAS:=["East","South","West","North"]
const BEARERS:=["sushena","rishabha","gavaya","nala"]
const EXCHANGE:=[Vector3(-2.815,.0,-.3),Vector3(-2.779,.0,1.253),Vector3(2.783,.0,1.316),Vector3(2.807,.0,-.186)]
const SEALS:=[Color("669c42"),Color("b23d2d"),Color("25699b"),Color("8e446f")]
const STOOLS:=[Vector3(-.861,.467,-1.262),Vector3(-.343,.467,-1.252),Vector3(.339,.467,-1.252),Vector3(.873,.467,-1.262)]
const FAMILY:={"kausalya":Vector3(-3.849,.0,-1.051),"kaikeyi":Vector3(-4.143,.0,.347),
	"mother":Vector3(-3.791,.0,1.469),"lakshmana":Vector3(2.982,.0,-1.726),
	"bharata":Vector3(-2.946,.0,-1.706),"shatrughna":Vector3(3.728,.0,-.786)}
const SEATS:=[Vector3(-.447,.0,-1.993),Vector3(.453,.0,-1.987)]
# Keep standing figures and the back of Sita's skirt in front of the dais.
const AISLE:=-1.431
const BLESSING:=Vector3(-.958,.0,-1.657)
var turn_from:=Vector2.ZERO
const GOLD:=ART.GOLD
const LEAF:=ART.LEAF
const PEARL:=Color("fff3d5")
var h
var w
var key:String
var at:=Vector3.ZERO
var dest:=Vector3.ZERO
var marks:Array[Vector3]=[]
var ready:=[]
var choice:=0
var held:=-1
var subject:=""
var near:=false
var assist:=false
var line_up:=false
var vessels:Array[Node3D]=[]
var crowns:Array[Node3D]=[]
var lamps:Array[Node3D]=[]
var chain:MeshInstance3D
var staff:Node3D
var cup:Node3D
var sprinkle:Node3D
var seat_light:Node3D
var presented:=false
var colour:=.0
var pass_at:=Vector3.ZERO
var heading:=Vector3.FORWARD

func setup(session) -> void:
	h=session
	w=h.w
	key=h.key
	w.props.palace.enter("regent" if key in ["threshold","return"] else "council")
	w.props.palace.seat.visible=key in ["threshold","return"]
	h.mover="rama"
	if key in ["threshold","return"]:
		for i in 3:h.actor(QUEENS[i],ROOM+WELCOME[i],.0)
		h.actor("sita",ROOM+Vector3(1.418,.0,1.891),PI)
		h.actor("lakshmana",ROOM+Vector3(-1.583,.0,1.782),PI)
		h.actor("bharata",ROOM+Vector3(-2.962,.0,.959),1.847)
		h.actor("shatrughna",ROOM+Vector3(2.97,.0,.881),-1.988)
		at=Vector3(.0,.0,2.746)
		h.actor("rama",ROOM+at,PI)
		if w.chosen.get("home_lamp",false):
			seat_light=LAMP.make(w.props,h.stage,false)
			seat_light.position=ROOM+Vector3(-1.417,.022,-1.897)
			seat_light.show()
		if w.chosen.get("home_present","")=="flowers":
			w.props.part("flower_bowl",h.stage,ROOM+Vector3(-1.725,.0,-1.612),.381,false)
		for p:Vector3 in WELCOME:marks.append(p+Vector3.BACK*.856)
		if key=="return":
			h.cast.rama.global_position=ROOM+Vector3(-.804,.0,.214)
			h.cast.sita.global_position=ROOM+Vector3(.643,.0,.312)
			h.cast.shatrughna.global_position=ROOM+Vector3(2.97,.0,1.74)
			h.faced={"sita":"kausalya","kausalya":"rama","rama":"kausalya"}
			h.say("return")
		else:resume("seek")
		return
	if key=="oceans":
		h.mover="shatrughna"
		at=Vector3(.0,.0,1.934)
		h.actor(h.mover,ROOM+at,PI)
		h.actor("vasishtha",ROOM+Vector3(.0,.0,-1.903),.0)
		h.actor("hanuman",ROOM+Vector3(-2.376,.0,-1.671),1.196)
		h.actor("jambavan",ROOM+Vector3(2.389,.0,-1.661),-1.173)
		var table:=G.new()
		for i in 4:
			var p:Vector3=EXCHANGE[i]
			var side:=signf(p.x)
			h.actor(BEARERS[i],ROOM+p,-PI*.5*side)
			marks.append(p+Vector3.LEFT*.841*side)
			var vessel:=water_jar(i)
			vessels.append(vessel)
			vessel.global_position=ROOM+p+Vector3(-.354*side,.984,.0)
			var base:Vector3=STOOLS[i]
			table.rod(base-Vector3.UP*.456,base,.14,.14,ART.DARK,9)
			table.rod(base-Vector3.UP*.034,base,.228,.227,GOLD,11)
			table.rod(base-Vector3.UP*.198,base-Vector3.UP*.079,.154,.154,SEALS[i],11)
		table.finish(h.stage,ROOM)
		if w.chosen.get("home_present","")=="quay":
			w.props.part("kalasha",h.stage,ROOM+Vector3(.0,.0,-1.184),.0,false).scale=Vector3.ONE*.711
		h.say("oceans","seek")
		return
	for id:String in FAMILY:
		var p:Vector3=FAMILY[id]
		h.actor(id,ROOM+p,signf(p.x)*-1.283)
	h.actor("vasishtha",ROOM+(BLESSING if key=="crown" else Vector3(-1.426,.0,-1.434)),2.07 if key=="crown" else 1.854)
	h.actor("rama",ROOM+SEATS[0],.0)
	h.actor("sita",ROOM+SEATS[1],.0)
	h.actor("hanuman",ROOM+Vector3(1.803,.0,1.417),-2.539)
	h.actor("sugriva",ROOM+Vector3(3.581,.0,.729),-1.881)
	h.actor("tara",ROOM+Vector3(3.427,.0,1.928),-2.199)
	ceremony()
	if key in ["crown","pearls"]:
		# The reverse faces the fourth wall rather than the dais.
		# Keep these screens on the encounter stage, clear of the front camera.
		for j in 6:
			var panel:MeshInstance3D=w.props.part("stone_screen",h.stage,ROOM+Vector3(-4.6+j*1.84,.0,4.976),PI,false)
			panel.material_override=w.props.palace.relief
		for side in [-1.,1.]:
			var stand:=LAMP.make(w.props,h.stage,false)
			stand.position=ROOM+Vector3(1.28*side,.0,4.31)
			stand.show()
			lamps.append(stand)
	if key=="crown":
		at=Vector3(-.447,.0,2.903)
		marks.append(Vector3(SEATS[0].x,.0,AISLE))
		h.cast.rama.global_position=ROOM+at
		h.cast.sita.global_position=ROOM+at+Vector3.RIGHT*.9
		h.cast.rama.rotation.y=PI
		h.cast.sita.rotation.y=PI
		h.say("crown","seek")
	elif key=="pearls":
		h.mover="sita"
		at=Vector3(SEATS[1].x,.0,AISLE)
		h.cast.sita.global_position=ROOM+at
		marks.append(Vector3(1.124,.0,.796))
		h.faced.sita="rama"
		h.faced.rama="sita"
		h.faced.hanuman="sita"
		h.say("pearls","seek")
	else:
		presented=true
		h.actor("jambavan",ROOM+Vector3(-2.753,.0,1.027),1.889)
		h.say("reign")

func water_jar(i:int) -> Node3D:
	var g:=G.new()
	g.rod(Vector3.ZERO,Vector3.UP*.064,.081,.121,GOLD,12)
	g.oval(Vector3.UP*.143,Vector3(.141,.121,.141),GOLD,10)
	g.rod(Vector3.UP*.211,Vector3.UP*.294,.086,.078,SEALS[i],14)
	g.rod(Vector3.UP*.292,Vector3.UP*.314,.098,.101,LEAF,14)
	g.rod(Vector3.UP*.312,Vector3.UP*.315,.077,.076,Color("61bbd0"),13)
	for j in 10:
		var a:=TAU*j/10.
		var p:=Vector3(cos(a)*.138,.131,sin(a)*.138)
		g.oval(p,Vector3.ONE*.018,SEALS[i],4)
		if i==1:g.rod(p+Vector3.UP*.219,p*.279+Vector3.UP*.273,.012,.006,Color("a6391a"),5)
	return g.finish(h.stage)

func crown(sita:bool) -> Node3D:
	var art=preload("res://mithila/space/ensemble/companions.gd")
	var mesh=art.jewel("SitaQueen" if sita else "RamaKing")
	var band:=MeshInstance3D.new()
	band.mesh=mesh
	band.material_override=art.finish()
	band.name="LotusDiadem" if sita else "SolarDiadem"
	band.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.stage.add_child(band)
	return band

func royal_screen(g) -> void:
	# A fluted back in red lacquer and a pair of sun arches.
	var wine:=Color("741933")
	var lining:=Color("9a2c3b")
	var dark:=Color("4b1821")
	var jade:=Color("1d625a")
	SET.box(g,Vector3(.0,1.02,-2.573),Vector3(1.642,.849,.076),wine)
	for tier in [.571,.638,1.413,1.462]:
		var a:=Vector3(-.844,tier,-2.514)
		g.rod(a,a+Vector3.RIGHT*1.688,.014,.014,LEAF,8)
	for j in 31:
		var x:=float(j-15)*.052
		var a:=Vector3(x,.655,-2.549)
		g.rod(a,a+Vector3.UP*.739,.028,.028,lining if j%2 else wine,9)
	for offset in [-.441,.441]:
		var sun:=Vector3(offset,1.297,-2.531)
		g.oval(sun,Vector3(.412,.406,.039),dark,34)
		g.oval(sun+Vector3.BACK*.014,Vector3(.379,.374,.039),lining,32)
		for k in 3:
			var r:float=[.359,.387,.409][k]
			for j in 32:
				var theta:=PI*j/32.
				var here:=sun+Vector3(cos(theta)*r,sin(theta)*r,.051)
				var there:=sun+Vector3(cos(theta+PI/32.)*r,sin(theta+PI/32.)*r,.051)
				var gauge:=.006 if k!=1 else .014
				g.rod(here,there,gauge,gauge,GOLD if k!=2 else LEAF,7)
				if k==1 and j%2==0:g.oval(here+Vector3.BACK*.012,Vector3.ONE*.009,PEARL,6)
		for j in 16:
			var angle:=PI*(j+.5)/16.
			var axis:=Vector3(cos(angle),sin(angle),.0)
			var core:=sun+axis*.25+Vector3.BACK*.059
			g.rod(core,core+axis*.089,.011,.002,GOLD,6)
			g.oval(core+axis*.047,Vector3.ONE*.009,jade,6)
	for x in [-.864,.0,.864]:
		var top:=Vector3(x,1.611,-2.512)
		g.rod(top-Vector3.UP*.953,top,.031,.033,ART.DARK,10)
		for j in 10:
			var bead:=top-Vector3.UP*(.044+j*.083)
			g.rod(bead,bead+Vector3.UP*.013,.039,.04,GOLD,9)
		for k in 9:
			var angle:=TAU*k/9.
			var dir:=Vector3(cos(angle),sin(angle),.0)
			g.rod(top+dir*.042,top+dir*.101,.021,.004,LEAF,8)
		g.oval(top,Vector3(.059,.062,.031),GOLD,10)
		g.oval(top+Vector3.BACK*.024,Vector3(.033,.038,.017),jade,10)

func ceremony() -> void:
	var g:=G.new()
	if key=="crown":
		SET.box(g,Vector3(.0,2.1,5.15),Vector3(11.5,4.4,.11),Color("b47844"))
	for s:float in [-1.,1.]:
		var base:=Vector3(.779*s,.0,-2.219)
		g.rod(base,base+Vector3.UP*.399,.129,.149,GOLD,10)
		var top:=base+Vector3.UP*1.542
		g.rod(base,top,.096,.083,ART.DARK,9)
		g.oval(top,Vector3(.096,.112,.096),GOLD,14)
		for j in 8:
			var theta:=TAU*j/8.
			var bud:=top+Vector3(cos(theta),0.,sin(theta))*.069
			g.oval(bud,Vector3(.029,.104,.028),ART.DARK if j%2 else LEAF,8)
		g.rod(top+Vector3.UP*.081,top+Vector3.UP*.119,.092,.059,LEAF,12)
		g.oval(top+Vector3.UP*.139,Vector3(.04,.062,.04),Color("147470"),9)
		for j in 9:
			var point:=base+Vector3.UP*(.33+.111*j)
			g.rod(point,point+Vector3.UP*.019,.104,.104,LEAF,13)
	SET.box(g,Vector3(.0,.434,-2.243),Vector3(1.913,.105,.912),GOLD)
	SET.box(g,Vector3(.0,.516,-2.245),Vector3(1.846,.093,.872),ART.DARK)
	SET.box(g,Vector3(.0,.931,-2.646),Vector3(1.981,.949,.111),ART.DARK)
	royal_screen(g)
	g.finish(h.stage,ROOM)
	if "thread" in w.chosen:
		var shelf:Node3D=w.props.bundle(h.stage,ROOM+Vector3(.0,.06,-2.189))
		CLOTH.border(shelf,clampi(int(w.chosen.thread),0,2))
	for s:float in [-1.,1.]:
		var lamp:=LAMP.make(w.props,h.stage,false)
		lamp.position=ROOM+Vector3(1.986*s,.0,-.706)
		lamp.show()
		lamps.append(lamp)
		w.props.part("flower_bowl",h.stage,ROOM+Vector3(1.904*s,.0,-1.296),.21*s,false)
	for i in 2:
		var person=h.cast[["rama","sita"][i]]
		person.studio_fit.assign(person, "ramaking" if i==0 else "sitaqueen")
		crowns.append(crown(i==1))
	if key=="crown":
		cup=water_jar(0)
		var priest=h.cast.vasishtha
		if priest.pilgrim and priest.pilgrim.walking_stick and priest.pilgrim.walking_stick.visible:
			staff=priest.pilgrim.walking_stick
			staff.hide()
		var drops:=G.new()
		for j in 19:
			var p:=Vector3(.048*cos(j*1.78),-.019*j,.051*sin(j*1.56))
			drops.oval(p,Vector3(.007,.023,.007),Color("b7edf4"),4)
		sprinkle=drops.finish(h.stage)
		sprinkle.hide()
	else:
		chain=PEARLS.build(h.stage,key=="reign")

func resume(tag:String) -> void:
	if tag=="next":
		other()
		h.faced.clear()
	if key=="pearls":h.faced.sita="hanuman"
	h.enter("seek")
	dest=marks[choice]
	near=false
	assist=false

func extra() -> String:
	if h.state=="seek" and held<0 and marks.size()-ready.size()>1:return "Change"
	return ""

func other() -> void:
	for i in marks.size():
		choice=(choice+1)%marks.size()
		if choice not in ready:break
	dest=marks[choice]
	near=at.distance_to(dest)<.5
	assist=false

func accept(_i:int) -> void:pass

func hint() -> String:
	if h.state!="seek":return ""
	match key:
		"threshold":return "Greet "+MOTHERS[choice].capitalize()+" and take her blessing.   %d / 3"%ready.size()
		"oceans":
			if held>=0:return "Bring the vessel to the matching stand at the throne."
			return "Receive the "+SEAS[choice].to_lower()+"ern water from "+BEARERS[choice].capitalize()+".   %d / 4"%ready.size()
		"crown":return "Walk to the seat together."
		"pearls":return "Approach Hanuman with the necklace."
	return ""

func verb() -> String:
	if h.state!="seek":return ""
	if not near:return "Walk"
	match key:
		"threshold":return "Bow"
		"oceans":return "Receive" if held<0 else "Place"
		"crown":return "Sit"
		"pearls":return "Offer"
	return ""

func press() -> void:
	if h.state!="seek":return
	if not near:
		assist=true
		return
	assist=false
	h.phase=ready.size()
	match key:
		"threshold":
			# The free approach can stop half a stride to either side.
			# Put the son within reach on the cut into the blessing.
			at=WELCOME[choice]+Vector3.BACK*.766
			h.cast.rama.global_position=ROOM+at
			h.cast.rama.rotation.y=PI
			h.faced={"rama":QUEENS[choice],QUEENS[choice]:"rama"}
			ready.append(choice)
			h.say(MOTHERS[choice],"next" if ready.size()<3 else "end")
		"oceans":
			if held<0:
				held=choice
				h.faced.shatrughna=BEARERS[held]
				dest=STOOLS[held]*Vector3(1.,.0,1.)+Vector3.BACK*.667
				near=false
				h.enter("receive",false)
			else:
				h.faced.erase("shatrughna")
				h.cast.shatrughna.rotation.y=PI
				pass_at=vessels[held].global_position
				h.enter("set",false)
		"crown":
			turn_from=Vector2(h.cast.rama.rotation.y,h.cast.sita.rotation.y)
			h.enter("enthroned")
			w.chosen.anointed=true
		"pearls":
			# The approach can finish anywhere in the interaction radius.
			# Stage the reverse at a distance both pairs of arms can reach.
			h.cast.sita.global_position=ROOM+marks[0]
			h.faced.sita="hanuman"
			h.enter("pearls")

func tap(p:Vector2) -> void:
	if h.state!="seek":return
	if held<0:
		var best:=104.
		for i in marks.size():
			if i in ready:continue
			var pt:Vector2=w.guide.projected(ROOM+marks[i]+Vector3.UP*.378)
			if p.distance_to(pt)<best:
				best=p.distance_to(pt)
				choice=i
				dest=marks[i]
				near=at.distance_to(dest)<.536
	press()

func update(dt:float,axis:Vector2) -> void:
	if h.state=="seek":
		var drive:=Vector3(axis.x,.0,axis.y)
		if drive.length()>.137:assist=false
		if assist:drive=((dest-at)*2.061).limit_length()
		var start:=at
		at+=drive*2.246*dt
		at=at.clamp(Vector3(-2.174,.0,-.717),Vector3(2.174,.0,3.361))
		if key=="crown":
			at.x=SEATS[0].x
			at.z=clampf(start.z+drive.z*dt*2.176,AISLE,3.192)
		if key=="pearls":at.z=clampf(start.z+drive.z*dt*2.243,AISLE,2.789)
		var offset:=at-start
		h.distance+=offset.length()
		var pace:=offset/maxf(.001,dt)
		h.step(h.mover,ROOM+at,pace,dt)
		if key=="crown":h.step("sita",ROOM+at+Vector3.RIGHT*.9,pace,dt)
		if not assist and held<0:
			for i in marks.size():
				if i not in ready and at.distance_to(marks[i])<.528:
					choice=i
					dest=marks[i]
					break
		near=at.distance_to(dest)<.464
		if near and assist:assist=false
		h.busy=assist
	elif h.state=="receive":
		if h.t>.714:
			h.enter("seek",false)
			h.faced.clear()
	elif h.state=="set":
		if h.t>1.161:
			ready.append(held)
			held=-1
			if ready.size()==4:
				w.chosen.home_seas=ready.duplicate()
				h.enter("end")
			else:
				other()
				h.enter("seek",false)
	elif h.state=="enthroned":
		cross_dais(dt)
		if h.t>6.317:h.enter("end")
	elif h.state=="pearls":
		if h.t>2.517:
			presented=true
			w.chosen.pearls_given=true
			h.say("gift")

func blessing() -> void:
	var mother=h.cast[QUEENS[choice]]
	var son=h.cast.rama
	var amount:=smoothstep(.0,.722,h.t) if h.line==0 else 1.-smoothstep(.0,.88,h.t) if h.line==1 else .0
	h.family.body(son).lower(amount,.212,false,false)
	h.family.namaste(son,amount,.047)
	var point:Vector3=son.eye_position()+Vector3.UP*.241-son.global_basis.z.normalized()*.129
	h.family.body(mother).bow(.129*amount)
	h.family.raise_hand(mother,true,point,amount)
	if h.after=="next" and h.line==h.rows.size()-1 and h.t>.116 and choice in ready:
		h.faced.erase(QUEENS[choice])
		h.faced.erase("rama")

func serve() -> void:
	var receiver=h.cast.shatrughna
	for i in 4:
		if i in ready:continue
		var source=h.cast[BEARERS[i]]
		var start:Vector3=source.to_global(Vector3(.0,1.142,.366))
		if held==i:
			var take:=smoothstep(.0,.65,h.t) if h.state=="receive" else 1.
			if h.state=="set":
				var set_down:=smoothstep(.0,.697,h.t)
				var release:=1.-smoothstep(.598,1.13,h.t)
				vessels[i].global_position=pass_at.lerp(ROOM+STOOLS[i],set_down)
				h.family.body(receiver).lower(set_down*release,.247,true,false)
				h.hands.carry(receiver,vessels[i].global_position+Vector3.UP*.124,.129,release,.203)
			else:
				var fit:Vector3=h.family.bind_point(receiver,"spine_03",Vector3(.0,-.131,.431))
				fit=h.hands.balance(receiver,fit,.129)
				vessels[i].global_position=start.lerp(fit-Vector3.UP*.124,take)
				h.hands.carry(receiver,vessels[i].global_position+Vector3.UP*.124,.129,take,.213)
			source.hands.carry(source,start+Vector3.UP*.093,.13,1.-take,.17)
		else:
			source.hands.carry(source,start+Vector3.UP*.093,.13,1.,.17)
			vessels[i].global_position=start

# Walk around the two seated figures, then clear the sightline before the
# crowns descend. The jar stays in his hands throughout the ceremony.
func cross_dais(dt:float) -> void:
	var t:float=h.t
	var approach:=smoothstep(.044,.928,t)
	var cross:=smoothstep(1.934,3.21,t)
	var leave:=smoothstep(3.923,4.932,t)
	var right:=Vector3(-BLESSING.x,.0,BLESSING.z)
	var point:=BLESSING.lerp(right,cross).lerp(Vector3(1.426,.0,-1.434),leave)
	point.z+=.702*sin(PI*cross)
	var destination:=ROOM+point
	var priest=h.cast.vasishtha
	var pace:Vector3=(destination-priest.global_position)/maxf(.001,dt)
	pace*=smoothstep(.08,.297,destination.distance_to(ROOM+right))
	h.step("vasishtha",destination,pace.limit_length(2.49),dt)
	# Face the first head, turn down the aisle, then look towards the second.
	var toward:=lerpf(2.07,2.009,approach)
	toward=lerpf(toward,.615,smoothstep(1.968,2.343,t))
	toward=lerpf(toward,-2.009,smoothstep(2.343,3.124,t))
	priest.rotation.y=lerpf(toward,-1.854,leave)

func anoint() -> void:
	var t:float=h.t if h.state=="enthroned" else .0
	var priest=h.cast.vasishtha
	var first:=smoothstep(.538,1.27,t)*(1.-smoothstep(1.78,2.287,t))
	var last:=smoothstep(2.882,3.332,t)*(1.-smoothstep(3.826,4.416,t))
	var high:=first+last
	var pour:=smoothstep(1.204,1.467,t)*(1.-smoothstep(1.72,1.961,t))
	pour+=smoothstep(3.266,3.472,t)*(1.-smoothstep(3.728,3.971,t))
	var span:=.113
	var centre:Vector3=priest.to_global(Vector3(.0,1.135+.607*high,.381+.035*high))
	centre=h.hands.balance(priest,centre,span)
	h.hands.carry(priest,centre,span,1.,.345)
	var turn:Basis=priest.global_basis.orthonormalized()*Basis(Vector3.RIGHT,1.907*pour)
	var size:=turn.scaled(Vector3.ONE*.786)
	cup.global_transform=Transform3D(size,centre-size*Vector3.UP*.143)
	sprinkle.visible=pour>.83
	if sprinkle.visible:
		var lip:=cup.to_global(Vector3(.0,.314,.082))
		var drops:=smoothstep(.83,.966,pour)
		sprinkle.global_position=lip
		var hair:Vector3=ROOM+(SEATS[0] if first>last else SEATS[1])+Vector3(.0,1.409 if first>last else 1.364,.088)
		var axis:=lip-hair
		var sweep:=Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis(Vector3.UP,h.age*12.27)
		sprinkle.basis=sweep.scaled_local(Vector3(.218,axis.length()/.342,.218)*maxf(.01,drops))

func royal() -> void:
	var seated:=1.
	var crown_level:=1.
	if key=="crown":
		seated=smoothstep(.454,1.076,h.t) if h.state=="enthroned" else .0
		crown_level=smoothstep(3.841,5.476,h.t) if h.state=="enthroned" else .0
		anoint()
	for i in 2:
		var person=h.cast[["rama","sita"][i]]
		if key!="pearls" or i==0:
			if key=="crown" and h.state=="enthroned":
				var place:Vector3=SEATS[i]
				place.z=lerpf(at.z,AISLE,smoothstep(.0,.38,h.t))
				# Turn with feet clear, then transfer weight onto the seat.
				person.global_position=ROOM+place.lerp(SEATS[i],seated)
				person.rotation.y=lerp_angle(turn_from[i],.0,smoothstep(.0,.481,h.t))
			elif key!="crown":
				person.global_position=ROOM+SEATS[i]
				person.rotation.y=.0
			var body=h.family.body(person)
			body.lower(seated,.063,false,true)
			if seated>.0 and key=="crown":
				var start:=1.092 if i==0 else 3.14
				var nod:=smoothstep(start-.22,start+.25,h.t)*(1.-smoothstep(start+.753,start+1.244,h.t))
				body.bend("neck_01",.198*nod)
			elif key=="pearls" and i==0 and h.state=="talk" and not presented:
				# Follow her hands first, then meet her eyes for the reply.
				var reply:=smoothstep(.0,.582,h.t) if h.line==1 else 1. if h.line>1 else .0
				body.bend("neck_01",-.126-.227*reply)
			if seated>.0:
				# Keep both heels under the shins as the weight leaves the feet.
				for foot in 2:
					var x:=.17 if foot==0 else -.17
					var spot:=Vector3(x,.003,.438)
					var level:Vector3=person.rig.to_local(person.feet.midpoint(foot))
					body.plant(person,foot,person.rig.to_global(level.lerp(spot,seated)),.0)
			if seated>.18:
				for side:float in [-1.,1.]:
					var shift:=.5+.5*sin(h.age*1.63+side*.498)
					var point:=Vector3((.217+.024*shift)*side,.753+.018*shift,.327) if i==0 else Vector3(.148*side,.739,.304)
					var lay:=Vector3(-side*.367,.019,1.).normalized()
					h.hands.touch(person,side>0.,person.to_global(point),Vector3.DOWN,lay,smoothstep(.18,.981,seated),.305+.079*shift)
		# The fitted diadem lives on the replacement head. Move it through
		# the same coronation gesture, retaining the old band's fallback.
		var cast=person.get_node_or_null("CampaignCast")
		if cast and i==1:cast.sitting=.0 if key=="pearls" else seated
		var fitted=cast and cast.set_crown(crown_level)
		crowns[i].visible=not fitted and crown_level>.002
		crowns[i].global_transform=person.portrait.global_transform
		crowns[i].global_position+=Vector3.UP*(1.-crown_level)*.42
	if chain:PEARLS.offer(h,chain,presented)

func render(dt:float) -> void:
	if key=="oceans":serve()
	if key=="return" and h.state=="talk":
		var brother=h.cast.bharata
		var prayer:=.839*(1.-smoothstep(.13,1.347,h.t)) if h.line==0 else .0
		var gaze:String=h.speaker()
		if gaze in h.cast and gaze!="bharata":h.turn("bharata",h.cast[gaze].eye_position(),dt)
		if prayer>.0:h.family.namaste(brother,prayer,.089)
		for side:float in [-1.,1.]:
			var at_hand:Vector3=brother.to_global(Vector3(.24*side,1.101+.02*sin(h.age),.281))
			h.hands.touch(brother,side>.0,at_hand,-brother.global_basis.x*side,brother.global_basis.z,1.-prayer,.339)
	if key in ["crown","reign","pearls"]:royal()
	if key=="threshold" and h.state=="talk":
		blessing()
		var focus:Vector3=ROOM+WELCOME[choice]+Vector3(.0,1.312,.373)
		var flank:=1. if choice!=2 else -1.
		h.frame(dt,focus+Vector3(1.413*flank,.219,.494),focus,43.)
	elif key=="crown" and h.state=="talk":
		if h.line==0:h.frame(dt,ROOM+Vector3(.619,1.719,-.151),ROOM+Vector3(-1.281,1.352,-1.416),34.)
		else:h.frame(dt,ROOM+Vector3(.341,1.577,.841),ROOM+Vector3(.0,1.398,2.911),36.)
	elif key=="pearls" and presented:
		h.face(dt,1.,1.91)
	elif key in ["pearls","reign"] and h.state=="talk" and h.line<2:
		if key=="pearls":h.frame(dt,ROOM+Vector3(-.164,1.511,.632),ROOM+Vector3(.058,1.355,-1.66),34.)
		else:h.frame(dt,ROOM+Vector3(.246,1.372,.539),ROOM+Vector3(.0,1.139,-1.984),34.)
	elif key=="reign" and h.line>=2:
		h.frame(dt,ROOM+Vector3(.0,2.547,4.861),ROOM+Vector3(.0,1.163,-1.428),44.)
	elif h.state=="talk":
		if key=="return":
			# Keep the reverses inside the chamber and clear of the
			# other brothers waiting beside the doors.
			match h.line:
				0:h.frame(dt,ROOM+Vector3(2.214,1.771,2.748),ROOM+Vector3(-.713,1.104,-1.81),41.)
				1:h.frame(dt,ROOM+Vector3(-.454,1.653,.091),ROOM+Vector3(.605,1.423,.323),34.)
				_:h.frame(dt,ROOM+Vector3(-1.44,1.746,.884),ROOM+Vector3(-2.844,1.414,.991),39.)
		else:h.face(dt,-1. if h.line%2 else 1.,1.72)
	elif h.state=="enthroned":
		h.frame(dt,ROOM+Vector3(.0,1.686,2.437),ROOM+Vector3(.0,1.13,-1.832),35.)
	elif h.state=="pearls":
		h.frame(dt,ROOM+Vector3(-.026,1.576,2.603),ROOM+Vector3(1.431,1.314,1.046),34.)
	else:
		# The arrival shot must sit inside the lintel and above the returning group.
		h.frame(dt,ROOM+Vector3(.0,2.735,3.852),ROOM+Vector3(.0,.957,-.342),57.)

func paint(g) -> void:
	if h.state!="seek":return
	if held>=0:
		h.mark(g,ROOM+STOOLS[held]+Vector3.UP*.147,true,SEAS[held])
		return
	for i in marks.size():
		if i in ready:continue
		var label:String=SEAS[i] if key=="oceans" else MOTHERS[i].capitalize() if key=="threshold" else ""
		h.mark(g,ROOM+marks[i]+Vector3.UP*.426,i==choice,label)

func sample(data:Dictionary) -> void:
	data.ready=ready
	data.held=held
	data.assist=assist
	data.near=near
	data.focus=choice
	data.at=[at.x,at.z]
	data.goal=[dest.x,dest.z]

func end() -> void:
	if is_instance_valid(staff):staff.show()
	if h.cast.has("sita"):
		var fit=h.cast.sita.get_node_or_null("CampaignCast")
		if fit:fit.sitting=.0
	w.props.palace.leave()
	h=null
