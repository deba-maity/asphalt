extends RefCounted
# Physical transitions between free movement and combat. All props live
# beneath one shot root so Skip cannot leave a weapon on the next set.
const GROUND=preload("res://mithila/space/dandaka/ground_pin.gd")
const SCENES:=["oldfire","boonv","releasev","scars","appeal","secondappeal","three","onfoot","quiet"]
const ARROW=preload("res://scripts/arrow.gd")
const WEAPON=preload("res://mithila/space/dandaka/combatant.gd")
const GLOW=preload("res://mithila/space/dandaka/ash.gdshader")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
var w
var stage:Node3D
var scene:String
var center:Vector3
var arrows:Array=[]
var sword
var ash:MultiMeshInstance3D
var earth:MeshInstance3D
var used:Dictionary={}
var cut:=0
var paper:MultiMeshInstance3D
var hero
var halo:MeshInstance3D
var burst:MeshInstance3D
var enemy
var company:Dictionary

func start(walk,key:String,at:Vector3) -> void:
	w=walk
	scene=key
	stage=w.props.bundle(w.props.root,at)
	center=at
	company=w.view.actors
	hero=company.rama if company.has("rama") else null
	enemy=company.get("guha")
	if key in ["boonv","three"]:
		for i in (6 if key=="boonv" else 3):
			var item:=ARROW.new()
			stage.add_child(item)
			item.get_child(0).material_override=w.props.shafts
			item.get_child(0).scale=Vector3(1.83,1.83,1.)
			item.hide()
			arrows.append(item)
	elif key=="oldfire":
		var material:=ShaderMaterial.new()
		material.shader=GLOW
		ash=particles(material,QuadMesh.new(),94 if w.view.quality==0 else 173)
		ash.hide()
		halo=glow(Vector2(3.743,5.434))
		burst=glow(Vector2(3.973,4.436))
	elif key=="releasev":
		var mound:=FORM.new()
		mound.oval(Vector3.ZERO,Vector3(2.51,.564,1.243),Color("513220"),18)
		for i in 58:
			var a:=i*2.399
			var p:=Vector3(cos(a)*2.32,.0,sin(a)*1.076)
			var radius:=.113+.117*absf(sin(i*.716))
			mound.oval(p,Vector3(radius,radius*.631,radius*1.31),Color("745035") if i%2 else Color("60472d"),5)
		earth=mound.finish(stage)
		earth.position.y=-.64
		var material:=ShaderMaterial.new()
		material.shader=GLOW
		ash=particles(material,QuadMesh.new(),78)
		ash.hide()
	elif key=="scars":
		sword=WEAPON.new()
		sword.build(w,company.lakshmana,"blade",stage)
		sword.weapon.hide()
	elif key=="quiet":
		var petals:=FORM.new()
		var pink:=Color("e88c78")
		var tip:=Color("ffe9b4")
		for j in 5:
			var angle:=TAU*j/5.
			var n:=Vector3(cos(angle),.0,sin(angle))
			var x:=Vector3.UP.cross(n)
			petals.section(Vector3.ZERO,n*.023+x*.021,n*.048+Vector3.UP*.014,n*.023-x*.021,pink,tip)
		var flower:=petals.finish(stage)
		paper=particles(flower.material_override,flower.mesh,136 if w.view.quality==0 else 276)
		flower.hide()
	pose(.0)

func particles(material:Material,shape:Mesh,count:int) -> MultiMeshInstance3D:
	var flakes:=MultiMeshInstance3D.new()
	stage.add_child(flakes)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=shape
	mm.instance_count=count
	flakes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flakes.material_override=material
	flakes.multimesh=mm
	flakes.custom_aabb=AABB(Vector3(-8.,-.5,-8.),Vector3(16.,11.,16.))
	return flakes

func place(actor,p:Vector3,yaw:float) -> void:
	actor.position=center+p
	actor.rotation=Vector3(.0,yaw,.0)

func ring(index:int,cue:String,db:float) -> void:
	if used.has(index):return
	used[index]=true
	if cue=="timber":w.foley.play(cue,db)
	else:w.director.audio.effect(cue,db,.881+.063*(index%4))

func face_guard(woman,weight:float) -> void:
	if weight<=.0:return
	var head:Vector3=woman.eye_position()
	var ahead:Vector3=woman.global_basis.z.normalized()
	var across:Vector3=woman.global_basis.x.normalized()
	var point:=head+ahead*.065-Vector3.UP*.067-across*.022
	w.props.hands.touch(woman,false,point,-ahead,Vector3.UP+across*.38,weight,.093)
	var arm:=head+ahead*.19-Vector3.UP*.201-across*.03
	w.props.hands.touch(woman,true,arm,-across,Vector3.UP,weight,.272)

