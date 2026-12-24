extends RefCounted
# The new cast wear different cut metal, carved horn and bound-leather
# silhouettes. Geometry is fitted in bind space, then follows the joint.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const FITTINGS=preload("res://mithila/space/kosala/atelier.gd")
const COURSES:="res://mithila/space/dandaka/dandaka-captains.glb"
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
	ground={"khara":Color("531927"),"trishira":Color("153844"),"dushana":Color("1c4039"),"viradha":Color("432c1b"),"axe":Color("342926")}.get(role,HIDE)
	inlay=RUBY if role in ["khara","shurpanakha","axe"] else JADE
	metal={"trishira":Color("6c8e9c"),"axe":IRON,"dushana":Color("a86339"),"viradha":HIDE,"khara":Color("d09243")}.get(role,BRASS)
	if role=="shurpanakha":return
	if role=="agastya":
		prayer_beads()
		return
	var kit:=FITTINGS.new()
	kit.prepare(figure,p)
	kit.cover(["MalaThread","Rudraksha","Diadem"])
	if role=="viradha":
		ivory()
		kit.head("Giant",COURSES)
	elif role in ["khara","trishira","dushana"]:
		kit.cloth.set_shader_parameter("hammering",load("res://mithila/space/dandaka/dandaka-alloy.webp"))
		kit.cloth.set_shader_parameter("embossed",true)
		var title:=role.capitalize()
		kit.head(title+"Crown",COURSES)
		kit.joint(title+"Breastplate","spine_03",COURSES)
		kit.joint(title+"Left","clavicle_l",COURSES)
		kit.joint(title+"Right","clavicle_r",COURSES)
		kit.drape(title+"Mantle",COURSES)
		if role=="trishira":triple()
		fauld()
	else:
		helm()
		cuirass()
		for side in [-1.,1.]:pauldron(side)
		fauld()
	for side in [-1.,1.]:
		bracer(side)
		gaiter(side)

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
	# Foot soldiers share the coat of scales. The axe bears a wide,
	# beaten iron cap and the trident a higher three-ribbed crest.
	var g:=FORM.new()
	var broad:=role=="axe"
	var width:=.119 if broad else .114
	var top:=.104 if broad else .135
	g.oval(Vector3(0,.143,-.009),Vector3(width,top,.137),ground,17)
	for i in 3:
		arc(g,Vector3(0,.095+.011*i,-.003),width+.004,.134,-PI,PI,.007,metal if i!=1 else ground,.023)
	for j in range(-5,6):
		var angle:=j*.336
		var last:=Vector3(width*sin(angle),.126+.019*cos(angle),.135*cos(angle)-.004)
		for k in range(1,10):
			var arc_angle:=k*.171
			var p:=Vector3((width+.006)*sin(angle)*cos(arc_angle),.148+(top+.005)*sin(arc_angle),.142*cos(angle)*cos(arc_angle)-.009)
			g.rod(last,p,.0048,.0046,metal,6)
			last=p
	for s in [-1.,1.]:
		var temple:=Vector3(.107*s,.135,.025)
		cheek(g,s,temple)
		g.rod(temple,temple+Vector3(.012*s,-.122,.024),.033,.021,metal)
		g.oval(temple+Vector3(.006*s,-.036,.018),Vector3(.021,.037,.031),metal,7)
	if broad:
		arc(g,Vector3(0,.119,-.002),.138,.146,-1.58,1.58,.009,IRON,.018)
		for j in range(-8,8):
			var a:=.19*j
			var b:=a+.191
			var p:=Vector3(.138*sin(a),.119+.018*cos(a),.146*cos(a)-.002)
			var q:=Vector3(.138*sin(b),.119+.018*cos(b),.146*cos(b)-.002)
			g.section(p,q,q*.81+Vector3.UP*.059,p*.81+Vector3.UP*.059,IRON,ground)
	else:
		for j in range(-1,2):
			var x:=.038*j
			var high:=.307-.039*absf(j)
			var p:=Vector3(x,.14,.132-.006*absf(j))
			var q:=Vector3(x,high,-.061)
			var elbow:=Vector3(x,high-.019,.106)
			g.section(p,elbow,q,Vector3(x,.209,-.088),metal,ground)
			g.rod(p,elbow,.009,.007,metal)
			g.rod(elbow,q,.007,.002,metal)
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
	badge(g)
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

