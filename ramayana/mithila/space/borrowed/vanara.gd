extends "res://scripts/vanara.gd"

# One joint layout lets a traveller use the old ledge catches, handholds
# and stride samples while the brothers share their combat blocking.
const G=preload("res://mithila/space/dandaka/carving.gd")
const FIT=preload("res://mithila/space/kosala/grip.gd")
const GOLD:=Color("e6a640")
const LIGHT:=Color("ffdb85")
const SHELL:=Color("fff1c4")
const RED:=Color("b33922")
const JADE:=Color("188773")
const PALETTE:={
	"jambavan":[Vector3(1.162,1.042,1.208),Color("4e4139"),Color("65837b"),Color("8b6f4f")],
	"sushena":[Vector3(1.084,.978,1.051),Color("f4c582"),Color("dfbe86"),Color("89d398")],
	"rishabha":[Vector3(1.089,1.067,1.051),Color("bd9379"),Color("c56447"),Color("ebaf6f")],
	"gavaya":[Vector3(1.037,1.014,1.043),Color("ccae86"),Color("5fa3ca"),Color("92d8df")],
	"dadhimukha":[Vector3(1.124,.957,1.168),Color("e0e6ed"),Color("c6cfd5"),Color("fff3c6")],
	"nala":[Vector3(1.021,1.014,1.042),Color("b4a08d"),Color("ae997a"),Color("ffdd81")],
	"nila":[Vector3(1.09,1.031,1.02),Color("768890"),Color("8c9aa8"),Color("9ce5d8")],
	"mainda":[Vector3(.954,.986,.975),Color("eda46e"),Color("ec9b6e"),Color("ffd895")],
	"hanuman":[Vector3.ONE,Color("fff6e9"),Color("fff9ec"),Color("fff7df")],
	"sugriva":[Vector3(1.071,1.039,1.071),Color("e2ac79"),Color("ffb26f"),Color("f8ce84")],
	"vali":[Vector3(1.132,1.077,1.121),Color("eeb579"),Color("f19e67"),Color("ffcf83")],
	"tara":[Vector3(.876,.921,.931),Color("ffe0ba"),Color("6ebdcb"),Color("ffd797")],
	"angada":[Vector3(.916,.943,.912),Color("df9f77"),Color("9db7f2"),Color("ffe7a2")]}
var identity:="hanuman"
var garland:MeshInstance3D
var figure_root:Node3D
var hands:=FIT.new()
var skull:=0
var appearance=preload("res://mithila/space/ensemble/forest.gd").new()
var bind:=Transform3D.IDENTITY
var regalia:MeshInstance3D
var talk:=.0
var guard_height:=.0
var impact_lean:=.0
var gesture:="idle"
var interest:=Vector3.INF
var final_pose
var articulation:=preload("res://mithila/space/borrowed/vanara_speech.gd").new()

static func spawn(parent:Node3D,id:String):
	var kin=load("res://mithila/space/borrowed/vanara.gd").new()
	kin.identity=id
	kin.name="Forest_"+id
	parent.add_child(kin)
	return kin

func _ready() -> void:
	super._ready()
	figure_root=get_child(0)
	articulation.bind(figure_root.find_child("Hanuman",true,false) as MeshInstance3D,identity)
	skull=rig.find_bone("Head")
	bind=rig.get_bone_global_rest(skull).affine_inverse()
	var palette:Array=PALETTE.get(identity,PALETTE.hanuman)
	scale=palette[0]
	# Materials are local to the actor. A change of king cannot recolour
	# the other fighter or the young prince in the same shot.
	for skin:MeshInstance3D in figure_root.find_children("*","MeshInstance3D",true,false):
		skin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in skin.mesh.get_surface_count():
			var old:=skin.mesh.surface_get_material(i) as StandardMaterial3D
			if not old:continue
			var paint:=old.duplicate() as StandardMaterial3D
			var tone:Color=palette[1] if i in [0,4] else palette[2] if i==1 else palette[3] if i==2 else Color.WHITE
			paint.albedo_color*=tone
			paint.emission_enabled=true
			paint.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
			paint.emission=Color(.22,.184,.161)
			skin.set_surface_override_material(i,paint)
	adorn()
	var attire=preload("res://mithila/space/ensemble/cast_fit.gd").new()
	if attire.mount_kin(rig,identity):
		regalia.hide()
		appearance.bind(self,attire.resource)
	preload("res://mithila/space/company/perform.gd").new().bind(self,true)

