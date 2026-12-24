extends RefCounted

# Small fragments share the same handful of untextured materials.
var inks:Dictionary={}
var sphere:=SphereMesh.new()
var block:=BoxMesh.new()
var rod:=CylinderMesh.new()

func _init() -> void:
	sphere.radial_segments=10
	sphere.rings=5
	rod.radial_segments=10

func paint(ink:String) -> StandardMaterial3D:
	if not inks.has(ink):
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color(ink)
		material.roughness=.44 if ink in ["e0a445","f5cf79","91baba"] else .95
		inks[ink]=material
	return inks[ink]

func mesh(parent:Node3D,form:Mesh,p:Vector3,scale:Vector3,ink:String,angle:=.0) -> MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.mesh=form
	item.material_override=paint(ink)
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	item.position=p
	item.rotation.y=angle
	item.scale=scale
	return item

func bead(parent:Node3D,p:Vector3,scale:Vector3,ink:String,angle:=.0) -> MeshInstance3D:
	return mesh(parent,sphere,p,scale,ink,angle)

func bar(parent:Node3D,a:Vector3,b:Vector3,r:float,ink:String) -> MeshInstance3D:
	var d:=b-a
	var shaft:=mesh(parent,rod,(a+b)*.5,Vector3.ONE,ink)
	shaft.quaternion=Quaternion(Vector3.UP,d.normalized())
	shaft.scale=Vector3(2.*r,d.length()*.5,2.*r)
	return shaft

func bowl(parent:Node3D,p:Vector3,water:=true) -> Node3D:
	var rim:=Node3D.new()
	parent.add_child(rim)
	rim.position=p
	bead(rim,Vector3(0,.081,0),Vector3(.418,.136,.418),"98432b")
	var ring:=TorusMesh.new()
	ring.inner_radius=.188
	ring.outer_radius=.219
	ring.rings=18
	ring.ring_segments=6
	mesh(rim,ring,Vector3.UP*.129,Vector3.ONE,"e0a445")
	if water:bead(rim,Vector3.UP*.132,Vector3(.389,.012,.389),"91baba")
	return rim

func blossom(parent:Node3D,p:Vector3,colour:="ffd494") -> void:
	bead(parent,p+Vector3.UP*.013,Vector3(.042,.024,.042),"e0a445")
	for i in 6:
		var a:=i*TAU/6.
		bead(parent,p+Vector3(sin(a),0,cos(a))*.032,Vector3(.039,.016,.061),colour,a)

func feather(parent:Node3D,p:Vector3,yaw:float) -> void:
	var along:=Vector3(sin(yaw),0,cos(yaw))
	bar(parent,p-along*.27,p+along*.261,.006,"e9bf82")
	var side:=Vector3(along.z,0,-along.x)*.028
	for d in [-1,1]:
		bead(parent,p+side*d+along*.051,Vector3(.061,.014,.438),"524332" if d<0 else "795e41",yaw)
		bead(parent,p+side*d+along*.18+Vector3.UP*.006,Vector3(.054,.009,.113),"ecdfbf",yaw)

func prints(parent:Node3D,count:int,big:=false) -> void:
	for i in count:
		var p:=Vector3(-.104 if i%2==0 else .104,.009,(i-count*.5)*.43)
		var k:=1.41 if big else 1.
		bead(parent,p,Vector3(.099,.008,.222)*k,"573b2a",.082)
		bead(parent,p+Vector3(.0,.0,.124*k),Vector3(.11,.009,.068)*k,"523826",-.082)

func wheel(parent:Node3D,p:Vector3) -> void:
	var half:=Node3D.new()
	parent.add_child(half)
	half.position=p
	half.rotation=Vector3(.17,.4,.35)
	for i in 9:
		var a:=TAU/14.*i
		var start:=Vector3(sin(a),0,cos(a))*.7
		var b:=a+TAU/14.
		bar(half,start,Vector3(sin(b),0,cos(b))*.7,.06,"7e411f")
		if i%2==0:bar(half,Vector3.ZERO,start,.021,"e0a445")
	bar(half,Vector3.UP*-.12,Vector3.UP*.13,.124,"a3582a")
	bar(half,Vector3.UP*.14,Vector3.UP*.17,.10,"e0a445")

func bent_bow(parent:Node3D) -> void:
	for i in 2:
		var d:=(-1 if i==0 else 1)
		var p:=Vector3(-.059*d,.026,.099*d)
		var q:=p+Vector3(.083,.092,.48*d)
		var r:=q+Vector3(.215,-.05,.26*d)
		bar(parent,p,q,.022,"683225")
		bar(parent,q,r,.018,"b57028")
		bar(parent,q.lerp(r,.26),q.lerp(r,.42),.024,"f5cf79")
		bar(parent,r,r+Vector3(.02,-.04,-.15*d),.003,"e2bc77")
