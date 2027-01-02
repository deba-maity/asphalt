extends RefCounted
# At the leaf cottage, use the same characters and reed seat from arrival
# through the news of Dasharatha. Only Rama changes his place on the mat.
const HOME:=Vector3(.0,.028,-21.968)
const LAKSHMANA:=HOME+Vector3(-2.719,-.028,-.462)
const SITA:=HOME+Vector3(1.537,-.028,-.479)
const WELCOME:=["rama","lakshmana","sita"]
const PRINCES:=["bharata","shatrughna"]
const ALL:=["rama","lakshmana","sita","bharata","shatrughna"]
const CHALICE:=Vector3(1.063,.089,-22.243)
var w
var mat:MeshInstance3D
var cup:MeshInstance3D
var droplets:Array[MeshInstance3D]=[]
var hands_met:=false
var clasp_error:=.0
var arrival:=.0
var touched:=false
var sound:=false
var held:=false
var faded:=.0
var eyes:=Vector3.ZERO

func build(journey) -> void:
	w=journey
	var p=w.props
	mat=p.part("reed_mat",p.root,Vector3(.0,.0,-22.146),.0,false)
	mat.scale=Vector3(1.531,1.,1.149)
	cup=p.part("achamana",p.root,CHALICE-Vector3.UP*.077,.0,false)
	for j in 16:
		var drop:MeshInstance3D=p.part("drops",p.root,Vector3.ZERO,.0,false)
		drop.scale=Vector3.ONE*(.53+.27*sin(j*1.618))
		drop.hide()
		droplets.append(drop)
	for sign_x in [-1.,1.]:
		var item:MeshInstance3D=p.part("surya_bow" if sign_x>0. else "river_bow",p.root,
			Vector3(sign_x*1.632,.828,-23.536),.0,false)
		item.rotation=Vector3(-.232,sign_x*.471,sign_x*.114)

func update_leg() -> void:
	for id in WELCOME:
		var person=w.view.actors[id]
		person.stop()
		person.travelling=false
	for item in w.props.armoury.carried:item.hide()

func hide_hosts() -> void:
	for id in WELCOME:w.acting.showing(id,false)

func seated(dt:float) -> void:
	if w.phase!="roam" or w.leg<2:return
	var a=w.view.actors
	var gap:=HOME.distance_to(w.hero.position)
	if gap>49.:return
	var away:Vector3=w.hero.position-HOME
	var visible:=gap<9.41 and away.z>-.446
	for id in WELCOME:w.acting.showing(id,true)
	var attention:Vector3=w.hero.eye_position() if visible else HOME+Vector3(.0,.901,.04)
	a.rama.position=HOME
	a.sita.position=SITA
	a.lakshmana.position=LAKSHMANA
	a.rama.rotation.y=clampf(atan2(away.x,away.z),-.789,.789) if visible else .156
	a.sita.rotation.y=-.71 if visible else -1.14
	a.lakshmana.rotation.y=.47 if visible else 1.14
	for id in WELCOME:
		var actor=a[id]
		var clip:String=actor.rest_clip
		if not visible and id=="sita":clip="promise/GatherHands"
		if visible and id=="lakshmana":clip="promise/HearCall"
		if not actor.player.has_animation(clip):clip=actor.rest_clip
		var focus:=attention
		if id=="rama" and not visible:focus=a.sita.eye_position()
		actor.acting(clip,dt,w.clock+WELCOME.find(id)*.839,w.clock,{},.0,"warm",focus,true)
		if id=="rama":
			w.props.family.body(actor).lower(1.,.071,true,false,.029)
			actor.bends.sample()
		w.view.sync_shadow(id)

func arrive(scene:String) -> Vector3:
	for item in w.props.armoury.carried:item.hide()
	if scene=="brothers":return HOME
	cup.show()
	cup.position=CHALICE-Vector3.UP*.081
	return HOME

