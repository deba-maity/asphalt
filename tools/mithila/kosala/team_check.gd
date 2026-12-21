extends SceneTree

# Standalone, headless exercise of the same coach and surface library as
# Chapter II. The small stand-in omits the campaign, shadows and actors.
class Registry:
	var visible_faces:=0
	var mask_faces:=0
	var accurate:=true

	func cast_mesh(node:MeshInstance3D,shape:Mesh) -> void:
		var source_size:=node.mesh.get_aabb().size
		var shadow_size:=shape.get_aabb().size
		accurate=accurate and shadow_size.x>=source_size.x*.76 and shadow_size.z>=source_size.z*.785
		visible_faces+=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
		mask_faces+=shape.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3

class Props:
	var w:={"view":{"silhouette":Registry.new()}}
	var root:=Node3D.new()
	var material:=ShaderMaterial.new()
	var parts:=preload("res://mithila/space/art/kosala-craft.res")
	func _init() -> void:
		material.shader=preload("res://mithila/space/kosala/craft.gdshader")

	func bundle(parent:Node3D,position:Vector3) -> Node3D:
		var bundle_node:=Node3D.new()
		parent.add_child(bundle_node)
		bundle_node.position=position
		return bundle_node

	func part(key:String,parent:Node3D,position:=Vector3.ZERO,_angle:=.0,_shadow:=true) -> MeshInstance3D:
		var node:=MeshInstance3D.new()
		node.name=key
		node.mesh=parts.get_meta(key)
		node.material_override=material
		parent.add_child(node)
		node.position=position
		return node

var failed:=false
var slip:=.0
var starting_slip:=.0
var side_slip:=.0
var turn_time:=.0
var pair_gap:=INF
var knee_gap:=INF
var roll_error:=.0
var rim_error:=.0
var toe_clearance:=INF
var y_error:=.0
var bit_error:=.0
var feed_gap:=.0
var lift:=.0
var fewest:=10000
var narrowest:=INF

func require(passed:bool,reason:String) -> void:
	if not passed:
		print("FAIL: ",reason)
		failed=true

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for fps in [24,30,60,120]:
		traverse(fps)
	print("Sole height error ",y_error," m, steady slip ",slip," m/frame, lowest toe ",toe_clearance,
		" m, highest lift ",lift," m, least spacing ",narrowest," m, strikes per mare >= ",fewest)
	print("Starting and stopping slip ",starting_slip," m/frame, wheel travel error ",roll_error," m, wheel height error ",rim_error," m")
	print("Average turn slip ",side_slip/maxf(.001,turn_time)," m/s, minimum knee gap ",knee_gap," m, gap between mares ",pair_gap," m")
	print("Bit error ",bit_error," m, maximum grazing distance to grass centre ",feed_gap," m")
	require(y_error<.001,"planted foot off road")
	require(slip<.001,"hoof slid in steady travel")
	require(starting_slip<.001,"hoof slid under acceleration")
	require(turn_time>.0 and side_slip/turn_time<.35,"side pass lost ground")
	require(roll_error<.001 and rim_error<.001,"wheel lost road")
	require(toe_clearance>-.001,"hoof cut through road")
	require(lift>.242,"trot lost lift")
	require(narrowest>.16 and knee_gap>.17 and pair_gap>.18,"limb overlap")
	require(fewest>61,"missed strike events")
	require(bit_error<.001,"bridle missed ring")
	require(feed_gap<.212,"fed mare missed grass")
	quit(1 if failed else 0)

