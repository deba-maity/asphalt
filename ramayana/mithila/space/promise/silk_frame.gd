extends RefCounted

const G=preload("res://mithila/space/dandaka/carving.gd")
const COL=preload("res://mithila/space/dandaka/emboss.gdshader")
const FABRIC=preload("res://mithila/space/promise/videha_panel.gdshader")
const ORIGIN:=Vector3(-33.,.0,27.974)
const HOOK:=Vector3(-1.114,1.698,.461)
const NEEDLE_PAD:=Vector3(.565,1.006,-.157)
const IVORY:=Color("fff6ce")
const SHELL:=Color("eecc9c")
const CORAL:=Color("ce5334")
const GREEN:=Color("52703e")
const GOLD:=Color("d69834")
const HONEY:=Color("ffdc86")
const WOOD:=Color("843e21")
const DARK:=Color("4e2319")
const WIRE:=Color("f6ce67")
var shade:=ShaderMaterial.new()
var post:=Node3D.new()
var stitch:=Node3D.new()
var needle:=Node3D.new()
var thread:Array[MeshInstance3D]=[]
var panels:Array[ShaderMaterial]=[]
var rope:Array[Node3D]=[]
var loose:Array[Node3D]=[]
var starts:=PackedVector3Array()
var wind:=.0
var parted:=.0
var air:=.0
var settled:=.0
var floating:=0
var brushed:=false
var brush_gap:=INF
var anchor:=Vector3.ZERO
var drop:=Vector3.ZERO
var tension:=.0
var water:ShaderMaterial

func shade_piece(builder,where:Node3D) -> MeshInstance3D:
	var piece:MeshInstance3D=builder.finish(where)
	piece.material_override=shade
	return piece

static func fabric_mesh() -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 32:
		for i in 48:
			for corner:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var uv:=(Vector2(i,j)+corner)/Vector2(48.,32.)
				surface.set_uv(uv)
				surface.add_vertex(Vector3(uv.x*1.35-1.312,.542+1.744*uv.y,.174))
	surface.generate_normals()
	surface.index()
	return surface.commit()

func make_panel() -> void:
	var fabric:=fabric_mesh()
	for reflected in [false,true]:
		var mat:=ShaderMaterial.new()
		mat.shader=FABRIC
		mat.set_shader_parameter("weave",preload("res://mithila/space/art/mango-bark.webp"))
		mat.set_shader_parameter("reflection",reflected)
		var curtain:=MeshInstance3D.new()
		curtain.mesh=fabric
		curtain.material_override=mat
		curtain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		curtain.extra_cull_margin=17. if reflected else .329
		post.add_child(curtain)
		panels.append(mat)