func kneel(line:int,f:float) -> void:
	var a=w.view.actors
	var b=w.props.family
	var hero=a.rama
	var welcome:=smoothstep(.081,.76,f) if line==1 else 1. if line>1 else .0
	var slip:=smoothstep(.316,.959,f) if line==2 else .0
	var open_out:=smoothstep(.012,.467,f) if line==2 else .0
	var near:=smoothstep(.167,.843,welcome)*(1.-slip)
	hero.position=HOME
	hero.rotation.y=-.246*slip
	a.lakshmana.position=LAKSHMANA
	a.lakshmana.rotation.y=1.146
	a.sita.position=SITA
	a.sita.rotation.y=-1.134
	b.body(hero).lower(1.,.056+.214*near,true,false,.029)
	for j in 2:
		var child=a[PRINCES[j]]
		var side:float=1. if j else -1.
		var run:=smoothstep(.016+.164*j,.52+.176*j,f) if line==0 else 1.
		var kneeling:=smoothstep(.294+.134*j,.666+.136*j,f) if line==0 else 1.
		var bowing:=smoothstep(.494+.083*j,.843+.091*j,f) if line==0 else 1.
		var low:=bowing*(1.-smoothstep(.0,.833,welcome))
		# Come up beside Rama's shoulders. Both brothers used to turn
		# inward while still bent over, meeting forehead to forehead.
		var x:=side*(.414-.071*near+.197*slip+(1.-run)*.368)
		var z:float=1.013-.582*near-.551*slip+(1.-run)*(2.366+.433*j)
		child.position=Vector3(x,.0,HOME.z+z)
		child.rotation.y=PI+side*(.316+.304*near+.331*slip)
		var bend:=.149+1.626*low+.017*near
		b.body(child).lower(kneeling,bend,true,false,.171*low+.092*near)
		var foot:=HOME+Vector3(side*.218,.074,.308)
		var inside:=j==0
		var press:=smoothstep(.37,.928,low)
		if press>.0:
			var down:=Vector3(.0,-.94,-.34)
			for hand in [false,true]:
				var inner:bool=hand!=inside
				var at:=foot+Vector3(side*(.328 if not inner else .021),.0,.116)
				w.props.hands.touch(child,hand,at,child.global_basis.x.normalized(),down,press,.107)
		var hug:=smoothstep(.13,.919,near)
		if hug>.0:
			var outer:bool=side<.0
			var hand:Vector3=b.bind_point(hero,"spine_03",Vector3(side*.155,-.147,-.124))
			b.raise_hand(child,outer,hand,hug,.131)
			var waist:Vector3=b.bind_point(hero,"spine_03",Vector3(side*.08,-.237,.156))
			b.raise_hand(child,not outer,waist,hug,.12)
		# Open both arms before the boys rise. Wrap the fingers over the
		# far shoulder and slide towards the arm as they part. A second
		# reach on the same wrist would undo the embrace at the first
		# frame of the release.
		var opening:=smoothstep(.0,.323,welcome)
		if opening>.0:
			var breast:Vector3=b.bind_point(hero,"spine_03",Vector3.ZERO)
			var wide:=breast+Vector3(side*.62,.06-.226*open_out,.155)
			var back:Vector3=b.bind_point(child,"spine_03",Vector3.ZERO)+Vector3(side*.057,.155,.094)
			var brace:Vector3=b.bind_point(child,"upperarm_l" if j else "upperarm_r",Vector3.ZERO)
			var wrap:=smoothstep(.506,.875,welcome)*(1.-open_out)
			var point:=wide.lerp(back,wrap)+Vector3.UP*((.091+.113*open_out)*sin(PI*wrap))
			point=point.lerp(brace+Vector3(-side*.038,-.123,.045),smoothstep(.276,.954,slip))
			var across:=Vector3(-side*.81,-.208,-.548).lerp(Vector3.DOWN,slip)
			var along:=Vector3(-side*.56,-.21,.802).lerp(Vector3(side*.585,.018,.81),slip)
			# Route the elbow over his brother's arm before the cuff settles.
			var pole:=Vector3(side*.938,.643,-.228).lerp(Vector3(side*.83,-.99,-.29),open_out)
			w.props.hands.slot(hero,j==1).target(point,across,along,opening,.228,pole)
		child.bends.sample()
	hero.bends.sample()

