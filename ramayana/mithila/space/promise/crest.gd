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

func gathered_silk(second:bool) -> void:
	# The cap rises through the arches and twists as the cloth gathers
	# beneath the small brass knot. The older prince wears a higher wrap.
	var radius:=Vector3(.104,.077,.113) if second else Vector3(.098,.069,.109)
	var origin:=Vector3(.0,.193,.0) if second else Vector3(.0,.181,.0)
	for j in 14:
		var t:=j/13.
		var angle:=lerpf(-.44,PI*.5-.002,t)
		var ca:=cos(angle)
		var sa:=sin(angle)
		for i in 97:
			var phi:=i*TAU/96.
			var radial:=Vector3(sin(phi),.0,cos(phi))
			var arc:=Vector3(cos(phi),.0,-sin(phi))
			var twist:=16.*phi+2.14*t+.25*cos(phi*3.+t)
			var fold:=.77*cos(twist)+.23*cos(2.*twist)
			var roll:=.77*sin(twist)+.46*sin(2.*twist)
			var dome:=radial*ca+Vector3.UP*sa
			var p:=origin+dome*radius+dome*(.0037*ca*fold)
			p.z-=.012*t*t
			p.y-=.004*smoothstep(.89,1.,t)
			var normal:=(dome/radius).normalized()+arc*(.559*roll)
			point(p,normal,Vector2(i/96.,t),1.)
	stitch(count,97,14)
	count+=97*14
	var knot:=origin+Vector3(.0,radius.y-.002,-.012)
	setting(knot,Vector3(.014,.006,.014),.0)
	setting(knot+Vector3.UP*.003,Vector3(.009,.006,.009),.61)

# Each cabochon has its own sloping gold rim. Build only the dome seen
# above the metal, keeping the same mesh budget as the old round beads.
func cabochon(at:Vector3,out:Vector3,size:Vector3,pearl:=false) -> void:
	var across:=Vector3.UP.cross(out)
	var sides:=7 if pearl else 11
	var channel:=.43 if pearl else .61
	var rings:=[Vector3(.87,-1.,-.55),Vector3(1.,.03,.31),Vector3(.86,.48,.82),Vector3(.68,.27,.94),
		Vector3(.75,.23,.36),Vector3(.62,.74,.68),Vector3(.37,.94,.93)]
	for j in rings.size():
		var row:Vector3=rings[j]
		for i in sides+1:
			var phi:=TAU*i/sides
			var radial:=(across*cos(phi)/size.x+Vector3.UP*sin(phi)/size.y).normalized()
			var edge:=across*size.x*cos(phi)+Vector3.UP*size.y*sin(phi)
			var p:=at+edge*row.x+out*row.y*size.z
			var n:=radial*sqrt(1.-row.z*row.z)+out*row.z
			point(p,n,Vector2(float(i)/sides,j/6.),.0 if j<4 else channel)
	var step:=sides+1
	stitch(count,step,4)
	stitch(count+step*4,step,3)
	count+=step*7
	point(at+out*size.z,out,Vector2(.5,1.),channel)
	for i in sides:
		tool.add_index(count-step+i)
		tool.add_index(count-step+i+1)
		tool.add_index(count)
	count+=1

func petal(a:Vector3,b:Vector3,out:Vector3,width:float) -> void:
	# A ridge along the fold catches the light as he bends over the bow.
	var aim:=(b-a).normalized()
	var across:=aim.cross(out).normalized()
	var face:=across.cross(aim)
	for j in 7:
		var t:=j/6.
		var arch:=sin(PI*t)
		var breadth:=width*(.076+.924*arch)*(.79+.42*t)
		for i in 5:
			var u:=(i-2.)*.5
			var p:=a.lerp(b,t)+across*u*breadth+out*arch*.0044*(1.-u*u)
			var n:=face+across*.99*u-aim*.29*cos(PI*t)
			point(p,n,Vector2(u*.5+.5,t),.0)
	stitch(count,5,7)
	count+=35

func lotus_band(second:bool) -> void:
	var radius:=.117 if second else .109
	for i in 24:
		var angle:=i*TAU/24.
		var out:=Vector3(sin(angle),.0,cos(angle))
		var across:=Vector3.UP.cross(out)
		var low:=(.11-.013*out.x if second else .13)+.012*out.z
		var bead:=Vector3(radius*out.x,low,(radius+.012)*out.z)
		cabochon(bead,out,Vector3(.0051,.0054,.0043),true)
		if i%2:continue
		# The taller wrap has a lower comb with broad leaves. A single
		# larger spray sits over the brow, in front of the velvet folds.
		var centre:=bead+Vector3.UP*(.033 if second else .052)
		if second:centre+=out*.003
		if i==0:centre+=Vector3.UP*.007+out*.003
		var stem:=centre-Vector3.UP*.022-out*.005
		var reach:=.015 if second else .026
		if i==0:reach+=.016
		petal(stem,centre+Vector3.UP*reach-out*.002,out,.012)
		for sign_x:float in [-1.,1.]:
			var tip:=centre+across*sign_x*(.024 if second else .019)
			tip+=Vector3.UP*(.008 if second else .014)-out*.003
			petal(stem,tip,out,.008)
			if i==0:
				var peak:=tip+Vector3.UP*.014-across*sign_x*.006
				petal(stem,peak,out,.006)
				cabochon(peak,out,Vector3(.0047,.0053,.004),true)
		var size:=Vector3(.014,.019,.011) if i==0 else Vector3(.009,.012,.007)
		cabochon(centre+out*.003,out,size)

func plain_band(second:bool) -> void:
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

func make(paints,second:bool,prince:=false) -> MeshInstance3D:
	var gem:=Vector3(.017,.32,.23) if second else Vector3(.39,.016,.031)
	var fabric:=Vector3(.053,.156,.368) if second else Vector3(.462,.073,.037)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if prince:
		gathered_silk(second)
		gem=Vector3(.038,.233,.176) if second else Vector3(.339,.031,.047)
		fabric=Vector3(.071,.137,.237) if second else Vector3(.261,.058,.047)
	if second:
		if not prince:setting(Vector3(.0,.193,.0),Vector3(.104,.071,.113),1.)
		for i in 5:
			var tilt:=(.017 if i%2==0 else -.022)*(1.-.18*i)
			band(.116+i*.019,.035,.105+.009*sin(i*.82),tilt,.99,.0)
		band(.096,.033,.111,-.013,.21,.0)
		band(.126,.007,.119,-.013,.0,.0)
	else:
		if not prince:setting(Vector3(.0,.182,.0),Vector3(.093,.065,.107),.86)
		band(.12,.067,.098,.0,.86,.024)
		band(.116,.043,.103,.0,.25,.0)
		if prince:band(.156,.012,.103,.0,.21,.037)
		else:band(.156,.012,.103,.0,.0,.056)
		band(.113,.008,.106,.0,.0,.0)
	if prince:lotus_band(second)
	else:plain_band(second)
	var crown:=MeshInstance3D.new()
	crown.mesh=tool.commit()
	crown.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink:=ShaderMaterial.new()
	ink.shader=INK
	ink.set_shader_parameter("burnished",prince)
	ink.set_shader_parameter("velvet",fabric)
	ink.set_shader_parameter("stone",gem)
	paints.finish_portrait(ink)
	crown.material_override=ink
	return crown