func stanchions() -> void:
	var g:=G.new()
	for x:float in [-1.421,1.77]:
		var base:=Vector3(x,.0,.18)
		g.rod(base,base+Vector3.UP*.097,.154,.119,DARK,16)
		g.rod(base+Vector3.UP*.097,base+Vector3.UP*2.384,.041,.034,WOOD,16)
		for y:float in [.119,.16,.257,.318,1.795,2.139,2.19,2.298,2.377]:
			var a:=base+Vector3.UP*y
			g.rod(a,a+Vector3.UP*.021,.053,.053,WIRE if y>2.2 else GOLD,16)
		var knob:=base+Vector3.UP*2.41
		g.oval(knob,Vector3(.076,.096,.076),GOLD,14)
		g.rod(knob,knob+Vector3.UP*.166,.05,.002,HONEY,12)
	g.rod(Vector3(-1.548,2.309,.174),Vector3(1.918,2.309,.174),.022,.022,GOLD,14)
	for i in 14:
		var a:=Vector3(-1.31+.104*i,2.317,.18)
		g.rod(a,a+Vector3.DOWN*.064,.01,.01,WIRE,6)
	# Clear the billowing cloth before turning the bracket across its face.
	var bracket:=Vector3(-1.42,1.684,HOOK.z)
	g.rod(Vector3(-1.42,1.684,.181),bracket,.012,.013,GOLD)
	g.rod(bracket,HOOK,.013,.012,GOLD)
	g.rod(HOOK,HOOK+Vector3.UP*.047,.018,.009,HONEY)
	var foot:=NEEDLE_PAD-Vector3.UP*1.006
	g.rod(foot,foot+Vector3.UP*.065,.178,.161,DARK,16)
	g.rod(foot+Vector3.UP*.065,foot+Vector3.UP*.873,.126,.097,WOOD,16)
	for y:float in [.17,.21,.737,.774,.843]:
		var a:=foot+Vector3.UP*y
		var r:=.15-.034*y
		g.rod(a,a+Vector3.UP*.023,r,r,GOLD,16)
	g.rod(foot+Vector3.UP*.87,NEEDLE_PAD-Vector3.UP*.013,.181,.202,WOOD,28)
	g.rod(NEEDLE_PAD-Vector3.UP*.013,NEEDLE_PAD,.202,.201,CORAL,28)
	g.rod(NEEDLE_PAD,NEEDLE_PAD+Vector3.UP*.003,.189,.187,Color("732c2c"),32)
	for i in 2:
		var point:=NEEDLE_PAD+Vector3(.094,.003,-.014+i*.066)
		g.rod(point,point+Vector3.UP*.04,.024,.026,WIRE,14)
		g.rod(point+Vector3.UP*.04,point+Vector3.UP*.046,.031,.031,GOLD,14)
	shade_piece(g,post)
	var steel:=G.new()
	steel.rod(Vector3(.0,-.026,.0),Vector3(.0,.033,.0),.00139,.00023,Color("fff9dc"),9)
	steel.oval(Vector3(.0,-.025,.0),Vector3(.0021,.0038,.0016),GOLD,9)
	stitch.add_child(needle)
	shade_piece(steel,needle)
	var strand:=G.new()
	strand.rod(Vector3.ZERO,Vector3.UP,.00093,.00093,HONEY,6)
	var link:=shade_piece(strand,stitch)
	for i in 15:
		var other:=link if i==0 else link.duplicate() as MeshInstance3D
		if i!=0:stitch.add_child(other)
		thread.append(other)

func jasmine() -> void:
	var bloom:=G.new()
	bloom.oval(Vector3.ZERO,Vector3.ONE*.015,SHELL,6)
	for j in 6:
		var a:=j*TAU/6.
		var p:=Vector3(sin(a),.0,cos(a))*.016
		bloom.oval(p,Vector3(.013,.012,.012),IVORY,6)
	bloom.oval(Vector3.UP*.014,Vector3.ONE*.0057,GOLD,5)
	var first:=shade_piece(bloom,post)
	var greens:=G.new()
	greens.oval(Vector3.ZERO,Vector3(.039,.023,.031),GREEN,7)
	greens.oval(Vector3(.0,.014,.0),Vector3(.037,.016,.024),CORAL,6)
	var leaf:=shade_piece(greens,post)
	for i in 56:
		var part:Node3D
		if i==0:part=leaf
		elif i==1:part=first
		else:
			part=(leaf if i%9==0 else first).duplicate()
			post.add_child(part)
		rope.append(part)
	for i in 15:
		var fleck:=first.duplicate() as MeshInstance3D
		post.add_child(fleck)
		fleck.hide()
		loose.append(fleck)

func make(w) -> void:
	w.district.root.add_child(post)
	water=w.district.water
	post.position=ORIGIN
	post.add_child(stitch)
	shade.shader=COL
	shade.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	make_panel()
	stanchions()
	jasmine()
	stitch.hide()
	cloth(.0,.0,.0,.0)
	garland(HOOK+Vector3.DOWN*.432,.0)

# This point is the shader's last vertex on each row. Hands and the two
# ends of the needle thread follow the same fold even when playback stops.
func edge(row:float) -> Vector3:
	var swing:=1.-smoothstep(.71,1.,row)
	var open:=parted*(.795+.205*swing)
	var ridge:=32.7+.348*sin(4.*row+air*2.55)+.511*row
	var w:=sin(4.18*row-air*3.712+4.01)
	var curl:=(.017+.036*parted)*sin(ridge)+.013*cos(ridge*1.84)
	var z:=.174+swing*(curl+(.013+.094*wind)*w)+.045*parted
	var y:=.542+1.744*row+.034*wind*swing*sin(5.7+air*2.87)+.142*parted*swing
	return Vector3(.038-1.35*open*.687,y,z)