func mount(g,joint:String) -> MeshInstance3D:
	var bone:=BoneAttachment3D.new()
	rig.add_child(bone)
	bone.bone_name=joint
	var mesh:MeshInstance3D=g.finish(bone)
	mesh.transform=rig.get_bone_global_rest(bone.bone_idx).affine_inverse()
	return mesh

func adorn() -> void:
	var g:=G.new()
	var royal:=identity in ["vali","tara"]
	var tint:Color=JADE if identity=="tara" else RED if identity=="vali" else Color("1c6190")
	if identity in ["nala","nila","mainda"]:
		tint={"nala":Color("c48532"),"nila":Color("228478"),"mainda":Color("973e2d")}[identity]
		var y:=Vector3.UP*1.81
		g.rod(y,y+Vector3.UP*.049,.157,.152,tint,15)
		g.rod(y,y+Vector3.UP*.009,.159,.158,GOLD,15)
		for j in 3:
			var p:=y+Vector3(.052*(j-1),.024,.141)
			g.oval(p,Vector3(.011,.018,.014),SHELL,4)
	for side:float in [-1.,1.]:
		var ear:=Vector3(.134*side,1.706,.007)
		g.rod(ear,ear+Vector3.DOWN*.057,.004,.006,LIGHT,6)
		g.oval(ear+Vector3.DOWN*.057,Vector3(.014,.021,.014),SHELL if identity=="tara" else GOLD,5)
	if identity in ["dadhimukha","sushena"]:
		tint=Color("a56538") if identity=="dadhimukha" else Color("408f54")
		if identity=="sushena":
			g.rod(Vector3(.0,1.791,-.01),Vector3(.0,1.839,-.01),.161,.156,tint,16)
			for j in 5:
				var p:=Vector3(-.071+j*.035,1.843,.121)
				g.rod(p,p+Vector3(.027*(j-2),.074-.012*absf(j-2),.037),.017,.002,Color("78b04b"),6)
		for s:float in [-1.,1.]:
			for j in 5:
				var p:=Vector3(s*(.129-.014*j),1.714-.025*j,.051+.013*j)
				g.oval(p,Vector3(.042,.063,.038),Color("cdc6bd"),6)
			g.rod(Vector3(.029*s,1.791,.106),Vector3(.112*s,1.797,.081),.011,.014,Color("f4efe3"),5)
	if identity=="jambavan":
		for side:float in [-1.,1.]:
			var ear:=Vector3(side*.12,1.819,-.027)
			g.oval(ear,Vector3(.069,.073,.047),Color("3c3531"),8)
			g.oval(ear+Vector3.BACK*.037,Vector3(.049,.049,.017),Color("99877a"),7)
			for i in 8:
				var p:=Vector3(side*(.113-.037*cos(i*.86)),1.79-i*.027,.054)
				g.oval(p,Vector3(.043,.069,.053),Color("8c8271") if i>4 else Color("4a433d"),6)
			g.rod(Vector3(side*.029,1.779,.108),Vector3(side*.105,1.796,.069),.014,.019,SHELL,7)
		g.oval(Vector3(.0,1.844,-.019),Vector3(.135,.089,.132),Color("403a35"),12)
		g.oval(Vector3(.0,1.681,.103),Vector3(.092,.06,.096),Color("bcaa91"),10)
		g.oval(Vector3(.0,1.706,.172),Vector3(.049,.029,.034),Color("2e2725"),8)
	elif identity!="hanuman":
		for i in range(-12,13):
			var a:=float(i)*.124
			var p:=Vector3(.126*sin(a),1.817+.019*cos(a),-.001+.123*cos(a))
			g.oval(p,Vector3.ONE*.009,SHELL if identity=="tara" else LIGHT,4)
			if i%3==0:
				var height:=.024+(.072 if royal else .019)*pow(maxf(.0,cos(a)),2.)
				g.rod(p,p+Vector3.UP*height,.021,.003,GOLD,7)
				g.oval(p+Vector3.UP*height*.45+Vector3.BACK*.012,Vector3(.009,.018,.009),tint,5)
		if royal:
			g.rod(Vector3(.0,1.831,-.011),Vector3(.0,1.982,-.031),.121,.048,tint,20)
			for j in 4:
				var brim:=Vector3(.0,1.851+j*.043,-.012-j*.005)
				g.rod(brim,brim+Vector3.UP*.011,.12-j*.021,.119-j*.021,LIGHT,20)
			g.oval(Vector3(.0,2.008,-.032),Vector3(.031,.044,.029),GOLD,7)
	regalia=mount(g,"Head")
	var beads:=G.new()
	var flowers:=G.new()
	for i in 32:
		var a:=TAU*i/32.
		var b:=a+TAU/32.
		var p:=Vector3(.178*sin(a),1.46-.163*cos(a),.166*cos(a))
		var q:=Vector3(.178*sin(b),1.46-.163*cos(b),.166*cos(b))
		beads.rod(p,q,.006,.006,GOLD,5)
		if i%2==0:beads.oval(p,Vector3.ONE*.012,SHELL if identity in ["tara","hanuman"] else GOLD,4)
		if i<10 or i>22:
			var flower:=Vector3(.222*sin(a),1.442-.313*cos(a),.196*cos(a)+.015)
			flowers.oval(flower,Vector3(.039,.046,.038),RED if i%4==0 else SHELL,6)
			flowers.oval(flower+Vector3.BACK*.024,Vector3.ONE*.021,LIGHT,4)
	if identity=="hanuman":
		beads.rod(Vector3(.184,1.534,.066),Vector3(.083,1.37,.176),.012,.01,SHELL)
		beads.rod(Vector3(.083,1.37,.176),Vector3(-.169,1.113,.119),.01,.01,SHELL)
	else:
		beads.oval(Vector3(.0,1.283,.185),Vector3(.056,.071,.021),GOLD,8)
		beads.oval(Vector3(.0,1.283,.203),Vector3(.031,.047,.012),tint,7)
	if identity not in ["hanuman","angada","sugriva","vali","tara"]:mount(beads,"spine_03")
	garland=mount(flowers,"spine_03")
	garland.hide()