func sprinkle(from:Vector3,to:Vector3,when:float) -> void:
	for j in droplets.size():
		var f:=when*1.896-j*.051
		var drop:=droplets[j]
		drop.visible=f>.0 and f<1.
		if drop.visible:
			var spread:=Vector3(.068*sin(3.943*j),-.009,.063*cos(1.933*j))
			drop.position=from.lerp(to+spread,f)+Vector3.UP*(.076*f*(1.-f))
	if not sound and when>.276:
		w.foley.play("eddy",-22.)
		sound=true

func aid(line:int,f:float) -> void:
	var b=w.props.family
	var lady=w.view.actors.sita
	var pour:=smoothstep(.295,.792,f) if line==4 else 1. if line>4 else .0
	var free:=smoothstep(.0,.435,f) if line==5 else 1. if line>5 else .0
	var return_cup:=smoothstep(.0,.963,f) if line==6 else .0
	var take:=smoothstep(.49,.871,f) if line==3 else 1. if line>3 else .0
	var release:=smoothstep(.66,.923,f) if line==6 else .0
	var kneel:=smoothstep(.249,.677,f) if line==3 else 1. if line>3 else .0
	var reach:=smoothstep(.0,.534,f) if line==4 else 1. if line>4 else .0
	var clasp:=take*(1.-release)
	var withdraw:=smoothstep(.762,.996,f) if line==4 else 1. if line>4 else .0
	var follow:=reach*(1.-free)*(1.-.291*withdraw)
	var incline:float=kneel*(1.-reach+return_cup)
	lady.position=SITA+Vector3(-.66*kneel-.304*follow,.0,-.083*kneel)
	lady.rotation.y=lerp_angle(-1.017,.321,incline)
	lady.rotation.y=lerp_angle(lady.rotation.y,-1.489,follow)
	b.body(lady).lower(kneel,.297+1.18*incline+.467*follow,true,false,.133*incline)
	var carried:Vector3=b.bind_point(lady,"spine_03",Vector3(.0,-.167,.323))
	var lifted:=CHALICE.lerp(carried,reach*(1.-return_cup))
	var head:Vector3=b.bind_point(w.view.actors.rama,"Head",Vector3(.0,.093,.127))
	var goal:=head+Vector3(.116,.189,.024)
	lifted=lifted.lerp(goal,follow)
	var balanced:Vector3=w.props.hands.balance(lady,lifted,.104)
	var where:=lifted.lerp(balanced,take*(1.-release))
	var tip:float=1.391*pour*(1.-free)
	cup.rotation=Vector3(tip,lady.rotation.y,.0)
	cup.position=where-cup.basis.y*.079
	w.props.hands.carry(lady,where,.104,clasp,.218)
	if lady.sari:lady.sari.sleeves()
	lady.bends.sample()
	if line==4:
		var rim:=cup.to_global(Vector3(.0,.127,.078))
		sprinkle(rim,head,clampf((f-.533)/.461,.0,1.))
		if follow>.978 and pour>.949:
			var drift:=Vector2(rim.x-head.x,rim.z-head.z).length()
			arrival=maxf(arrival,drift)
	if line==5:sprinkle(Vector3.ZERO,Vector3.ZERO,1.)
	if line==6 and f>.97:cup.position=CHALICE-Vector3.UP*.079

