extends RefCounted
# The new cast wear different cut metal, carved horn and bound-leather
# silhouettes. Geometry is fitted in bind space, then follows the joint.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const BRASS:=Color("dda252")
const GOLD:=Color("f4c875")
const SHADE:=Color("401c19")
const BONE:=Color("e9d5a5")
const JADE:=Color("188c86")
const IRON:=Color("667984")
const HIDE:=Color("532c1f")
const RUBY:=Color("bc2730")
var finish:ShaderMaterial
var figure
var role:=""
var ground:Color
var inlay:Color
var metal:Color

func fit(person,id:String,p) -> void:
	figure=person
	role=id
	finish=ShaderMaterial.new()
	finish.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	finish.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	finish.set_shader_parameter("dusk",p.w.view.pigments.sunset)
	for part_name in ["river_lord","river_turban","kekaya","ash_knot","court_knot","ruby_torque","river_beads"]:
		var old:Node=figure.find_child(part_name,true,false)
		if old:old.hide()
	ground={"khara":Color("55221b"),"trishira":Color("153844"),"dushana":Color("53442c"),"viradha":Color("432c1b")}.get(role,HIDE)
	inlay=RUBY if role in ["khara","shurpanakha"] else JADE
	metal=IRON if role in ["trishira","axe"] else BRASS
	if role=="shurpanakha":
		brow()
		return
	if role=="agastya":
		prayer_beads()
		return
	if role=="viradha":ivory()
	else:
		helm()
		cuirass()
		for side in [-1.,1.]:pauldron(side)
		if role=="trishira":triple()

func mount(g,bone_name:String,label:String) -> MeshInstance3D:
	var hook:=BoneAttachment3D.new()
	figure.rig.add_child(hook)
	hook.bone_name=bone_name
	var piece:MeshInstance3D=g.finish(hook)
	piece.transform=figure.rig.get_bone_global_rest(hook.bone_idx).affine_inverse()
	piece.name=label
	piece.material_override=finish
	return piece

func portrait(g,label:String) -> void:
	var piece:MeshInstance3D=g.finish(figure.portrait)
	piece.name=label
	piece.material_override=finish

func arc(g,center:Vector3,rx:float,rz:float,start:float,end:float,r:float,tint:Color,fall:=.0,n:=34) -> void:
	var last:=Vector3.ZERO
	for i in n+1:
		var a:=lerpf(start,end,float(i)/n)
		var p:=center+Vector3(rx*sin(a),fall*cos(a),rz*cos(a))
		if i>0:g.rod(last,p,r,r,tint,6)
		last=p

func gem(g,p:Vector3,r:float,tint:Color) -> void:
	g.oval(p,Vector3(r*.87,r,r*.42),GOLD,5)
	g.oval(p+Vector3.BACK*r*.34,Vector3(r*.64,r*.793,r*.326),tint,6)

func brow() -> void:
	var crest:=FORM.new()
	for i in 3:arc(crest,Vector3(0,.095+i*.006,.004),.102,.116,-2.8,2.8,.0036,BRASS if i!=1 else RUBY,.017)
	for i in range(-8,9):
		var t:=i*.137
		var p:=Vector3(sin(t)*.103,.102+.017*cos(t),.116*cos(t)+.005)
		var end:=p+Vector3(.004*sin(t),.016+.027*exp(-t*t*5.),.004*cos(t))
		crest.rod(p,end,.0068,.0018,GOLD)
		gem(crest,p,.0047,inlay)
	for side in [-1.,1.]:
		for j in 3:
			var p:=Vector3(side*(.101+j*.012),.121+j*.004,.011)
			crest.rod(p,p+Vector3(.018*side,.045+j*.014,-.014),.013,.001,BRASS)
	gem(crest,Vector3(0,.124,.125),.013,RUBY)
	portrait(crest,"PoppyFan")

func prayer_beads() -> void:
	var g:=FORM.new()
	for strand in 2:
		arc(g,Vector3(0,1.445,.002),.159,.16,-PI,PI,.005,HIDE,-.142-.053*strand)
		for j in range(-14,15):
			var a:=j*.116
			var p:=Vector3(.159*sin(a),1.445-(.142+.053*strand)*cos(a),.16*cos(a)+.002)
			g.oval(p,Vector3.ONE*.012,HIDE if j%4 else BRASS,4)
	mount(g,"spine_03","SeedBeads")

func ivory() -> void:
	var scene:PackedScene=load("res://mithila/space/dandaka/dandaka-viradha.glb")
	var dressed:Node3D=scene.instantiate()
	var textile:=ShaderMaterial.new()
	textile.shader=preload("res://mithila/space/dandaka/pelt.gdshader")
	textile.set_shader_parameter("hide",preload("res://mithila/space/art/mango-bark.webp"))
	for piece:MeshInstance3D in dressed.find_children("*","MeshInstance3D"):
		piece.material_override=textile
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.owner=null
		piece.get_parent().remove_child(piece)
		if piece.name=="Mane":
			figure.portrait.add_child(piece)
		else:
			var hook:=BoneAttachment3D.new()
			figure.rig.add_child(hook)
			hook.bone_name={"Pelt":"clavicle_l","Hide":"spine_03","Girdle":"spine_01"}[String(piece.name)]
			hook.add_child(piece)
			piece.transform=figure.rig.get_bone_global_rest(hook.bone_idx).affine_inverse()
	dressed.free()