func eye_position() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(skull)*(bind*(Vector3(.0,1.732,.102) if appearance.portrait else Vector3(.0,1.752,.105))))

# The sprint pushes one shoulder forward at a time. With a two-handed
# load keep the collarbones level and carry the stride through the hips.
# The hands are solved by the caller once the weight has settled.
func bear(body,amount:float) -> void:
	if amount<=.0:return
	var base:=rig.get_bone_global_pose(rig.find_bone("spine_01"))
	var axis:=rig.get_bone_global_pose(rig.find_bone("neck_01")).origin-base.origin
	var turn:=Quaternion(axis.normalized(),Vector3(.0,1.,.082).normalized())
	body.rotation("spine_01",Basis(turn)*base.basis,.935*amount)
	var chest:=rig.find_bone("spine_03")
	body.rotation("spine_03",rig.get_bone_global_rest(chest).basis,.76*amount)
	for name:String in ["clavicle_l","clavicle_r"]:
		var joint:=rig.find_bone(name)
		if joint>=0:body.rotation(name,rig.get_bone_global_rest(joint).basis,.87*amount)

# Keep the striking arm against the wound while addressing the family.
# Release it as the hips descend so both elbows can support the fall.
func brace_ribs(pressure:float,age:float) -> void:
	if pressure<=.0001:return
	figure_root.rotation.x=.095*pressure
	var centre:=rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
	var reach:=rig.global_basis.orthonormalized()
	var at:=rig.to_global(centre+Vector3(-.047,-.113,.205))
	hands.slot(self,false).target(at,-reach.z,reach.x-reach.y*.226,pressure,.201,reach*Vector3(-.85,-.64,-.52))
	var giving:=.5+.5*sin(age*2.24)
	var offer:=rig.to_global(centre+Vector3(.327,-.247+.084*giving,.363+.061*giving))
	hands.slot(self,true).target(offer,reach.y,reach.z+reach.x*.089,pressure,.24,reach*Vector3(.79,-.87,-.36))

