extends RefCounted
# Everything in a room stays on the room's one surface. There are no
# per-lamp light nodes or per-window materials in the siege scenes.
const U:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const METAL:=Color("be7739")
const BEAD:=Color("f6ca72")
const EBONY:=Color("281e30")
const COPPER:=Color("854630")
const COAL:=Color(1.,.18,.04,.1)
const FIRE:=Color(1.,.93,.47,.1)
enum Place { COURT, GATE, CANVAS, CRAG, SETU, SAL, REED }

static func finish(g,parent:Node3D,place:Place,at:=Vector3.ZERO,coronation:=false) -> MeshInstance3D:
	var mesh:MeshInstance3D=g.finish(parent,at)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/borrowed/lanka_surfaces.gdshader")
	ink.set_shader_parameter("stone_map",preload("res://mithila/space/art/earth.webp"))
	ink.set_shader_parameter("wood_map",preload("res://mithila/space/art/mango-bark.webp"))
	ink.set_shader_parameter("carving",preload("res://mithila/space/art/palace-relief.webp"))
	ink.set_shader_parameter("place",place)
	ink.set_shader_parameter("coronation",coronation)
	mesh.material_override=ink
	return mesh

static func lotus(g,p:Vector3,r:float,petals:int) -> void:
	# Raised, folded petals set into a dark recess.
	g.rod(p,p+Z*r*.11,r,r*.96,METAL,petals*2)
	g.rod(p+Z*r*.11,p+Z*r*.13,r*.96,.0,EBONY,petals*2)
	for i in petals:
		var theta:=TAU*i/petals
		var radial:=Vector3(cos(theta),sin(theta),.0)
		var side:=radial.cross(Z)*r*.21
		var a:=p+Z*r*.261
		var b:=p+(radial*.42+Z*.281)*r
		var c:=p+(radial*.91+Z*.126)*r
		for edge:Vector3 in [b+side,b-side]:
			g.section(a,edge,c,b+Z*r*.167,COPPER,BEAD if edge.y>b.y else METAL)
	g.rod(p+Z*r*.24,p+Z*r*.46,r*.231,r*.018,BEAD,10)

static func flame(g,p:Vector3,r:float) -> void:
	g.rod(p-U*r*.872,p-U*r*.31,r*.31,r*1.34,METAL,10)
	g.rod(p-U*r*.33,p-U*r*.219,r*1.38,r*1.32,BEAD,10)
	g.rod(p-U*r*.223,p-U*r*.211,r*1.332,.0,COAL,10)
	for i in 5:
		var q:=p+Vector3(.65*cos(4.*i),-.217,.65*sin(4.*i))*r
		g.rod(q,q+Vector3(.18*cos(i),.92+.437*cos(i*2.45),.0)*r,.39*r,.007,COAL,5)
	g.rod(p-U*r*.23,p+U*r*1.711,r*.766,.004,FIRE,7)

static func pillar(g,p:Vector3) -> void:
	for y:float in [.054,.19,.674,1.104,5.26,6.79,7.396]:
		var r:=.8 if y<.24 else .817 if y>7. else .622 if y<1.17 else .515
		g.rod(p+U*y,p+U*(y+.09),r,r-.033,EBONY,16)
		g.rod(p+U*(y+.084),p+U*(y+.116),r,r+.025,BEAD,16)
	for i in 14:
		var radial:=Vector3(cos(TAU*i/14.),.0,sin(TAU*i/14.))
		var foot:=p+U*1.272+radial*.477
		var tip:=p+U*6.927+radial*.36
		g.rod(foot,tip,.049,.037,METAL if i%2==0 else COPPER,5)
		g.rod(foot,foot+U*.497,.086,.004,BEAD,5)
		g.rod(tip+U*.357+radial*.26,tip-U*.857,.21,.005,METAL,5)
		g.rod(p+radial*.685+U*.256,p+radial*.566+U*.808,.109,.015,COPPER,5)
	g.rod(p+U*1.16,p+Vector3(.0,1.413,.66),.112,.087,METAL,7)
	flame(g,p+Vector3(.0,1.66,.66),.192)