# Fitted plates on either side of the face leave the mouth, eyes and
# the line of the nose free. Keep the swallow-tail stamp on both sides.
func cheek(g,side:float,temple:Vector3) -> void:
	var a:=temple+Vector3(side*.015,-.014,.043)
	var b:=temple+Vector3(side*.032,-.043,-.018)
	var c:=Vector3(side*.124,-.007,.041)
	var d:=Vector3(side*.073,-.038,.092)
	var e:=Vector3(side*.095,.053,.101)
	var hub:=Vector3(side*.121,.044,.077)
	var edge:=[a,b,c,d,e,a]
	for i in 5:
		var p:Vector3=edge[i]
		var q:Vector3=edge[i+1]
		g.section(p,q,hub.lerp(q,.026),hub.lerp(p,.026),ground,metal.darkened(.16))
		g.rod(p,q,.0022,.0017,BRASS,5)
	g.rod(a,hub,.003,.005,GOLD,5)
	g.rod(hub,d,.005,.001,GOLD,5)
	var center:=temple+Vector3(.036*side,-.036,.018)
	g.oval(center,Vector3(.009,.026,.023),GOLD,6)
	g.oval(center+Vector3(.005*side,0.,0.),Vector3(.01,.018,.015),inlay,6)
	for i in 9:
		var t:=TAU*i/9.
		g.oval(center+Vector3(.009*side,.022*sin(t),.02*cos(t)),Vector3.ONE*.0029,BRASS,4)

func bracer(side:float) -> void:
	var g:=FORM.new()
	var wild:=role=="viradha"
	var edging:=BONE.darkened(.13) if wild else BRASS
	var a:=Vector3(.544*side,1.445,-.015)
	var b:=Vector3(.688*side,1.445,-.011)
	g.rod(a,b,.064,.046,ground,15)
	for j in 5:
		var f:=j*.241
		var r:=lerpf(.064,.046,f)
		var edge:=j==0 or j==4
		var clr:=edging if edge else HIDE if wild else metal.darkened(.31)
		g.rod(a.lerp(b,f),a.lerp(b,f+.051),r+.0055,r+.004,clr,13)
	var p:=a.lerp(b,.41)+Vector3(0.,.0,.063)
	if wild:
		for i in 3:
			var peg:=p+Vector3(side*.035*(i-1),.032,.0)
			g.rod(peg,peg+Vector3(-side*.042,.041,.009),.011,.001,BONE,6)
	else:
		g.oval(p,Vector3(.061,.038,.009),metal,7)
		gem(g,p+Vector3(0.,0.,.008),.018,inlay)
		for sign_x in [-1.,1.]:
			g.rod(p+Vector3(sign_x*.013,0.,.011),p+Vector3(sign_x*.057,0.,.007),.006,.001,GOLD,5)
	mount(g,"lowerarm_l" if side>0 else "lowerarm_r","ForearmGuard")