func play(age:float,dt:float,action:String="idle",look:Vector3=Vector3.INF,weight:float=1.) -> void:
	if final_pose:final_pose.restore()
	gesture=action
	interest=look if action!="down" else Vector3.INF
	appearance.restore()
	articulation.update(dt)
	hands.restore()
	var f:=clampf(weight,.0,1.)
	figure_root.transform=Transform3D.IDENTITY
	if action=="run":
		travel(5.128*f,dt)
	elif action=="leap":
		leap(age)
	else:
		travel(.0,dt)
	talk=move_toward(talk,1. if action=="talk" else .0,dt*5.73)
	var rise:=Vector3.UP
	var front:=global_basis.z.normalized()
	var side:=global_basis.x.normalized()
	var motion:=.0
	# The blow drives the guard back with the chest. Dropping both arm
	# targets for the hit would throw the hands through the ribs and
	# snap them back up on the first frame of recovery.
	impact_lean=move_toward(impact_lean,f if action=="stagger" else .0,dt*(9.3 if action=="stagger" else 6.1))
	guard_height=move_toward(guard_height,f if action in ["guard","stagger"] else .0,dt*7.4)
	match action:
		"wounded":
			brace_ribs(f,age)
		"down":
			if not final_pose:
				final_pose=preload("res://mithila/space/company/forest_fall.gd").new()
				final_pose.bind(rig)
			if identity=="vali":brace_ribs(1.-smoothstep(.0,.43,f),age)
		"bow","crouch":
			motion=(.237 if action=="bow" else .333)*f
			figure_root.rotation.x=motion
			figure_root.position.y=-.038*f
			if action=="bow":
				# Bow with the palms in front of the moving breastbone. A fixed
				# world target puts both elbows inside the ribs at full tilt.
				var centre:=rig.get_bone_global_pose(rig.find_bone("spine_03")).origin
				var reach:=rig.global_basis.orthonormalized()
				for s:float in [-1.,1.]:
					var mark:=rig.to_global(centre+Vector3(.025*s,.035,.345))
					var outward:=reach*Vector3(s*.824,-.782,-.43)
					hands.slot(self,s>.0).target(mark,-s*reach.x,reach.y+reach.z*.319,f,.047,outward)
		"guard","strike","ready","stagger":
			var force:=f if action=="strike" else .0
			figure_root.rotation.x=-.12*impact_lean
			figure_root.rotation.z=.073*force+.059*impact_lean
			for s:float in [-1.,1.]:
				var is_lead:=s<.0
				var push:=force if is_lead else .0
				var protect:=.27*guard_height*(1.-push)
				var at:=Vector3(s*(.289-.172*push-.411*protect),1.281+.214*push+protect,.338+.387*push+.079*protect)
				at+=Vector3(s*.062,.042,-.132)*impact_lean
				hands.touch(self,not is_lead,to_global(at),side*s,rise*.74+front*.664,1.,.991)
		"talk":
			var cast=get_node_or_null("CampaignCast")
			if identity=="tara":
				var point:=to_global(Vector3(-.291-.054*sin(age*1.426),.956+.061*cos(age*2.14),.282))
				hands.slot(self,false).target(point,side,front-.274*rise,.689*talk,.18,-side*.671-rise)
			elif not cast or not cast.motion or identity not in ["angada","hanuman","jambavan","sugriva","vali"]:
				var p:=to_global(Vector3(-.396+.124*sin(2.121*age),1.154+.092*cos(age*3.11),.427))
				hands.touch(self,false,p,side,front+.36*rise,talk,.179)
	if identity=="jambavan":rig.set_bone_pose_scale(rig.find_bone("Tail00"),Vector3.ONE*.001)
	var watches:=look.is_finite() and action!="down"
	attention.look_at_point(look if watches else eye_position()+front,1. if watches else .0,dt)
	appearance.update(dt,action)
	if final_pose and action=="down":final_pose.settle(f)