static func bay(g,p:Vector3,sign_x:float,coronation:bool) -> void:
	# The punched screen sits between a lit reveal and the arcade.
	var inside:=-X*sign_x
	var rear:=p-inside*2.756
	var pane:=Color(.287,.495,.693,.31) if not coronation else Color(.934,.789,.55,.31)
	var wing:=Z*1.556
	var base:=rear+U*1.464
	g.section(base-wing,base+wing,base+wing+U*4.01,base-wing+U*4.01,pane.darkened(.78),pane)
	for side:float in [-1.,1.]:
		var edge:=base+wing*side+inside*.087
		g.rod(edge-U*.963,edge+U*4.279,.19,.156,METAL,8)
		g.rod(edge+U*3.286,base+U*4.738+inside*.086,.226,.239,COPPER,8)
		g.rod(edge+U*3.107,base+U*4.541+inside*.086,.051,.051,BEAD,6)
	for h:float in [.63,1.31,1.443,5.551,6.46]:
		var sill:=rear+U*h+inside*.071
		g.rod(sill-Z*2.37,sill+Z*2.37,.113,.113,METAL if h!=5.551 else EBONY,6)
	for i in range(-4,5):
		var line:=base+Z*(i*.354)+inside*.037
		g.rod(line,line+U*4.,.038,.037,EBONY,4)
	for i in 9:
		var row:=base+U*(i*.425)+inside*.072
		var arm:=Z*1.56
		g.section(row-arm,row+arm+U*.304,row+arm+U*.38,row-arm+U*.076,EBONY,COPPER)
		g.section(row+arm,row-arm+U*.304,row-arm+U*.38,row+arm+U*.076,EBONY,COPPER)
	var cloth:=Color("176463") if coronation else Color("991d34")
	var last:=Vector3.ZERO
	var hem:=Vector3.ZERO
	for i in 21:
		var u:=i*.05
		var pleat:=.096*sin(i*2.215)
		var bow:=sin(PI*u)
		var a:=p+Z*(u-.5)*4.74+inside*(.03+.37*bow+pleat)+U*7.51
		var b:=a-U*(.661+1.312*bow+.11*absf(pleat))
		if i>0:
			g.section(last,a,b,hem,cloth.darkened(.42),cloth.darkened(.17+.16*cos(i*2.215)))
			g.rod(hem,b,.051,.051,BEAD,5)
			if i%3==1:g.rod(b,b-U*.31,.061,.013,METAL,5)
		last=a
		hem=b

static func dais(g,coronation:bool) -> void:
	for s:float in [-1.,1.]:
		var stand:=Vector3(2.73*s,.724,-21.11)
		g.rod(stand,stand+U*.29,.399,.177,EBONY,10)
		g.rod(stand+U*.22,stand+U*1.473,.161,.075,METAL,10)
		for h:float in [.279,.53,1.19,1.281]:
			g.rod(stand+U*h,stand+U*(h+.059),.212,.18,BEAD,10)
		flame(g,stand+U*1.656,.32)
		for i in 4:
			var wall:=Vector3(s*(1.55+1.876*i),.0,-24.79)
			lotus(g,wall+U*4.396,.668,10)
			for k:float in [-1.,1.]:
				var line:=wall+X*k*.74
				g.rod(line,line+U*7.16,.032,.031,METAL,6)
				g.rod(line+U*6.12,wall+U*6.97,.048,.036,BEAD,5)
				g.rod(line+U*2.921,wall+U*2.21,.035,.031,METAL,5)
			for h:float in [1.671,5.481,5.813]:
				lotus(g,wall+U*h,.115,6)
		for j in 4:
			var start:=Vector3(s*(4.-.33*j),.145+.181*j,-18.48-.337*j)
			g.rod(start,start-X*2.*start.x,.028,.028,BEAD,6)
		var cloth:=Color("118481") if coronation else Color("982432")
		for j in 12:
			var a:=Vector3(.27*s,7.661,-24.17)
			var b:=Vector3(s*(2.18+.314*j),6.571-.62*sin(j*.29),-24.13+.063*sin(j*1.72))
			var c:=Vector3(s*(2.494+.314*j),6.571-.62*sin((j+1)*.29),-24.13+.063*sin((j+1)*1.72))
			g.section(a,b,c,a,cloth.darkened(.21),cloth.darkened(.1+.1*cos(j*1.79)))
			g.rod(b,c,.042,.042,BEAD,5)
	lotus(g,Vector3(.0,6.278,-23.98),.958,14)
