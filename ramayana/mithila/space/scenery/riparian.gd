extends RefCounted

const ROOTS:=[Vector3(-1.44,.0,.54), Vector3(1.54,.0,-.86)]

# Set the two feet of the paired trunks into the actual bank, with
# enough wood below the low side to ride out its eroded cross-slope.
static func planted(slope:TriangleMesh,land:Transform3D,trees:Transform3D) -> Transform3D:
	var inverse:=land.affine_inverse()
	var low:=INF
	var sum:=.0
	for root:Vector3 in ROOTS:
		var point:=inverse*(trees*root)
		var hit:=slope.intersect_segment(point+Vector3.UP*18.,point-Vector3.UP*18.)
		if hit.is_empty():return trees
		var y:float=(land*Vector3(hit.position)).y
		low=minf(low,y)
		sum+=y
	var scale:=trees.basis.y.length()
	trees.origin.y=minf(.5*sum-.316*scale,low+.743*scale)
	return trees

# The first and final anchors are the craft's real positions. The Yamuna
# crossing has no jetty, and both ends of the milk run use the south bank.
static func slips(w,banks:Vector2) -> void:
	var channel:Array=w.layout.course
	if channel.is_empty():return
	var map:String=w.segment.map
	var site=w.district.scenery
	if map=="tamasa":
		site.prop(w.district.root,"FordScour",Vector3(25.45,.0,.0)).layers|=4
		w.district.water.set_shader_parameter("ford",true)
		return
	if map not in ["ganga","yamuna","saket"]:return
	for side in 2:
		var x:float=channel[0 if side==0 else -1][0]
		var south:=side==0 or map=="saket"
		var loc:=Vector3(x,.0,banks.y if south else banks.x)
		var angle:=.0 if south else PI
		var node:MeshInstance3D=site.prop(w.district.root,"RiverSlip" if map=="yamuna" else "FerrySkids",loc,angle)
		node.layers|=4

static func extend(w,banks:Vector2) -> void:
	var river:=PlaneMesh.new()
	# Match the 13 vertices on each exposed end of district.floor_strip.
	# This also matches the displacement phase when the current moves.
	var width:=banks.y-banks.x
	var mid:=(banks.x+banks.y)*.5
	river.size=Vector2(72.,width+.04)
	river.subdivide_depth=12
	river.subdivide_width=42
	var shore:Node3D=w.district.root
	var site=w.district.scenery
	w.district.water.set_shader_parameter("extended",true)
	var trunks:Array[Transform3D]=[]
	var distant:Array[Transform3D]=[]
	var spurs:Array[Transform3D]=[]
	var near_bank:TriangleMesh=site.meshes.RiverBend.generate_triangle_mesh()
	var far_bank:TriangleMesh=site.meshes.RiverReachBanks.generate_triangle_mesh()
	for direction:float in [-1.,1.]:
		var turn:=.0 if direction>0. else PI
		var stream:=MeshInstance3D.new()
		stream.name="RiverExtension"
		stream.mesh=river
		stream.material_override=w.district.water
		stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stream.position=Vector3(115.*direction,-.18,mid)
		shore.add_child(stream)
		var bend:MeshInstance3D=site.prop(shore,"RiverReachBanks",Vector3(72.*direction,.0,mid),turn)
		bend.scale=Vector3(1.,1.,width/36.)
		bend.layers|=4
		var fringe:MeshInstance3D=site.prop(shore,"RiverFringe",bend.position,turn)
		fringe.scale=bend.scale
		fringe.material_override=w.district.terraces.grove.canopy
		fringe.layers|=4
		for side:float in [-1.,1.]:
			var phase:=mid*.481+side*1.631+direction*2.254
			var at:=Vector3((68.84+1.28*sin(phase))*direction,.0,mid+side*width*.501)
			var basis:=Basis(Vector3.UP,(.0 if side>0. else PI)+.176*sin(phase+.42))
			var height:=.92+.291*sin(phase*2.43)
			spurs.append(Transform3D(basis.scaled(Vector3(.96,height,minf(1.116,width*.043))),at))
			var tree:=at+Vector3(direction*.631,height*1.811,side*minf(.936,width*.064))
			var size:=Vector3(1.,1.,minf(1.,width*.063))*(.981+.183*sin(phase))
			var trees:=Transform3D(Basis(Vector3.UP,phase).scaled(size),tree)
			trunks.append(planted(near_bank,spurs[-1],trees))
			for j in 6:
				var x:=81.+9.721*j+1.36*cos(phase*2.31+j)
				var dx:=clampf((x-89.)/57.,.0,1.)
				var reach:=(30.4 if side==direction else 12.5)*smoothstep(.0,1.,dx)
				# Follow the curve in riparian.runout. A constant distance
				# from the centre puts the near tree in the narrow Tamasa.
				var edge:=16.11+1.31*cos(.179*(x-72.)+.41*side*direction)+.71*sin((x-72.)*.62)
				var terrace:=9.16+1.218*cos(phase*.82+j)
				var z:=mid+side*width*(minf(17.29,edge-reach)+terrace)/36.
				var stand:=Vector3(direction*x,.093,z)
				var spread:=1.187+.424*cos(3.411*phase+j*2.661)
				var tilt:=(PI if j%2 else .0)+.257*sin(phase+1.82*j)
				var form:=Basis(Vector3.UP,tilt).scaled(Vector3(spread,spread,minf(width*.091,spread)))
				distant.append(planted(far_bank,bend.transform,Transform3D(form,stand)))
	var escarpment:MultiMeshInstance3D=site.group(shore,"RiverBend",spurs)
	escarpment.layers|=4
	var shrubs:MultiMeshInstance3D=site.group(shore,"BendGarden",spurs)
	shrubs.material_override=w.district.terraces.grove.canopy
	shrubs.layers|=4
	var trees:MultiMeshInstance3D=site.group(shore,"RiverGrove",trunks)
	trees.lod_bias=2.41
	trees.layers|=4
	var thicket:MultiMeshInstance3D=site.group(shore,"BendGrove",distant)
	thicket.layers|=4
	trunks.append_array(distant)
	var leaves:MultiMeshInstance3D=site.group(shore,"RiverPlumes",trunks)
	leaves.material_override=w.district.terraces.grove.canopy
	leaves.layers|=4

static func install(w,banks:Vector2) -> void:
	slips(w,banks)
	extend(w,banks)
