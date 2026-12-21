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
	ground={"khara":Color("531927"),"trishira":Color("153844"),"dushana":Color("1c4039"),"viradha":Color("432c1b"),"axe":Color("342926")}.get(role,HIDE)
	inlay=RUBY if role in ["khara","shurpanakha","axe"] else JADE
	metal={"trishira":Color("6c8e9c"),"axe":IRON,"dushana":Color("a86339"),"viradha":HIDE,"khara":Color("d09243")}.get(role,BRASS)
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
		cheek(g,s,temple)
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
	var centre:=Vector3(.0,1.324,.205)
	g.oval(centre,Vector3(.077,.078,.012),metal,12)
	var face:=centre+Vector3.BACK*.013
	var captain:=role in ["khara","trishira","dushana"]
	if captain:
		g.oval(face,Vector3(.067,.067,.008),ground,10)
		face+=Vector3.BACK*.008
		# Link the boss with each shoulder. The low row follows the top
		# of the scales, the upper one picks up the edge of the collar.
		for side in [-1.,1.]:
			var last:=Vector3(.0,1.397,.198)
			for j in range(1,14):
				var f:=j/13.
				var p:=Vector3(side*.206*f,1.397+.081*f*f,.198-.084*f*f)
				g.rod(last,p,.008,.008,metal,6)
				var drop:=Vector3(.0,-.021,.002)
				g.rod(last+drop,p+drop,.003,.003,BRASS,5)
				g.rod(last,p+drop,.0027,.0027,metal,5)
				if j%2==0:g.oval(p,Vector3.ONE*.009,inlay if j%4 else GOLD,5)
				last=p
	if role=="dushana":
		# Raked blades echo the axe that Dushana carries from the chariot.
		for s in [-1.,1.]:
			var a:=Vector3(.046*s,.043,.0)
			var t:=Vector3(.043*s,-.046,.0)
			g.rod(face-a,face+a,.005,.007,BRASS,6)
			var neck:=face+a*.76
			var cut:=neck+t*.57
			g.section(neck-a*.18,neck+a*.146,cut+a*.329,cut-a*.432,IRON,BONE)
			g.rod(cut+a*.329,cut-a*.432,.002,.003,GOLD,5)
	elif role=="trishira":
		for j in 3:
			var a:=TAU*j/3.
			var p:=face+Vector3(.042*sin(a),.042*cos(a),.001)
			gem(g,p,.018,JADE)
			for side in [-1.,1.]:
				var border:Vector3=p+Vector3(.02*cos(a)*side,-.02*sin(a)*side,.0)
				g.rod(face,border,.003,.002,IRON,5)
	else:
		for i in 12:
			var t:=i*PI/6.
			var r:=.062 if i%2 else .084
			g.rod(face,face+Vector3(r*sin(t),r*cos(t),-.003),.011,.002,GOLD,6)
	gem(g,face+Vector3.BACK*.008,.028 if role=="khara" else .021,inlay)