func cloth(t:float,u:float,breeze:float,sewn:float) -> void:
	parted=u
	air=t
	wind=breeze
	for mat:ShaderMaterial in panels:
		mat.set_shader_parameter("parted",parted)
		mat.set_shader_parameter("air",air)
		mat.set_shader_parameter("gust",wind)
		mat.set_shader_parameter("secured",sewn)
	anchor=edge(.331)+Vector3(-.027,.0,.0)

func angle_needle(at:Vector3,dir:Vector3) -> void:
	var r:=dir.normalized()
	var side:=r.cross(Vector3.UP).normalized()
	if side.length_squared()<.5:side=Vector3.RIGHT
	needle.transform=Transform3D(Basis(side,r,side.cross(r).normalized()),at)
	drop=at-r*.025
	var v:=drop-anchor
	tension=smoothstep(.071,.303,v.length())
	var p:=anchor
	for j in thread.size():
		var u:float=(j+1.)/thread.size()
		var to:=anchor+v*u+Vector3.DOWN*(.009+.119*(1.-tension))*sin(PI*u)
		var y:=to-p
		if y.length()<.00001:y=Vector3.UP*.00001
		var x:=Vector3.FORWARD.cross(y.normalized()).normalized()
		if x.length_squared()<.6:x=Vector3.RIGHT
		thread[j].transform=Transform3D(Basis(x,y,x.cross(y).normalized()),p)
		p=to

func garland(from:Vector3,t:float) -> void:
	var apex:=Vector3(-.692,2.282,.225)
	for j in rope.size():
		var u:=float(j)/(rope.size()-1.)
		var d:=sin(PI*u)
		var point:=from.lerp(apex,u)+Vector3(.031*sin(t*2.71+u),-.471,.092+.018*sin(2.81*t+u))*d
		# Keep both attachments fixed while the individual buds flutter.
		point.z+=.017*cos(j*1.98)*smoothstep(.0,.093,u)*(1.-smoothstep(.861,1.,u))
		if parted>.27:
			var fold:=edge(.521)
			var lift:=smoothstep(.32,.748,parted)*(1.-smoothstep(.85,.989,parted))
			var snag:=lift*exp(-48.*(u-.491)*(u-.491))
			point+=(fold-Vector3(-.912,1.514,.421))*snag
			if j==27 and lift>.999:brush_gap=minf(brush_gap,point.distance_to(fold))
		rope[j].position=point
		rope[j].rotation=Vector3(t*.32,j*.72+wind*.78,j*.34)

func petals(since:float) -> void:
	if since<.0 and not brushed:return
	if since<.0:
		for b in loose:b.hide()
		brushed=false
		starts.clear()
		return
	if not brushed:
		brushed=true
		for j in loose.size():
			starts.append(rope[10+j].position)
			loose[j].show()
	floating=0
	for j in loose.size():
		var age:=maxf(.0,since-.021*j)
		var start:=starts[j]
		var side:=.46+cos(j*3.816)*.42
		var speed:=1.415+.659*absf(sin(1.42*j)) if j%2 else .265+.152*absf(sin(1.42*j))
		var t:=minf(age,1.137)
		var p:=start+Vector3(side*t+.11*sin(t*4.47),-.297*t-1.16*t*t,speed*t)
		var wet:=p.z>1.435
		var h:=.18 if wet else .034 if p.z<1.04 else .441
		if p.y<h:
			var rest:=maxf(.0,age-.94)
			p.y=h
			if wet:
				p.y+=.009*sin(4.67*age+3.2*j)
				p.z+=.112*rest
				p.x+=.054*rest
				floating+=1
		loose[j].position=p
		loose[j].rotation=Vector3(t*4.25,j*1.3+age*.77,t*2.87)
		loose[j].scale=Vector3.ONE*(.59+.262*absf(sin(1.96*j)))