func traverse(fps:int) -> void:
	var prop:=Props.new()
	root.add_child(prop.root)
	var coach:=preload("res://mithila/space/kosala/coach.gd").new()
	coach.build(prop)
	var registry=prop.w.view.silhouette
	if fps==24:print("Shadow replacements ",registry.visible_faces," to ",registry.mask_faces," triangles")
	require(registry.accurate and registry.mask_faces>0 and registry.mask_faces<registry.visible_faces*.15,"invalid shadow hulls")
	coach.cart.rotation.y=.0
	var riders={"rider":prop.bundle(coach.carriage,Vector3(.37,.27,-.39)),"road":prop.bundle(coach.cart,Vector3.ZERO)}
	coach.rider_shadows({"view":{"actors":riders}})
	require(coach.riders[0].is_equal_approx(Vector2(.37,-.39)) and coach.riders[1].x>2.,"misplaced deck contact")
	coach.idle(.0)
	require(coach.riders[0].x>2.,"deck contact persisted")
	var dt:=1./fps
	for params:Vector3 in [Vector3(0,0,2),Vector3(1.6,0,4),Vector3(2.37,0,2),Vector3(5.85,0,9),
			Vector3(0,1,2),Vector3(5.85,-1,2),Vector3(-2.74,0,2),Vector3(-1.7,.8,2)]:
		var speed:=params.x
		var turn:=params.y
		var previous:={}
		for frame in int(fps*params.z):
			coach.cart.rotation.y+=1.72*turn*(1.15-.43*absf(speed)/5.85)*dt
			coach.cart.position+=coach.cart.basis.z*speed*dt
			var prior:=Vector2(coach.wheels[0].rotation.x,coach.wheels[1].rotation.x)
			coach.motion(speed,dt,turn)
			for i in 2:
				var wheel:MeshInstance3D=coach.wheels[i]
				var travel:=angle_difference(prior[i],wheel.rotation.x)*.77
				var yaw:=1.72*turn*(1.15-.43*absf(speed)/5.85)
				roll_error=maxf(roll_error,absf(travel-(speed-yaw*wheel.position.x)*dt))
				rim_error=maxf(rim_error,absf(wheel.global_position.y-coach.cart.global_position.y-.77))
			for horse in coach.horses:
				y_error=maxf(y_error,horse.stance_error)
				for j in 4:
					var sole:MeshInstance3D=horse.soles[j]
					if frame>fps and horse.planted[j] and previous.has(sole):
						var movement:=sole.global_position.distance_to(previous[sole])
						if turn==0.:slip=maxf(slip,movement)
						else:
							side_slip+=movement
							turn_time+=dt
					if horse.planted[j]:previous[sole]=sole.global_position
					else:previous.erase(sole)
					lift=maxf(lift,sole.global_position.y)
					for z in [-.09,.10]:
						toe_clearance=minf(toe_clearance,sole.to_global(Vector3(.0,.0,z)).y)
					for k in j:
						narrowest=minf(narrowest,sole.global_position.distance_to(horse.soles[k].global_position))
						knee_gap=minf(knee_gap,horse.shanks[j].global_position.distance_to(horse.shanks[k].global_position))
					if horse.index==0:
						for other in coach.horses[1].soles:
							pair_gap=minf(pair_gap,sole.global_position.distance_to(other.global_position))
				bit_error=maxf(bit_error,horse.neck.to_local(horse.bridle()).distance_to(
					Vector3(.144 if horse.index else -.144,.467,1.139)))
	for horse in coach.horses:
		fewest=mini(fewest,horse.strikes)
	for frame in fps*5:
		for horse in coach.horses:horse.look_to_feed=.967*smoothstep(.0,1.,frame*dt)
		coach.idle(dt)
		if frame<2*fps:continue
		for horse in coach.horses:
			var target:=Vector3(.78 if horse.index else -.78,.283,5.62)
			feed_gap=maxf(feed_gap,coach.cart.to_local(horse.head).distance_to(target))
	for horse in coach.horses:horse.look_to_feed=.0
	coach.cart.transform=Transform3D.IDENTITY
	coach.idle(dt)
	var speed:=.0
	var previous:={}
	# Match the acceleration and reverse speed of the playable route.
	for target:float in [5.85,2.37,.0,-2.7495,.0]:
		for frame in fps*2:
			speed=move_toward(speed,target,dt*(5.1 if target<.0 else 3.85))
			coach.cart.position.z+=speed*dt
			coach.motion(speed,dt,.0)
			for horse in coach.horses:
				for j in 4:
					var sole:MeshInstance3D=horse.soles[j]
					if horse.planted[j]:
						if previous.has(sole):
							starting_slip=maxf(starting_slip,sole.global_position.distance_to(previous[sole]))
						previous[sole]=sole.global_position
					else:previous.erase(sole)
	prop.root.free()
