extends RefCounted
# The instant when the water jug changes hands is the centre of the
# recollection. The confession and farewell take place on the same bed.
var w
var p:
	get:return w.props
var m:
	get:return w.props.memory
var a:Dictionary:
	get:return w.view.actors
var night_error:=.0
var lifted:=false
var returned:=false
var rested:=false

const OFFER:=Vector3(-17.314,-.622,-37.68)
var rites:=preload("res://mithila/space/kosala/offering.gd").new()
var radiance:MeshInstance3D
var sun:=ShaderMaterial.new()
var cheek_gap:=.0

func build(journey) -> void:
	w=journey
	rites.build(w)
	radiance=MeshInstance3D.new()
	sun.shader=preload("res://mithila/space/kosala/wick.gdshader")
	var screen:=QuadMesh.new()
	screen.size=Vector2.ONE*3.41
	radiance.mesh=screen
	radiance.material_override=sun
	radiance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radiance.hide()
	p.root.add_child(radiance)

func clear() -> void:
	rites.dry()
	radiance.hide()
	w.district.grade.set_shader_parameter("gold",.0)
	w.district.water.set_shader_parameter("rings",Vector4.ZERO)

func farewell(f:float) -> void:
	var warmth:=smoothstep(.0,.36,f)
	var son=a.ascetic
	son.position=m.BANK+Vector3(.07,.412+.565*f,-6.93)
	son.rotation.y=.033
	w.view.shadow_planes.ascetic.hide()
	p.family.body(son).bow(.126*sin(PI*f))
	p.family.namaste(son,smoothstep(.061,.483,f),.0)
	var at:Vector3=son.eye_position()
	radiance.position=at+Vector3(.0,.03,-.433)
	radiance.show()
	sun.set_shader_parameter("strength",.784+warmth*2.08)
	w.district.grade.set_shader_parameter("gold",warmth*.831)
	w.district.grade.set_shader_parameter("lightning",warmth*.37)
	returned=true

func shadow(ids:Array) -> void:
	for id in ids:w.view.sync_shadow(id)

func pose(scene:String,line:int,f:float) -> void:
	var king=a.dasharatha
	var wife=a.kausalya
	var last:=scene=="breath"
	var reach:=smoothstep(.106,.692,f) if last and line==2 else 1. if last and line>2 else .0
	var faint:=smoothstep(.293,.972,f) if last and line==3 else 1. if last and line==4 else .0
	var wake:=1.-smoothstep(.172,.796,f) if not last and line==0 else .0
	var sinking:=maxf(wake,faint)
	var centre:Vector3=p.CHAMBER+Vector3(.0,.0,-1.486)
	p.palace.bed.position=Vector3(.0,.0,-1.486)
	king.position=centre+Vector3(-.153,.529,.149)
	king.rotation.y=PI*.5
	w.view.shadow_planes.dasharatha.hide()
	p.family.body(king).recline(.703+.297*sinking,.354*(1.-sinking),.268*sinking)
	var arm:Vector3=p.family.bind_point(king,"upperarm_r",Vector3.ZERO)
	wife.position=centre+Vector3(-.294,.0,1.075)
	wife.rotation.y=-2.778
	p.family.body(wife).lower(1.,.236+.211*reach+.282*faint,true,false)
	var support:Vector3=p.family.bind_point(wife,"upperarm_r",Vector3.ZERO)
	var rest:=arm+Vector3(.297,-.182,.119)
	var help:=support+Vector3(-.046,-.22,-.268)
	var clasp:Vector3=(arm+support)*.5-Vector3.UP*(.108+.041*faint)
	var palm:=rest.lerp(clasp,reach)
	var other:=help.lerp(clasp+Vector3.UP*.048,reach)
	# Follow the breastbone as he wakes and lies back. A fixed offset
	# from the bed sends the palm through the chest midway through the rise.
	var chest:Vector3=p.family.bind_point(king,"spine_03",Vector3.ZERO)
	var waist:Vector3=p.family.bind_point(king,"pelvis",Vector3.ZERO)
	var axis:=waist.direction_to(chest)
	var side:Vector3=king.rig.global_basis.x.slide(axis).normalized()
	var outward:=side.cross(axis).normalized()
	var resting:=chest-axis*.102+outward*.162+side*.026
	var elbow:=side*.847-axis*.84-outward*.233
	p.hands.slot(king,true).target(resting,-outward,-side-axis*.18,1.,.14,elbow)
	# Bring the forearms into line with the palms before they meet.
	# The outer elbows leave the centre clear for the clasp.
	var along:=Vector3(.866,.0,.5)
	var give:=Vector3.RIGHT.lerp(along,reach)
	var take:=Vector3.FORWARD.lerp(-along,reach)
	var left:float=p.hands.slot(king,false).target(palm,Vector3.UP,give,1.,.154-.119*reach,Vector3(-.971,-.396,.14))
	var right:float=p.hands.slot(wife,false).target(other,Vector3.DOWN,take,1.,.19-.141*reach,Vector3(.854,-.382,.195))
	var support_at:=centre+Vector3(-.614,.582,.638)
	p.hands.slot(wife,true).target(support_at,Vector3.DOWN,Vector3(-.167,.0,-1.),1.,.199,Vector3(-.926,-.517,.34))
	if reach>.999:
		night_error=maxf(night_error,maxf(left,right))
		m.touched=true
	if sinking>.319:king.face_acting.shape("Blink",smoothstep(.246,.728,sinking))
	king.bends.sample()
	wife.bends.sample()
	if wife.sari:wife.sari.tick(.0)
	w.view.sync_shadow("kausalya")
	if last and line==4:
		var glow:=smoothstep(.0,.751,f)
		p.palace.glow.set_shader_parameter("strength",.486-.468*glow)
		for mat in p.palace.rooms:
			mat.set_shader_parameter("evening",Vector3(.091,.136,.231).lerp(Vector3(.731,.542,.489),glow))
			mat.set_shader_parameter("dusk",.927-.424*glow)
		rested=true

