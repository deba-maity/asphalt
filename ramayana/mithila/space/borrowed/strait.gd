extends RefCounted

# The same ledge appears in the first sight of Trikuta, the close watch
# above the harbour and the return across the strait. Only the last of
# those has high, unoccupied outcrops beyond the messenger's low route.
const ISLES=preload("res://mithila/space/borrowed/skerries.gd")
const SEA_EYE:=Vector3(.0,6.372,1.13)
const SKY_EYE:=Vector3(-6.839,11.342,2.718)

static func cover(scenery,sea,rock:Node3D,id:String,yaw:=.0) -> void:
	var garden:MeshInstance3D=scenery.prop(rock,id,Vector3.ZERO,yaw)
	garden.material_override=sea.islands
	garden.extra_cull_margin=.21

static func ledge(scenery,sea,at:Vector3,size:Vector3,yaw:=.0) -> MeshInstance3D:
	var rock:MeshInstance3D=scenery.prop(sea.root,"LookoutRock",at,yaw)
	rock.scale=size
	rock.material_override=sea.islands
	cover(scenery,sea,rock,"WatchLedge")
	return rock

static func surf(sea,sites:Array) -> void:
	var tide:=ISLES.shoal_copy()
	for rock:MeshInstance3D in sites:
		var scale:=rock.scale
		var at:=Vector2(rock.position.x,rock.position.z)
		var axes:=Vector2(scale.x*5.193,scale.z*4.831)
		ISLES.shelf(tide,at,axes,rock.rotation.y,scale.y*4.49)
	sea.water.set_shader_parameter("reef_mask",ImageTexture.create_from_image(tide))
	sea.water.set_shader_parameter("inshore",true)

static func lone(scenery,sea,at:Vector3,size:Vector3) -> void:
	surf(sea,[ledge(scenery,sea,at,size)])

static func sentries(scenery,sea) -> void:
	var stations:=[]
	for p:Vector3 in [SEA_EYE,SKY_EYE]:
		var lip:=p-Vector3.UP*1.302
		stations.append(ledge(scenery,sea,Vector3(lip.x,.0,lip.z),Vector3(.812,lip.y/5.,.812)))
	for i in 7:
		var a:=Vector3(-18.+i*7.55,.0,35.+3.241*cos(i*1.3))
		if absf(a.x)<5.:continue
		var size:=Vector3(.642,.948+.095*sin(i*2.37),.668)
		var rock:=ledge(scenery,sea,a,size,i*.943)
		stations.append(rock)
		if i==0:cover(scenery,sea,rock,"WatchPalm",PI)
		elif i==5:cover(scenery,sea,rock,"WatchStack")
		elif i==6:cover(scenery,sea,rock,"WatchPalm",-i*.943)
	surf(sea,stations)

static func peak(scenery,sea,parent:Node3D,ridge:float) -> void:
	var summit:MeshInstance3D=scenery.prop(parent,"WindwardCrag",Vector3.ZERO)
	summit.scale.y=ridge*.1
	summit.material_override=sea.islands
	cover(scenery,sea,summit,"WindSpur" if ridge>13. else "WindPalm")

static func passage(scenery,sea,parent:Node3D,ridge:float) -> void:
	# Both shoulders stay within the original 9.16 m half-span, leaving
	# 4.80 m either side of the wind path after the horizontal scale.
	for side:float in [-1.,1.]:
		var wall:MeshInstance3D=scenery.prop(parent,"WindwardCrag",Vector3(side*12.6,.0,.0))
		wall.scale=Vector3(.851,ridge*.1,.837)
		wall.material_override=sea.islands
		cover(scenery,sea,wall,"WindSpur" if side>0. else "WindPalm")
