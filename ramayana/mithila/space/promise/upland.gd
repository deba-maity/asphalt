extends RefCounted
# Templates for the tree line beyond the walkable hills. Each stem, root
# and leaf spray is in local 3D space. Reuse the same cutouts and breeze as
# the trees along the path. The crowns keep their profile when seen from
# a mountain, the river and the air.
const TAG:=7./255.
const FIR:=16
const GNEISS:=24
const SLATE:=32
const PALM:=40
static var species:Dictionary={}
var points:=PackedVector3Array()
var colours:=PackedColorArray()
var indices:=PackedInt32Array()
var uv:=PackedVector2Array()

func branch(a:Vector3,b:Vector3,r:float,t:float,bark:Color,sides:int) -> void:
	var start:=points.size()
	var axis:=(b-a).normalized()
	var cross_dir:=Vector3(.743,.0,.539)
	if absf(axis.dot(cross_dir))>.84:cross_dir=Vector3.UP
	var side:=axis.cross(cross_dir).normalized()
	for j in sides:
		var edge:=side.rotated(axis,TAU*j/sides)
		points.append(a+edge*r)
		points.append(b+edge*t)
		colours.append(Color(bark*.69,1./255.))
		colours.append(Color(bark,1./255.))
		var i:=start+2*j
		var k:=start+2*((j+1)%sides)
		indices.append_array(PackedInt32Array([i,k,i+1,k,k+1,i+1]))
	uv.resize(points.size())

# A broad fan is rooted in a solid branch. Tip-to-tip variation and the
# incline of its neighbours keep it visible in both horizontal and
# oblique views. The UVs include a gutter within the 4x4 spray atlas.
func leaves(a:Vector3,b:Vector3,half:Vector3,colour:Color,cell:int) -> void:
	var start:=points.size()
	var origin:=Vector2(float(cell%4),floorf(cell*.25))
	for corner:Vector2 in [Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.RIGHT]:
		var tip:=1.-corner.y
		points.append(a.lerp(b,tip)+half*(corner.x*2.-1.)*(.61+.39*tip))
		uv.append((origin+corner*.964+Vector2.ONE*.018)*.25)
		colours.append(Color(colour*(.57+.43*tip),TAG))
	indices.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))

func bush(seed:float,quality:int) -> void:
	var count:=7 if quality==0 else 11
	var phase:=2.186*seed
	for j in count:
		var a:=j*2.397+phase
		var ray:=Vector3(cos(a),.0,sin(a))
		var offset:=Vector3.RIGHT*.337*sin(1.477*a+seed)
		var foot:=offset+ray*.157-Vector3.UP*.143
		var tip:=offset+ray*(.427+.268*sin(3.*a))+Vector3.UP*(.617+.393*cos(.733*a))
		var tint:=Color("526c38").lerp(Color("93a267"),.511+.436*cos(a*1.841))
		leaves(foot,tip,ray.cross(Vector3.UP)*.573,tint,14 if j%4<2 else (1 if j%4==3 else 15))

func cluster(base:Vector3,radius:float,seed:float,crown:Color,cell:int,quality:int) -> void:
	var fans:=5 if quality==0 else 8
	for j in fans:
		var t:=seed+j*2.393
		var ray:=Vector3(cos(t),.0,sin(t))
		var reach:=.83+.307*sin(t*4.23)
		var high:=.809+.586*sin(t*.867+seed)
		var upper:=j==0 or j==4
		var foot:=base-ray*radius*.171-Vector3.UP*radius*.443
		var direction:=ray*reach+Vector3.UP*high
		if upper:direction=ray*.316+Vector3.UP*(1.037+.397*cos(seed+t))
		var span:=ray.cross(Vector3.UP)*(.971+.176*cos(t*.892))+Vector3.UP*.297*sin(4.184*t)
		var edge:=.937+.119*cos(t*4.636)
		var tint:=crown*edge*(.859+.141*minf(1.,high))
		leaves(foot,base+direction*radius,span*radius,tint,2 if j==2 and cell==1 else cell)

func tree(identity:int,quality:int) -> void:
	var phase:=float(identity)*4.718+.427
	var bark:=Color("382e24").lerp(Color("55412f"),.47+.39*sin(3.119*phase))
	var pale:=identity%4==1
	var crown:=Color("86a268").lerp(Color("bdac63"),.147+.13*sin(phase*4.21))
	if pale:crown=Color("c2bc85")
	if identity%4==2:crown=Color("84996b")
	var radial:=Vector3(cos(phase),.0,sin(phase))
	var fork:=radial*.051+Vector3.UP*(.231+.104*sin(phase))
	var elbow:=fork+Vector3.UP*.248+radial.cross(Vector3.UP)*.073
	var leader:=Vector3.UP*(.782+.083*sin(phase*2.14))-radial*.063
	var girth:=.026+.006*sin(phase*3.71)
	var sides:=4 if quality==0 else 5
	branch(Vector3.DOWN*.142,fork,girth*1.31,girth,bark,sides)
	branch(fork,elbow,girth,girth*.714,bark,sides)
	branch(elbow,leader,girth*.741,girth*.286,bark,sides)
	if quality>0:
		for j in 4:
			var foot:=radial.rotated(Vector3.UP,j*1.714)*girth*(2.472+.61*sin(phase+j*1.956))
			branch(foot+Vector3.DOWN*.051,fork*.347,girth*.367,girth*.893,bark,3)
	var cell:=identity%2
	cluster(leader,.217,phase,crown.lightened(.113),cell,quality)
	# Fan the crown out differently on each side of the leaning trunk.
	# Lower arms have a longer reach than the upper leader.
	var count:=5 if quality==0 else 6
	for j in count:
		var a:=phase+j*2.394
		var lift:=float(j)/6.
		var limb:=Vector3(cos(a),.0,sin(a))
		var near:=fork.lerp(elbow,lift)
		var reach:=.179+.071*cos(a*1.447)+.041*sin(phase)
		var length:=.197+.19*lift+.067*sin(a*1.394)
		var stop:=near+limb*reach+Vector3.UP*length
		if quality>0:
			var bend:=near.lerp(stop,.537)+Vector3.UP*.034+radial*.037
			branch(near,bend,girth*.756,girth*.512,bark,4)
			branch(bend,stop,girth*.524,girth*.171,bark,3)
		else:branch(near,stop,girth*.74,girth*.227,bark,3)
		var width:=.176+.038*sin(phase+j*1.886)
		cluster(stop,width,phase+a,crown*(.641+.359*lift),cell,quality)

static func form(identity:int,quality:int) -> RefCounted:
	var key:=identity*2+quality
	if not species.has(key):
		var model:=new()
		if identity<FIR:
			if identity<8:model.tree(identity,quality)
			else:model.bush(float(identity),quality)
		elif identity<GNEISS:
			preload("res://mithila/space/promise/conifer.gd").build(model,identity-FIR,quality)
		elif identity>=PALM:
			preload("res://mithila/space/promise/shorepalm.gd").build(model,identity-PALM,quality)
		else:
			preload("res://mithila/space/promise/outcrop.gd").build(model,identity%8,identity>=SLATE)
		species[key]=model
	return species[key]

func append_to(builder,pose:Transform3D) -> void:
	# Transform the packed template in one operation. There is one draw
	# per quadrant, never a separate draw for each crown or branch.
	var start:int=builder.points.size()
	var corners:=indices.duplicate()
	for i in corners.size():corners[i]+=start
	builder.indices.append_array(corners)
	builder.points.append_array(pose*points)
	builder.colours.append_array(colours)
	builder.windows.resize(start)
	builder.windows.append_array(uv)