func lens(scene:String,line:int,f:float) -> Array:
	var centre:Vector3=p.CHAMBER+Vector3(.0,.0,-1.486)
	var king:Vector3=a.dasharatha.eye_position()
	var wife:Vector3=a.kausalya.eye_position()
	var last:=scene=="breath"
	if not last and line==0:
		var target:=centre+Vector3(-.326,.811,.327)
		return [target+Vector3(3.016-.816*f,1.114,3.577-.85*f),target,29.,0]
	if last and line==4:
		var target:=centre+Vector3(-.33,1.27,.0)
		return [target+Vector3(1.6+f*.68,1.146,4.681+f*1.873),target,39.,7]
	if last and ((line==2 and f>.419) or (line==3 and f<.247)):
		var joint:Vector3=p.family.bind_point(a.dasharatha,"hand_r",Vector3(.0,.04,.0))
		return [joint+Vector3(.834,.357,.173),joint+Vector3(.046,.027,.031),32.,6]
	if line==2:
		var at:=wife-Vector3.UP*.081
		return [at+Vector3(-1.031,.287,-1.548),at,27.,2]
	var frame:=king+Vector3(.023,-.064,.0)
	if last and line==3:return [frame+Vector3(-.249,1.134,.986+.25*f),frame,28.,4]
	return [frame+Vector3(.857,.836,1.147+.18*sin(float(line)*3.176+f)),frame,28.,3]