# Bound leather follows the calf, the flat shield sits over its leading
# edge. Viradha wears knotted strips and teeth in place of the shin plate.
func gaiter(side:float) -> void:
	var g:=FORM.new()
	var a:=Vector3(.182*side,.185,-.051)
	var b:=Vector3(.175*side,.465,-.022)
	var wild:=role=="viradha"
	g.rod(a,b,.049,.078,ground,14)
	for i in 6:
		var f:=float(i)*.189
		var r:=lerpf(.049,.078,f)+.005
		var edge:=i==0 or i==5
		var trim:=BRASS if edge else HIDE
		if wild:trim=Color("997049") if i%2 else HIDE
		g.rod(a.lerp(b,f),a.lerp(b,f+.054),r,r+.001,trim,12)
		if i%2==0:g.oval(a.lerp(b,f)+Vector3(side*r,.005,.0),Vector3.ONE*.01,BONE if wild else GOLD,4)
	if not wild:
		var peak:=b+Vector3(.0,.041,.093)
		var toe:=a+Vector3(.0,-.013,.064)
		for j in [-1.,1.]:
			var outer:=b+Vector3(.069*j,-.017,.053)
			var ankle:=a+Vector3(.038*j,.021,.048)
			g.section(outer,peak,toe,ankle,metal,ground)
			g.rod(outer,peak,.004,.006,GOLD,6)
			g.rod(outer,ankle,.004,.003,metal,6)
		g.rod(peak,toe,.009,.004,BRASS,6)
		gem(g,peak.lerp(toe,.179)+Vector3.BACK*.007,.024,inlay)
	mount(g,"calf_l" if side>0 else "calf_r","BoundGaiter")

# Articulated skirt just below the cuirass. The front falls to a long
# central point on Khara and to paired, shorter points on the captains.
func fauld() -> void:
	var g:=FORM.new()
	for i in 3:
		arc(g,Vector3(.0,1.087+.019*i,.0),.239,.192,-PI,PI,.013,metal if i!=1 else ground,-.028)
	for i in range(-7,8):
		var a:=.213*i
		var axis:=Vector3(sin(a),0.,cos(a))
		var tangent:=Vector3(cos(a),0.,-sin(a))
		var start:=Vector3(.237*sin(a),1.069-.025*cos(a),.189*cos(a))
		var drop:=.133+.032*cos(2.*a)
		if role=="khara":drop+=.102*exp(-a*a*14.)
		elif abs(i)==1:drop+=.048
		var plate:=start+axis*.04+Vector3.DOWN*drop
		var tip:=plate+Vector3.DOWN*(.027+.014*cos(a))
		var left:=plate-tangent*.027
		var right:=plate+tangent*.027
		g.section(start-tangent*.025,start+tangent*.025,right,left,ground,ground.lightened(.098))
		g.section(left,right,tip+tangent*.002,tip-tangent*.002,ground,metal)
		g.rod(left,tip,.003,.003,metal,5)
		g.rod(tip,right,.003,.003,metal,5)
		g.rod(start,plate,.003,.002,metal,5)
		g.oval(plate+axis*.003,Vector3.ONE*.006,GOLD,4)
	gem(g,Vector3(.0,1.07,.211),.036,inlay)
	mount(g,"spine_01","HipPlates")

func badge(g) -> void:
	# Repeat each weapon on the small, pressed boss at the sternum.
	var centre:=Vector3(.0,1.324,.201)
	g.oval(centre,Vector3(.069,.068,.013),metal,12)
	var p:=centre+Vector3.BACK*.012
	g.oval(p,Vector3(.055,.053,.008),ground,9)
	p.z+=.008
	if role=="axe":
		var rise:=Vector3(.029,.034,.0)
		var cut:=Vector3(.021,-.019,.0)
		g.rod(p-rise,p+rise,.004,.006,IRON,6)
		for side in [-1.,1.]:
			var base:=p+rise*.41
			var tip:Vector3=base+cut*side
			g.section(base-rise*.212,base+rise*.234,tip+rise*.242,tip-rise*.502,metal,IRON)
	else:
		g.rod(p+Vector3.DOWN*.043,p+Vector3.UP*.043,.004,.003,BRASS,6)
		for s in [-1.,1.]:
			var tip:=p+Vector3(s*.027,.009,.0)
			g.rod(p+Vector3.DOWN*.008,tip,.003,.005,BRASS,5)
			g.rod(tip,tip+Vector3.UP*.022,.005,.001,BRASS,5)
