extends RefCounted

# These are removable hit targets on the existing forest actor. Follow
# the live rig. All costume colours stay on Tataka's own materials.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const BRONZE:=Color("c58e42")
const BARK:=Color("44251c")
const SLATE:=Color("243035")
const ENAMEL:=Color("9a321e")
const IVORY:=Color("ddc999")
var wearer
var mounts:Array[Node3D]=[]
var joints:Array[int]=[]
var rests:Array[Basis]=[]

func mount(node:Node3D,joint:String) -> void:
	var id:int=wearer.rig.find_bone(joint)
	mounts.append(node)
	joints.append(id)
	rests.append(wearer.rig.get_bone_global_rest(id).basis.inverse())

func bind(actor) -> void:
	wearer=actor
	dress()
	for sign_x in [-1.,1.]:
		var plate:=FORM.new()
		var center:=Vector3(.046*sign_x,.0,.0)
		plate.oval(center,Vector3(.211,.166,.197),SLATE,10)
		for j in 5:
			var top:=Vector3(sign_x*(.074+.037*j),.103-.017*j,-.102+.049*j)
			var end:=top+Vector3(sign_x*(.178+.049*j),.215-.018*j,-.084)
			plate.rod(top,end,.059,.005,BARK,7)
			plate.rod(top.lerp(end,.73),end,.019,.002,BRONZE,6)
		for step in 3:
			var r:=.075-.018*step
			for i in 14:
				var a:=TAU*i/14.
				var b:=TAU*(i+1)/14.
				var c:=center+Vector3(.054*sign_x,.027,.177+step*.007)
				var start:=c+Vector3(cos(a),sin(a),0.)*r
				var end:=c+Vector3(cos(b),sin(b),0.)*r
				plate.rod(start,end,.012,.012,ENAMEL if step==1 else BRONZE,6)
		plate.oval(center+Vector3(.054*sign_x,.027,.204),Vector3.ONE*.036,IVORY,6)
		# Carved teeth circle the release boss. Leave its ivory centre clear.
		var hub:=center+Vector3(.054*sign_x,.027,.199)
		for i in 14:
			var a:=TAU*(i+.5)/14.
			var ray:=Vector3(cos(a),sin(a),.0)
			plate.rod(hub+ray*.077,hub+ray*(.098 if i%2 else .126)-Vector3.BACK*.035,.009,.001,IVORY if i%2 else BRONZE,6)
		mount(garment(plate,"ChasedShoulder"),"upperarm_r" if sign_x<0 else "upperarm_l")
	var mask:=FORM.new()
	mask.oval(Vector3(0,.054,.069),Vector3(.164,.165,.109),SLATE,11)
	for sign_x in [-1.,1.]:
		var p:=Vector3(.093*sign_x,.104,.028)
		for i in 9:
			var f:float=float(i+1)/9.
			var q:=Vector3(sign_x*(.093+.24*sin(1.98*f)),.104+.324*pow(f,1.48),.028-.123*f)
			mask.rod(p,q,.084*(1.11-f),.084*(1.-f)+.002,BARK if i<6 else IVORY)
			if i in [1,3,5]:mask.rod(p,p.lerp(q,.41),.09*(1.11-f),.091*(1.06-f),BRONZE)
			p=q
		for i in 4:
			var a:=Vector3(.028*sign_x,.112-.023*i,.171)
			var b:=Vector3(sign_x*(.155-.015*i),.156-.021*i,.112)
			mask.rod(a,b,.018,.006,BRONZE if i%2==0 else ENAMEL)
		mask.rod(Vector3(.102*sign_x,-.017,.13),Vector3(.132*sign_x,-.16,.169),.027,.003,IVORY)
		mask.oval(Vector3(.063*sign_x,.04,.168),Vector3(.033,.011,.013),IVORY,6)
		mask.oval(Vector3(.063*sign_x,.04,.178),Vector3(.009,.012,.008),ENAMEL,6)
		mask.oval(Vector3(.063*sign_x,.04,.183),Vector3(.004,.01,.005),SLATE,6)
		for i in 6:
			var a:=Vector3(sign_x*(.029+.019*i),.018-.013*i,.184-.011*i)
			var b:=Vector3(sign_x*(.044+.017*i),-.059-.012*i,.163-.007*i)
			mask.rod(a,b,.012,.002,BRONZE if i%2 else ENAMEL,6)
		mask.rod(Vector3(sign_x*.011,.049,.181),Vector3(sign_x*.108,.067,.15),.009,.003,BRONZE,6)
	# Inset garnet and the engraved ridge draw the two sweeping brows together.
	mask.oval(Vector3(0,.122,.17),Vector3(.039,.058,.016),BRONZE,7)
	mask.oval(Vector3(0,.122,.178),Vector3(.027,.044,.021),Color("be3d23"),8)
	for i in 16:
		var a:=TAU*i/16.
		mask.oval(Vector3(.032*sin(a),.122+.051*cos(a),.184),Vector3.ONE*.005,IVORY if i%4==0 else BRONZE,4)
	mask.rod(Vector3(0,.195,.081),Vector3(0,-.019,.207),.022,.008,BRONZE)
	mount(garment(mask,"HornedVisage"),"Head")
	var mantle:=FORM.new()
	for side in [-1.,1.]:
		for i in 9:
			var f:=float(i)/8.
			var p:=Vector3(side*(.014+.273*f),.114-f*.12,-.131)
			var q:=p+Vector3(side*(.19+.071*f),-.83+.38*f,-.113-.169*f)
			mantle.rod(p,q,.125-.041*f,.023,SLATE if i%2==0 else BARK,7)
			mantle.rod(p.lerp(q,.71),p.lerp(q,.74),.059,.054,BRONZE,7)
		mantle.rod(Vector3(.168*side,.13,.077),Vector3(0,-.14,.197),.042,.029,BARK)
		mantle.rod(Vector3(.168*side,.132,.097),Vector3(0,-.138,.216),.018,.013,BRONZE)
	mantle.oval(Vector3(0,-.135,.21),Vector3(.056,.074,.033),ENAMEL,8)
	mount(garment(mantle,"BlackThornMantle"),"spine_03")
	belt()