func reeds(line:int,f:float) -> void:
	var son=a.ascetic
	var prince=a.prince
	m.rest_on_bank()
	var quiet:=smoothstep(.14,.695,f) if line==4 else .0
	var aid:=smoothstep(.16,.84,f) if line==3 else 1.-smoothstep(.156,.441,f) if line==4 else .0
	var lift:=smoothstep(.544,.956,f) if line==4 else .0
	p.family.body(son).recline(.493+.507*quiet,.211*(1.-quiet),.364*quiet)
	if quiet>.16:son.face_acting.shape("Blink",smoothstep(.164,.51,quiet))
	prince.position=m.BANK+Vector3(-.126,.0,.824)
	prince.rotation.y=2.812
	p.family.body(prince).lower(1.,.401+.582*aid+.536*lift,true,false,.041)
	if aid>.0:
		var chest:Vector3=p.family.bind_point(son,"spine_03",Vector3(.0,.072,.063))
		var elbow:Vector3=p.family.bind_point(prince,"upperarm_l",Vector3.ZERO)
		var dest:=elbow+(chest-elbow).limit_length(.479)
		p.hands.touch(prince,true,dest,Vector3.DOWN,Vector3.FORWARD,aid,.166)
	if line==2:
		var arm:Vector3=p.family.bind_point(son,"upperarm_r",Vector3.ZERO)
		var raise:=sin(PI*smoothstep(.073,.931,f))
		p.hands.touch(son,false,arm+Vector3(.116,.233,.372),Vector3.UP,Vector3.BACK,raise,.087)
	if lift>.0:
		var shoulder:Vector3=p.family.bind_point(prince,"spine_03",Vector3(.0,-.164,.326))
		var end:Vector3=p.hands.balance(prince,shoulder,.164)
		var spot:Vector3=(m.BANK+Vector3(-.563,.193,.348)).lerp(end,smoothstep(.236,.968,lift))
		m.pot.position=spot-Vector3.UP*.193
		p.hands.carry(prince,spot,.164,smoothstep(.0,.991,lift),.299)
		lifted=true
	for person in [son,prince]:person.bends.sample()
	shadow(["prince","ascetic"])

func confess(line:int,f:float) -> void:
	var father=a.father
	var mother=a.mother
	var prince=a.prince
	var centre:Vector3=m.SHRINE+Vector3(.0,.0,3.539)
	var lower:=smoothstep(.0,.651,f) if line==3 else 1. if line>3 else .0
	var turn:=smoothstep(.061,.688,f) if line==2 else 1. if line>2 else .0
	var reach:=smoothstep(.06,.83,f) if line==5 else .0
	father.position=centre+Vector3(-.619,.0,.14)
	father.rotation.y=.236+.132*turn
	mother.position=centre+Vector3(.581,.0,.0)
	mother.rotation.y=-.466
	prince.position=centre+Vector3(.0,.0,1.244)
	prince.rotation.y=PI
	p.family.body(father).bow(.159+.391*lower)
	p.family.body(mother).bow(.193+.213*lower)
	m.place_cane(father)
	p.family.body(prince).lower(lower*(1.-reach),.456,false,false)
	m.carry(1.-lower)
	var stone:=centre+Vector3(.623,.0,1.116)
	m.pot.position=m.pot.position.lerp(stone,lower)
	if line>3:p.family.namaste(prince,1.-reach,.043)
	if reach>.0:
		for j in 2:
			var parent=a[m.KIN[j]]
			var shoulder:Vector3=p.family.bind_point(parent,"upperarm_r",Vector3.ZERO)
			var palm:=shoulder+Vector3(.0,-.141,.442)
			p.hands.touch(parent,false,palm,Vector3.DOWN,Vector3.BACK,reach,.134)
			parent.bends.sample()
	prince.bends.sample()
	shadow(["prince","father","mother"])