func scars(i:int,f:float) -> void:
	var sita=company.sita
	var brother=company.lakshmana
	var woman=company.kaikeyi
	var pull:=smoothstep(.06,.91,f) if i==0 else 1.
	var turn:=smoothstep(.05,.417,f) if i==1 else 1. if i>1 else .0
	var back:=smoothstep(.52,.713,f) if i==1 else 1. if i>1 else .0
	var run:=smoothstep(.48,1.,f) if i==2 else .0
	place(hero,Vector3(-.231-.287*pull,.0,.114),1.218)
	place(sita,Vector3(-.813-.422*pull,.0,-.137),1.074-.71*back)
	place(brother,Vector3(1.96-.496*turn,.0,-.461+.371*turn),-1.277)
	place(woman,Vector3(.417+.17*back+.964*run,.0,.053+.491*back+2.73*run),-1.431+.913*back+.827*run)
	var shoulder:Vector3=sita.position+Vector3(.147,1.396,.081)
	w.props.hands.touch(hero,false,shoulder,Vector3.LEFT,Vector3.UP,.942,.208)
	var guard:Vector3=hero.position+Vector3(.426,1.246,.054)
	w.props.hands.touch(hero,true,guard,Vector3.LEFT,Vector3.UP,1.-.496*back,.103)
	sword.weapon.visible=i==1 and f>.092 and f<.699
	if sword.weapon.visible:sword.arm(.0,w.acting_clock,smoothstep(.091,.66,f),true)
	if i==1 and f>.446:ring(0,"loose",-12.)
	face_guard(woman,back)
	if run>.0:
		woman.pose(woman.pace_clip,w.line_clock*1.941,.0)
		face_guard(woman,back)

func thorns(i:int,f:float) -> void:
	place(enemy,Vector3(.0,.0,-1.13),.073)
	place(hero,Vector3(-1.319,.0,1.516),2.737)
	place(company.lakshmana,Vector3(1.519,.0,1.136),-2.639)
	place(company.sita,Vector3(-2.513,.0,1.741),2.029)
	var start:=.0 if i==0 else f if i==1 else 1.
	var recoil:=sin(start*PI)*sin(start*PI*6.)
	enemy.rotation.x=-.148*recoil
	for j in arrows.size():
		var t:=smoothstep(.023+j*.042,.48+j*.073,start)
		var impact:Vector3=enemy.position+Vector3((j%3-1.)*.233,2.293+.361*sin(1.31*j),.426)
		var reach:=Vector3(.367*sin(j*1.74),.12*cos(j*3.22),-1.).normalized()
		reach=reach.rotated(Vector3.RIGHT,2.307*t)
		var shift:=Vector3(.71*t*cos(j),-(impact.y-.13)*t*t,t*(1.32+.17*j))
		# The encounter root is already translated to the clearing.
		arrows[j].align_from(stage.to_local(impact+shift)-reach*ARROW.LENGTH,reach)
		arrows[j].visible=i<=1 and t<.996
		if i==1 and t>.891 and j%2:ring(j,"stone-step",-17.)

func burial(i:int,f:float) -> void:
	var depth:=smoothstep(.0,.736,f) if i==2 else 1. if i>=3 else .0
	var release:=smoothstep(.49,.961,f) if i==1 else 1. if i>=2 else .0
	place(enemy,GROUND.GIANT-Vector3.UP*1.6*depth,.0)
	enemy.rotation.z=GROUND.TURN
	place(hero,GROUND.RAMA.lerp(Vector3(1.441,.0,1.567),release),PI)
	place(company.lakshmana,GROUND.BROTHER.lerp(Vector3(-1.501,.0,-1.346),release),.127)
	if release<1.:
		var foot:=GROUND.wrist(w,center,enemy,1.-release)
		GROUND.stand(w,center,hero,foot,1.-release)
		w.props.family.body(company.lakshmana).lower(.47*(1.-release),.357,false,false)
	place(company.prince,Vector3(.0,-.319*(1.-smoothstep(.0,.213,f)),.0),.326)
	earth.position.y=-.64+.596*depth
	earth.visible=i>=2
	ash.visible=i>=2
	if i>=2:
		var mm:=ash.multimesh
		var show:=smoothstep(.416,.899,f) if i==2 else 1.-smoothstep(.48,.986,f)
		for j in mm.instance_count:
			var t:=fposmod(j*.13531+w.acting_clock*.137,1.)
			var angle:float=j*2.455+w.acting_clock*.637
			var p:=Vector3(sin(angle),.0,cos(angle))*(1.561-.807*t)+Vector3.UP*(.171+3.39*t)
			mm.set_instance_transform(j,Transform3D(Basis.IDENTITY,p))
			mm.set_instance_custom_data(j,Color(.162+.073*sin(j),angle,sin(t*PI)*show,.0))