func helm() -> void:
	var g:=FORM.new()
	var tall:=role=="khara"
	var dim:=1.04 if tall else .94
	g.oval(Vector3(0,.154,.0),Vector3(.121,.119,.136)*dim,ground,17)
	for i in 5:
		arc(g,Vector3(0,.096+.009*i,-.003),.119*dim,.133*dim,-PI,PI,.008,metal if i%2==0 else ground,.023)
	for j in range(-10,11):
		var angle:=j*.199
		var p:=Vector3(.118*dim*sin(angle),.143+.02*cos(angle),.134*dim*cos(angle))
		var t:=1.-absf(j*.09)
		var q:=Vector3(p.x*.78,p.y+.066+.104*t*t*(1. if tall else .47),p.z*.79)
		g.rod(p,q,.014,.004,metal if j%2 else BRASS)
		g.oval(p,Vector3.ONE*.009,inlay if j%3==0 else GOLD,4)
	gem(g,Vector3(.0,.157,.135*dim),.021,inlay)
	for s in [-1.,1.]:
		var temple:=Vector3(.109*s,.135,.025)
		g.rod(temple,temple+Vector3(.012*s,-.122,.024),.033,.023,metal)
		g.oval(temple+Vector3(.006*s,-.036,.018),Vector3(.021,.037,.031),BRASS,7)
		if tall:
			for j in 5:
				var point:=temple+Vector3(.092*s,.103+.021*j,-.077+j*.011)
				g.rod(temple,point,.017,.003,metal if j%2 else GOLD)
	if role=="dushana":
		for i in range(-6,7):
			var z:=i*.019
			g.rod(Vector3(0,.205,z),Vector3(.0,.36-.02*absf(i),z-.08),.021,.004,RUBY)
	portrait(g,"Crest")

func cuirass() -> void:
	var g:=FORM.new()
	for row in 6:
		var base:=1.456-.056*row
		var breadth:=.264-.009*row
		for j in range(-6,7):
			var theta:=j*.221
			var rock:=Vector3(breadth*sin(theta),base-.037*cos(theta),.183*cos(theta))
			var span:=Vector3(.029*cos(theta),0,-.022*sin(theta))
			var heart:=rock+Vector3(.009*sin(theta),-.059,.011*cos(theta))
			var hem:=rock+Vector3(.0,-.073,.003)
			g.section(rock-span,rock+span,heart+span*.73,heart-span*.73,metal.darkened(.37),ground)
			g.section(heart-span*.73,heart+span*.73,hem+span*.09,hem-span*.09,ground,metal)
			g.rod(rock-span,rock+span,.0036,.0036,BRASS,5)
			g.oval(rock+Vector3(.0,-.014,.005),Vector3.ONE*.0044,GOLD,4)
	g.oval(Vector3(.0,1.324,.204),Vector3(.077,.078,.012),metal,12)
	for i in 12:
		var t:=i*PI/6.
		g.rod(Vector3(.0,1.324,.217),Vector3(.069*sin(t),1.324+.069*cos(t),.212),.009,.002,GOLD)
	gem(g,Vector3(.0,1.324,.222),.029,inlay)
	mount(g,"spine_03","ScaledHarness")

func pauldron(s:float) -> void:
	var g:=FORM.new()
	var origin:=Vector3(s*.229,1.442,.0)
	g.oval(origin,Vector3(.129,.092,.171),ground,12)
	for j in 4:
		var y:=.012+j*.018
		arc(g,origin+Vector3(0,y,0),.125-.008*j,.178-.011*j,-PI,PI,.007,BRASS if j%2 else metal)
	for j in 4:
		var p:=origin+Vector3(.079*s,.048,.101-j*.062)
		g.rod(p,p+Vector3(.056*s,.061-.002*j,.0),.019,.001,metal)
	mount(g,"clavicle_l" if s>0 else "clavicle_r","Shell")

func triple() -> void:
	# The outer faces share the central speaker’s expression shapes. Anchor
	# them to the neck rather than the camera, so the crown turns as one.
	for side in [-1.,1.]:
		var head:MeshInstance3D=figure.portrait.duplicate(0)
		figure.portrait.get_parent().add_child(head)
		head.position+=Vector3(side*.231,-.055,-.035)
		head.rotate_y(side*.749)
		head.scale*=.837
		head.name="WatchLeft" if side>0. else "WatchRight"
		figure.set_meta(head.name,head)