func curse(line:int,f:float) -> void:
	var centre:Vector3=m.BANK
	m.rest_on_bank()
	var prince=a.prince
	var father=a.father
	var mother=a.mother
	var son=a.ascetic
	var rise:=smoothstep(.038,.361,f) if line==4 else .0
	if line!=3:clear()
	var last_words:=line==3
	if father.pilgrim and father.pilgrim.walking_stick:father.pilgrim.walking_stick.hide()
	prince.position=centre+Vector3(-1.732,.0,.257)
	prince.rotation.y=1.214
	father.position=centre+Vector3(.815,.0,1.04)
	father.rotation.y=lerp_angle(-2.69,-1.863,rise)
	mother.position=centre+Vector3(-.61,.0,.382)
	mother.rotation.y=2.871
	var down:=smoothstep(.087,.806,f) if line==0 else 1.
	p.family.body(prince).lower(rise,.461,false,false)
	if line!=2:p.family.body(father).lower(1.-rise,.536,true,false)
	p.family.body(mother).lower(1.,1.166,true,false,.11)
	if not last_words:
		p.family.body(son).recline(1.,.0,.364)
		son.face_acting.shape("Blink",1.)
	var side:Vector3=p.family.bind_point(mother,"upperarm_r",Vector3.ZERO)
	var cheek:=centre+Vector3(-.314,.269,-.162)
	var palm:=side+(cheek-side).limit_length(.543)
	var missed:float=p.hands.touch(mother,false,palm,Vector3.FORWARD,Vector3.DOWN,down,.032)
	if line==0 and down>.999:
		var expected:Vector3=son.eye_position()+Vector3(.03,.003,.093)
		cheek_gap=maxf(cheek_gap,palm.distance_to(expected)+missed)
	mother.bends.sample()
	if mother.sari:mother.sari.tick(.0)
	if line==2:
		father.position=OFFER
		father.rotation.y=PI
		rites.offer(father,OFFER,f)
	if last_words:
		farewell(f)
		shadow(["father","mother","prince"])
		return
	if line==4:
		var gesture:=sin(PI*smoothstep(.21,.944,f))
		var arm:Vector3=p.family.bind_point(father,"upperarm_r",Vector3.ZERO)
		p.hands.touch(father,false,arm+Vector3(-.414,.059,-.091),Vector3.UP,Vector3.LEFT,gesture,.14)
		father.bends.sample()
		p.family.namaste(prince,rise,.0)
	shadow(["father","mother","prince","ascetic"])

func bank_lens(scene:String,line:int,f:float) -> Array:
	var prince:Vector3=a.prince.eye_position()
	if scene=="reeds":
		var head:Vector3=a.ascetic.eye_position()
		var point:Vector3=m.BANK+Vector3(.0,.797,.341)
		if line in [1,2,3]:
			var at:=head+Vector3(.082,-.013,.0)
			return [at+Vector3(1.289+.267*f,.588,-.276),at,27.,11]
		if line==4:
			var at:=prince-Vector3.UP*.182
			return [at+Vector3(1.549,.146,-1.563),at,29.,12]
		return [point+Vector3(2.636,.819,-1.601),point,32.,10]
	if scene=="parents":
		var point:Vector3=m.SHRINE+Vector3(.0,1.26,4.254)
		if line in [1,5]:
			var at:Vector3=a.mother.eye_position()-Vector3.UP*.153
			return [at+Vector3(.573,.147,1.88),at,28.,14]
		if line in [2,3]:
			var at:=prince-Vector3.UP*.17
			return [at+Vector3(1.658,.111,-.783),at,29.,15]
		if line==4:
			var at:Vector3=a.father.eye_position()-Vector3.UP*.161
			return [at+Vector3(-.467,.138,1.951),at,27.,16]
		return [point+Vector3(-3.49,.363,.641),point,34.,13]
	var point:Vector3=m.BANK+Vector3(.0,.698,.461)
	if line==0:
		var face:Vector3=a.ascetic.eye_position()
		var at:Vector3=face.lerp(a.mother.eye_position(),.448)
		return [at+Vector3(.283,1.026-.136*f,-1.445+.227*f),at,30.,22]
	if line in [1,4]:
		var at:Vector3=a.father.eye_position()-Vector3.UP*.151
		return [at+Vector3(-1.341,.094,-1.411),at,31.,18]
	if line==3:
		var at:Vector3=a.ascetic.eye_position()-Vector3.UP*.227
		return [at+Vector3(-.426,.012-.26*f,1.921+.55*f),at,31.,19]
	if line==2:
		var at:Vector3=a.father.eye_position().lerp(rites.centre,.447)
		if f<.562:return [at+Vector3(-1.472,.226,-2.062),at,33.,20]
		at=rites.centre.lerp(Vector3(rites.centre.x,-.18,rites.centre.z-.032),.32)
		return [at+Vector3(1.378,.433,-1.197-.746*f),at,30.,21]
	return [point+Vector3(.828,.746,-2.796),point,32.,17]