func arrows_of_three(i:int,f:float) -> void:
	place(enemy,Vector3(-1.163,.0,-2.6),.471)
	place(hero,Vector3(.978,.0,1.066),-2.706)
	place(company.warden,Vector3(.91,.0,-3.78),-.421)
	for j in 3:
		var delay:=f-.126*j
		var from:Vector3=enemy.eye_position()+Vector3(.062*j,-.174,.0)
		var brow:Vector3=hero.eye_position()+Vector3(.033*(j-1),.054,.0)
		var path:Vector3=(brow-from).normalized()
		var t:=smoothstep(.076,.395,delay)
		arrows[j].visible=i==1 and delay>.076 and delay<.413
		arrows[j].align_from(stage.to_local(from.lerp(brow,t))-path*ARROW.LENGTH,path)
		if i==1 and delay>.112:ring(j,"loose",-9.)
	if i==1:hero.rotation.x=-.147*absf(sin(f*PI*7.))*sin(f*PI)

func flowers(f:float) -> void:
	var mm:=paper.multimesh
	for j in mm.instance_count:
		var rise:=smoothstep(.004+.127*sin(j*7.1),.815+.179*cos(j*1.42),f)
		var x:=sin(j*2.419)*6.7
		var z:=cos(j*.817)*5.997
		var p:=Vector3(x+.92*sin(rise*5.1+j),.098+(1.-rise)*(3.7+1.46*sin(j*1.797)),z+.691*rise)
		var spin:=Basis.from_euler(Vector3(5.413*rise+j,j*1.236,4.773*rise+j*.413))
		mm.set_instance_transform(j,Transform3D(spin.scaled(Vector3.ONE*1.51),p))
	w.props.battle.pressure=.187*(1.-f)

func pose(f:float) -> void:
	var i:int=w.line
	match scene:
		"oldfire":ascend(i,f)
		"boonv":thorns(i,f)
		"scars":scars(i,f)
		"releasev":burial(i,f)
		"three":arrows_of_three(i,f)
		"onfoot":
			var leap:=smoothstep(.13,.659,f)
			place(enemy,Vector3(-1.374+1.071*leap,.737*(1.-leap)+sin(PI*leap)*.649,-1.116+.672*leap),.657)
			place(hero,Vector3(2.,.0,1.619),-2.316)
		"appeal","secondappeal":face_guard(company.kaikeyi,1.)
		"quiet":flowers(f)
	for id in company:
		if company[id].visible:w.view.sync_shadow(id)

func lens(i:int,f:float) -> Array:
	var eye:Vector3
	var look:Vector3
	var lens_size:=35.
	var index:=i*3
	match scene:
		"oldfire":
			if i==0:
				look=company.valmiki.eye_position()-Vector3.UP*.157
				eye=look+Vector3(-.56+.38*f,.081,1.881)
			elif i==1:
				look=company.valmiki.eye_position()+Vector3(-.547,.0,.19)-Vector3.UP*.217
				eye=look+Vector3(.604-f,.17,3.247)
			else:
				var lift:=flight(f)
				look=hearth()+Vector3(-.596*(1.-smoothstep(.0,.295,f)),.91+lift,.0)
				var far:=smoothstep(.712,1.,f)
				eye=hearth()+Vector3(2.15-1.581*f,.92+lift*(.729-.71*far),4.261-1.658*f+1.008*far)
				lens_size=38.+5.*far
		"boonv":
			if i==0:
				look=enemy.position+Vector3(.0,2.84,.426)
				eye=look+Vector3(-1.547+.563*f,-.281,4.037)
			elif i==1:
				look=enemy.eye_position()-Vector3.UP*(.471-.317*f)
				eye=look+Vector3(.916,-.783,3.407-1.27*f)
			else:
				look=company.lakshmana.eye_position()-Vector3.UP*.133
				eye=look+Vector3(-1.247,.074,-1.493)
		"releasev":
			if i<2:
				look=enemy.eye_position()
				eye=look+Vector3(-.841+f*.976,.721,2.893-.466*f)
			elif i==2:
				look=center+Vector3.UP*.417
				eye=look+Vector3(-1.334+f,5.953-3.726*f,4.536)
				lens_size=43.
			else:
				look=company.prince.eye_position()-Vector3.UP*.196
				eye=look+Vector3(.576,.141,2.493-.511*f)
		"scars":
			if i==0:
				look=hero.eye_position()-Vector3.UP*.268
				eye=look+Vector3(.813,.171,3.427-.641*f)
			elif i==1 and f<.391:
				look=company.lakshmana.position+Vector3.UP*1.273
				eye=look+Vector3(-.829,-.274,2.261-.413*f)
			elif i==1:
				# Hold on Sita during the blow. The next shot belongs to
				# Shurpanakha, who turns to the men and demands an answer.
				index+=1
				look=company.sita.eye_position()-Vector3.UP*.073
				eye=look+Vector3(.301,.037,1.32-.28*f)
				lens_size=28.
			else:
				look=company.kaikeyi.eye_position()-Vector3.UP*(.146+.212*f)
				eye=look+Vector3(-1.238+.61*f,.016,1.573+1.846*f)
		"three":
			if i==0:
				look=enemy.eye_position()-Vector3.UP*.163
				eye=look+Vector3(.786+.416*f,-.241,2.807-.467*f)
			elif i==1:
				look=hero.eye_position()+Vector3(-.241,-.196,-.536)
				eye=look+Vector3(2.764-f,.131,-.563)
			else:
				look=hero.eye_position()-Vector3.UP*.127
				eye=look+Vector3(-.894,-.243,-1.651+.231*f)
		"onfoot":
			look=enemy.position+Vector3.UP*1.063
			eye=look+Vector3(1.931,.68,3.394)
			lens_size=42.
		"quiet":
			look=hero.position+Vector3.UP*1.013
			eye=look+Vector3(-2.175+4.*f,3.37-2.98*f,5.272)
		_:return []
	var changing:=index!=cut
	cut=index
	return [eye,look,lens_size,changing]