func loss(line:int,f:float) -> void:
	var b=w.props.family
	var a=w.view.actors
	var rama=a.rama
	var brother=a.lakshmana
	var down:=smoothstep(.073,.687,f) if line==3 else 1. if line>3 else .0
	var catch:=smoothstep(.049,.711,f) if line==3 else 1. if line>3 else .0
	var revive:=smoothstep(.089,.753,f) if line==5 else 1. if line>5 else .0
	var prop:=smoothstep(.038,.318,f) if line==4 else 1.-revive if line>4 else .0
	var collapse:=down*(1.-revive)
	var keep:=catch*(1.-revive)
	var still:=smoothstep(.021,.244,f) if line==3 else 1.-smoothstep(.0,.469,f) if line==5 else 1. if line==4 else .0
	var quiet:=smoothstep(.69,.984,f) if line==2 else 1. if line>2 else .0
	rama.position=HOME
	rama.rotation.y=-.431*(1.-quiet)
	b.body(rama).recline(collapse,prop)
	if line>=3:rama.face_acting.shape("Blink",still)
	if line==5:
		b.body(rama).bow(.348*revive)
	if line==6:b.body(rama).bow(.347-.268*smoothstep(.4,.881,f))
	for hand in [true,false]:
		var s:=1. if hand else -1.
		var palm:Vector3=b.bind_point(rama,"pelvis",Vector3(.281*s,.211,.337))
		var rest:=HOME+Vector3(.353*s,.136,-.188)
		var folded:Vector3=b.bind_point(rama,"spine_03",Vector3(.092*s,-.181,.348))
		var aim:=palm.lerp(rest,collapse)
		aim=aim.lerp(folded,revive)
		var bottom:=Vector3(0.,-.217,1.)
		var grip:Vector3=w.props.hands.slot(rama,hand).correction(aim,Vector3.RIGHT,bottom)
		w.props.hands.touch(rama,hand,aim+grip,Vector3.RIGHT,bottom,1.,.147+.12*revive)
	rama.bends.sample()
	var back:Vector3=b.bind_point(rama,"neck_01",Vector3(.0,-.024,-.012))
	brother.position=LAKSHMANA+Vector3(2.468*catch,.0,-.556*catch+.35*revive)
	brother.rotation.y=lerp_angle(1.18,.34,catch)
	b.body(brother).lower(catch,.412+.582*keep,true,false,.129*keep)
	var action:=smoothstep(.25,.97,keep)
	var near:Vector3=b.bind_point(rama,"upperarm_r",Vector3(-.017,.017,.019))
	b.raise_hand(brother,false,near,action,.23)
	b.raise_hand(brother,true,back+Vector3(.102,.013,-.036),action,.129)
	if action>.966:held=true
	if still>.981:touched=true
	for j in 2:
		var child=a[PRINCES[j]]
		var lean:=.134+(.121 if line==2 else .123)*sin(f*PI)+.431*keep
		child.position=HOME+Vector3(1.107 if j else -.837,-.028,.822 if j else .362)
		child.position.z-=.337*keep
		if j==0:child.position.x-=.057*keep+.019*catch
		child.rotation.y=lerp_angle(-2.151,-1.867,keep) if j else lerp_angle(1.846+.115*catch,2.147,keep)
		b.body(child).lower(1.,lean,true,false,.029)
		if j==0:
			var arm:Vector3=b.bind_point(rama,"upperarm_r",Vector3(-.047,.029,.077))
			b.raise_hand(child,true,arm,keep,.207)
			if line==6:
				var at:Vector3=b.bind_point(rama,"upperarm_r",Vector3(.0,.043,.043))
				b.raise_hand(child,true,at,smoothstep(.144,.667,f),.174)
		child.bends.sample()
	# Keep their hands together as the news sinks in. On the collapse
	# the same hand moves to Rama's arm, leaving room for Lakshmana.
	var hold:=smoothstep(.57,.971,f) if line==1 else 1. if line==2 else 1.-smoothstep(.0,.233,f) if line==3 else .0
	if hold>.0:brothers(rama,a.bharata,hold)
	aid(line,f)
	eyes=rama.eye_position()
	if still>.947 and line==4:faded=eyes.y