func update(broken:int) -> void:
	for i in joints.size():
		var pose:Transform3D=wearer.rig.get_bone_global_pose(joints[i])
		pose.basis=pose.basis*rests[i]
		mounts[i].transform=pose
		mounts[i].visible=i>=broken

func mark(index:int) -> Vector3:
	return mounts[index].to_global(Vector3(-.1 if index==0 else .1,.027,.21))

var chasing:ShaderMaterial

func dress() -> void:
	chasing=ShaderMaterial.new()
	chasing.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	chasing.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	for piece:MeshInstance3D in wearer.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh:continue
		for sid in piece.mesh.get_surface_count():
			var cloth:=piece.get_active_material(sid) as ShaderMaterial
			if not cloth or not cloth.shader or not cloth.shader.resource_path.ends_with("brocade.gdshader"):continue
			var texture=cloth.get_shader_parameter("needlework")
			var top:bool=texture and texture.resource_path.ends_with("sita-choli-weave.webp")
			cloth.set_shader_parameter("dye",Vector3(.042,.142,.154) if top else Vector3(.419,.108,.048))
			if not top:
				cloth.set_shader_parameter("fold_trim",Vector4(.044,.154,.147,-1.02))
				cloth.set_shader_parameter("sari_weave",3)

func garment(g,label:String) -> MeshInstance3D:
	var part:MeshInstance3D=g.finish(wearer.rig)
	part.name=label
	part.material_override=chasing
	return part

func belt() -> void:
	var g:=FORM.new()
	for i in 26:
		var a:=TAU*i/26.
		var b:=TAU*(i+1)/26.
		var p:=Vector3(.207*sin(a),.071-.024*cos(a),.168*cos(a)+.016)
		var q:=Vector3(.207*sin(b),.071-.024*cos(b),.168*cos(b)+.016)
		g.rod(p,q,.024,.024,BARK,7)
		g.rod(p+Vector3.UP*.018,q+Vector3.UP*.018,.009,.009,BRONZE,6)
		var tip:=p+Vector3(.082*sin(a),-.138-.037*cos(3.*a)-.025*(i%2),.081*cos(a))
		var side:=Vector3(cos(a),0.,-sin(a))*.031
		var ridge:=p.lerp(tip,.46)+Vector3(.026*sin(a),0.,.026*cos(a))
		for hand in [-1.,1.]:
			var edge:Vector3=p.lerp(tip,.59)+side*hand
			g.section(p,p+side*hand,edge,ridge,BARK,SLATE)
			g.section(ridge,edge,tip+side*hand*.06,tip,SLATE,BARK)
			g.rod(edge,tip,.004,.002,BRONZE,5)
		g.rod(p,ridge,.005,.003,BRONZE,5)
		g.oval(ridge,Vector3.ONE*.011,IVORY if i%2 else ENAMEL,5)
	mount(garment(g,"AmberBelt"),"pelvis")