func leave() -> void:
	if is_instance_valid(stage):stage.queue_free()

func glow(size:Vector2) -> MeshInstance3D:
	var panel:=MeshInstance3D.new()
	stage.add_child(panel)
	var plane:=QuadMesh.new()
	plane.size=size
	panel.mesh=plane
	panel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheen:=ShaderMaterial.new()
	sheen.shader=preload("res://mithila/space/kosala/wick.gdshader")
	panel.material_override=sheen
	panel.hide()
	return panel

func hearth() -> Vector3:return w.props.home.position+Vector3(2.,.02,3.11)

func flight(f:float) -> float:
	var rise:=smoothstep(.341,1.,f)
	return 2.19*rise+7.214*pow(maxf(.0,(f-.647)/.353),2.)

func ascend(i:int,f:float) -> void:
	var sage=company.valmiki
	var youth=company.prince
	var fire:=hearth()
	var u:=f if i==2 else .0
	var entry:=smoothstep(.0,.322,u)
	var lift:=flight(u)
	var rising:=u>.313
	var at:=fire+Vector3(-.114*lift,lift,.013)
	sage.position=(center+Vector3(-.349,.0,-.544)).lerp(fire,entry)
	sage.rotation.y=lerp_angle(-.794,2.571,smoothstep(.0,.086,u))
	place(hero,Vector3(-1.57,.0,.87),2.493-.218*entry)
	place(company.sita,Vector3(-2.596,.0,.678),2.15)
	place(company.lakshmana,Vector3(-2.33,.0,1.843),2.577)
	if i!=2:return
	if rising!=youth.visible:
		w.acting.showing("valmiki",not rising)
		w.acting.showing("prince",rising)
	if not rising:sage.pose(sage.pace_clip,w.line_clock*1.184,.0)
	else:
		youth.position=at
		youth.rotation.y=-.565+.479*smoothstep(.316,.912,u)
		var clip:String="promise/Salute" if youth.player.has_animation("promise/Salute") else youth.rest_clip
		youth.pose(clip,.464+.619*smoothstep(.241,.916,u),.0)
		w.view.sync_shadow("prince")
	for who in [hero,company.sita,company.lakshmana]:
		who.acting(who.rest_clip,.0,w.acting_clock,w.clock,{},.0,"wonder",at+Vector3.UP*1.47,true)
	ash.show()
	burst.show()
	halo.show()
	var shine:=smoothstep(.039,.303,u)
	var flash:=shine*(1.-smoothstep(.336,.541,u))
	halo.global_position=at+Vector3(-.13,.971,-.362)
	burst.global_position=fire+Vector3(.16,.982,.436)
	burst.material_override.set_shader_parameter("strength",13.63*flash)
	halo.material_override.set_shader_parameter("strength",shine*(3.181+1.69*smoothstep(.68,.99,u)))
	var haze:=ash.multimesh
	for j in haze.instance_count:
		var v:=fposmod(j*.136179+w.line_clock*.4531,1.)
		var phase:float=j*2.455+w.line_clock*.896
		var p:=fire+Vector3(cos(phase),.0,sin(phase))*(.317+.683*v+.11*cos(j*3.31))
		p.y+=v*(1.143+2.591*shine+lift)
		p.x-=v*lift*.114
		haze.set_instance_transform(j,Transform3D(Basis.IDENTITY,p-center))
		haze.set_instance_custom_data(j,Color(.103+.063*cos(j),phase,sin(v*PI)*(.34+.84*shine),.0))
	if u>.076:ring(0,"promise-fire",-11.)
	if u>.314:ring(1,"promise-arrival",-13.)
