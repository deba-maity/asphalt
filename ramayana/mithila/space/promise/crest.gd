extends RefCounted
# Repoussé leaf work and gathered silk on a narrow circlet. Built once
# per court and attached to the speaking portrait's bone socket.
const INK=preload("res://mithila/space/promise/diadem.gdshader")
var tool:=SurfaceTool.new()

func point(v:Vector3,n:Vector3,uv:Vector2,channel:float) -> void:
	tool.set_color(Color(channel,.0,.0))
	tool.set_normal(n.normalized())
	tool.set_uv(uv)
	tool.add_vertex(v)

func stitch(first:int,columns:int,rows:int) -> void:
	for j in rows-1:
		for i in columns-1:
			var a:=first+j*columns+i
			for k in [a,a+1,a+columns,a+columns,a+1,a+columns+1]:
				tool.add_index(k)

var count:=0

func setting(center:Vector3,radius:Vector3,tone:float) -> void:
	for j in 7:
		var altitude:=(j-3.)*PI/6.
		for i in 11:
			var meridian:=i*TAU/10.
			var n:=Vector3(cos(altitude)*sin(meridian),sin(altitude),cos(altitude)*cos(meridian))
			point(center+n*radius,n/radius,Vector2(i*.1,j/6.),tone)
	stitch(count,11,7)
	count+=77

func band(base:float,span:float,depth:float,tilt:float,pattern:float,scallop:float) -> void:
	for j in 6:
		var t:=float(j)*.2
		for i in 81:
			var a:=float(i)*TAU/80.
			var rim:=sin(t*PI)*.005
			var rise:=scallop*pow(absf(cos(a*6.)),2.)
			var high:=base+(span+rise)*t+tilt*sin(a)+.012*cos(a)
			var n:=Vector3(sin(a),-.33*cos(PI*t),cos(a))
			point(Vector3((depth+rim)*n.x,high,(depth+.012+rim)*n.z),n,Vector2(i/80.,t),pattern)
	stitch(count,81,6)
	count+=486

func make(paints,second:bool) -> MeshInstance3D:
	var gem:=Vector3(.017,.32,.23) if second else Vector3(.39,.016,.031)
	var fabric:=Vector3(.053,.156,.368) if second else Vector3(.462,.073,.037)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if second:
		setting(Vector3(.0,.193,.0),Vector3(.104,.071,.113),1.)
		for i in 5:
			var tilt:=(.017 if i%2==0 else -.022)*(1.-.18*i)
			band(.116+i*.019,.035,.105+.009*sin(i*.82),tilt,.99,.0)
		band(.096,.033,.111,-.013,.21,.0)
		band(.126,.007,.119,-.013,.0,.0)
	else:
		setting(Vector3(.0,.182,.0),Vector3(.093,.065,.107),.86)
		band(.12,.067,.098,.0,.86,.024)
		band(.116,.043,.103,.0,.25,.0)
		band(.156,.012,.103,.0,.0,.056)
		band(.113,.008,.106,.0,.0,.0)
	for j in range(-10,11):
		var a:=j*TAU/24.
		var n:=Vector3(sin(a),.0,cos(a))
		var base:=Vector3(n.x*.114,.133+.012*n.z,n.z*.126)
		if second:
			base+=Vector3(.006*n.x,-.024-.013*n.x,.006*n.z)
		setting(base,Vector3(.0048,.0054,.0048),.43)
		if j%2==0:
			var up:=base+Vector3.UP*(.024 if second else .046)
			setting(up,Vector3(.011,.016,.011),.0)
			setting(up+n*.004,Vector3(.009,.013,.009),.61)
	for j in 3:
		var jewel:=Vector3(.0,.168,.135)+Vector3.UP*(.033*j)
		setting(jewel,Vector3(.018,.025,.011),.0)
		setting(jewel+Vector3.BACK*.006,Vector3(.014,.021,.008),.61 if j==0 else .43)
	var crown:=MeshInstance3D.new()
	crown.mesh=tool.commit()
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new()
	ink.shader=INK
	ink.set_shader_parameter("velvet",fabric)
	ink.set_shader_parameter("stone",gem)
	paints.finish_portrait(ink)
	crown.material_override=ink
	return crown