func brothers(rama,bharata,amount:float) -> void:
	var p=w.props
	var left=p.hands.slot(bharata,true)
	var right=p.hands.slot(rama,false)
	var to_brother:Vector3=Vector3(-1.,-.18,.393).normalized()
	var spot:=HOME+Vector3(-.394,.597,.357)
	for i in 4:
		spot+=right.correction(spot-Vector3.UP*.021,Vector3.UP,to_brother)
		spot+=left.correction(spot+Vector3.UP*.021,Vector3.DOWN,-to_brother)
	var hand:Vector3=right.position.lerp(spot-Vector3.UP*.021,amount)
	var gap:float=p.hands.touch(rama,false,hand,Vector3.UP,to_brother,1.,.309)
	gap=maxf(gap,p.hands.touch(bharata,true,spot+Vector3.UP*.021,Vector3.DOWN,-to_brother,amount,.321))
	if amount>.999:
		clasp_error=maxf(clasp_error,gap)
		hands_met=true
	rama.bends.sample()
	bharata.bends.sample()

func pose(scene:String,line:int,f:float) -> void:
	if scene=="brothers":kneel(line,f)
	if scene=="meeting":loss(line,f)
	for id in ALL:w.view.sync_shadow(id)

func leave(scene:String) -> void:
	if scene!="meeting":return
	w.view.actors.rama.face_acting.shape("Blink",.0)
	for drop in droplets:drop.hide()
	cup.position=CHALICE-Vector3.UP*.079

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	if scene=="brothers":
		var centre:=HOME+Vector3(.0,.941,.613)
		if line==0:
			if f<.484:return [centre+Vector3(-2.536,.673,4.072-.84*f),centre+Vector3(.0,.194,.0),36.7,6]
			return [centre+Vector3(2.629,-.276,1.616),centre+Vector3(.0,-.316,-.217),33.9,7]
		if line==1:
			var focus:=HOME+Vector3(.0,.785+.144*f,.25)
			return [focus+Vector3(1.83-.973*f,.329,2.084),focus,32.3,8]
		var focus:=HOME+Vector3(.0,.933,.251)
		return [focus+Vector3(-.431-.346*f,1.372,2.417),focus,34.8,9]
	if scene=="meeting":
		if line==0:
			var spot:=HOME+Vector3(-.09,.841,.066)
			return [spot+Vector3(-2.221,.627,3.736-.849*f),spot,31.173,1]
		if line==1:
			var head:Vector3=a.rama.eye_position()-Vector3.UP*.093
			return [head+Vector3(-.281+.306*f,.193,1.981-.36*f),head,24.17,2]
		if line==2:
			var both:=HOME+Vector3(-.36,.724,.224)
			return [both+Vector3(.385+.041*f,.194,2.521-.091*f),both,28.66,3]
		if line==3:
			var focus:=HOME+Vector3(-.062,.68-.14*f,.0)
			return [focus+Vector3(.619+.394*f,1.24+1.036*f,2.919),focus,34.8,4]
		if line==4:
			if f<.41:
				var spot:=HOME+Vector3(.027,.598,-.193)
				return [spot+Vector3(.993,2.488,2.338),spot,38.,5]
			var at:Vector3=a.rama.eye_position()+Vector3(.071,.092,.0)
			return [at+Vector3(-.557,.891,1.063),at,24.94,6]
		if line==5:
			var head:Vector3=a.rama.eye_position()+Vector3(.0,-.087,.0)
			return [head+Vector3(-.458+.287*f,.302,2.629),head+Vector3(.0,.084,.0),32.56,7]
		var spot:=HOME+Vector3(.0,.729,.0)
		return [spot+Vector3(.215,1.248+.77*f,3.562+1.49*f),spot,36.6,8]
	return []
