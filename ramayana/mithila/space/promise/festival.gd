extends RefCounted
const FILES=preload("res://mithila/space/assets.gd")
const INK=preload("res://mithila/space/promise/guests.gdshader")
const SILKS=["c58248","e3532d","8c3550","518899","1e787a","bf7b5b","83597c","e4b55f","d98f2e","d3b77c","41635c","efd7ae","8c493b","7c5582","4e7292"]
# The named guests retain their original colours in court.
const MITHILA_SILKS=["996035","a3452f","813841","446777","366461","965f45","6e4959","b99558","ae6e31","bc9568","414e41","d6bd91","793f30","59435a","374760"]
const WALKER=preload("res://mithila/space/promise/bystander.gd")
var market_lane:=false
var observers:=preload("res://mithila/space/company/observers.gd").new()
var paths
var party:Dictionary
var groups: Array[MultiMesh]=[]
var people: Array[Array]=[]
var nearby: Array[MultiMesh]=[]
var inks: Array[ShaderMaterial]=[]
var directed:=false
var held:=false
var alarm:=-2.
var time:=0.
var last:=Vector3.INF
var previous:=-1
var still:=false
var contact:=MultiMesh.new()
var ground_ink:=ShaderMaterial.new()
var view_origin:=Vector3.INF
var view_axis:=Vector3.ZERO
var view_angle:=-1.
var view_extent:=Vector2.ZERO
var world_to_eye:=Transform3D.IDENTITY
var side_limit:=Vector2.ZERO
var margin:=Vector2.ZERO

func update_view(camera:Camera3D) -> bool:
	var basis:=camera.global_basis
	var origin:=camera.global_position
	var pixels:=camera.get_viewport().get_visible_rect().size
	if pixels.y<=.0:return false
	if origin.distance_squared_to(view_origin)<.013 and view_axis.dot(basis.z)>.99989 and absf(view_angle-camera.fov)<.29 and view_extent.is_equal_approx(pixels):return false
	view_origin=origin
	view_axis=basis.z
	view_extent=pixels
	view_angle=camera.fov
	var half_tan:=tan(deg_to_rad(view_angle)*.5)
	side_limit=Vector2(half_tan*pixels.x/pixels.y,half_tan)
	world_to_eye=camera.global_transform.affine_inverse()
	# A cylinder around each guest includes the greeting, arm swing,
	# contact shadow and a margin for the next camera sample.
	var pad:=.95
	var z_span:=pad+1.16*absf(basis.z.y)
	margin=Vector2(pad,1.22+pad*absf(basis.z.y))+side_limit*z_span
	return true

func outside(at:Vector3) -> bool:
	var p:=world_to_eye*(at+Vector3.UP*1.02)
	var visible:=margin-p.z*side_limit
	return absf(p.x)>visible.x or absf(p.y)>visible.y

func direct(enabled:bool) -> void:
	if enabled==directed:return
	directed=enabled
	ground_ink.set_shader_parameter("directed",enabled)
	for ink in inks:ink.set_shader_parameter("directed",enabled)

func remember(t:float) -> void:
	ground_ink.set_shader_parameter("recollection",t)
	for ink in inks:ink.set_shader_parameter("recollection",t)

func batch(shape:Mesh) -> MultiMesh:
	var result:=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_3D
	result.use_custom_data=true
	result.use_colors=true
	result.mesh=shape
	return result

func meet(root: Node3D,cache: Dictionary,places: Array,solemn:=false,twilight:=false,mithila:=false) -> void:
	still=solemn
	if places.is_empty():return
	observers.start(root,solemn,twilight,mithila,MITHILA_SILKS if mithila else SILKS)
	var shadows:=MultiMeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(2.44,2.70)
	plane.center_offset=Vector3(.395,.0,-.619)
	ground_ink.shader=preload("res://mithila/space/promise/grounding.gdshader")
	var sunlight:Image=cache[FILES.visitor(0)].get_meta("sunlight")
	ground_ink.set_shader_parameter("shapes",ImageTexture.create_from_image(sunlight))
	ground_ink.set_shader_parameter("solemn",float(solemn))
	ground_ink.set_shader_parameter("dusk",float(twilight))
	contact.transform_format=MultiMesh.TRANSFORM_3D
	contact.use_custom_data=true
	contact.use_colors=true
	contact.mesh=plane
	contact.instance_count=places.size()
	contact.visible_instance_count=0
	shadows.multimesh=contact
	shadows.material_override=ground_ink
	shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shadows)
	var yarn:=PackedVector3Array()
	var borders:=PackedVector3Array()
	var palette:=observers.Dress.CITY_DYES if mithila else SILKS
	for hex:String in palette:
		var colour:=Color(hex)
		yarn.append(Vector3(colour.r,colour.g,colour.b))
	for index in observers.Dress.PAIRS:borders.append(yarn[index])
	for i in FILES.GUESTS:
		var mesh: ArrayMesh=cache[FILES.visitor(i)]
		groups.append(batch(mesh.get_meta("distant")))
		nearby.append(batch(mesh))
		var ink:=ShaderMaterial.new()
		ink.shader=INK
		ink.set_shader_parameter("mithila",mithila)
		ink.set_shader_parameter("silks",yarn)
		ink.set_shader_parameter("linings",borders)
		ink.set_shader_parameter("trade",i)
		ink.set_shader_parameter("solemn",float(solemn))
		ink.set_shader_parameter("twilight",float(twilight))
		ink.set_shader_parameter("portrait",cache[FILES.guest_face(i)])
		ink.set_shader_parameter("turn_limit",.19 if i==0 else (.63 if i==3 else 1.))
		inks.append(ink)
		people.append([])
	var rng:=RandomNumberGenerator.new()
	rng.seed=67211
	for place in places:
		var index: int=rng.randi_range(0,FILES.GUESTS-1)
		if solemn: index=[3,2,5,3,2,1][rng.randi_range(0,5)]
		if place.size()>3: index=int(place[3])
		var dye:=Color(float(rng.randi_range(0,SILKS.size()-1))/14.,.0,.0)
		dye.a=rng.randf_range(.03,.995)
		# Keep adjacent groups distinct even where the original
		# street list assigns the same guest or clothing twice.
		if market_lane and absf(place[0])<3.6 and place[1]>0.:
			var slot:=posmod(roundi(place[1]*2.7)+int(place[0]>0.)*5,15)
			dye.r=float(slot)/14.
			if index==3 and place[1]>40. and place[1]<56.:dye.a=.276
		var height:=rng.randf_range(.9,1.01)
		if index in [3,0,6]:height*=.949
		people[index].append(WALKER.new(place,dye,index,height,rng.randf_range(.94,1.055)))
		if solemn and place.size()==5:people[index].back().gallery_role=place[4]
	if not solemn:neighbours()
	for j in groups.size():
		if people[j].is_empty():continue
		for family: MultiMesh in [groups[j],nearby[j]]:
			var tier:=MultiMeshInstance3D.new()
			tier.multimesh=family
			tier.material_override=inks[j]
			tier.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			family.instance_count=people[j].size()
			family.visible_instance_count=0
			root.add_child(tier)
	refresh(Vector3.ZERO,1,.0)

func neighbours()->void:
	# Give stationary neighbours an exchange across their existing marks.
	# Keep carriers on their routes and the warden on watch.
	var available:Array[WALKER]=[]
	for family in people:
		for person:WALKER in family:
			if not person.walking and person.trade not in [0,4]:available.append(person)
	for person in available:
		if person.conversation>=.0:continue
		var partner:WALKER
		var closest:=3.26*3.26
		for other in available:
			if person==other or other.conversation>=.0:continue
			var line:=other.home-person.home
			if line.length_squared()>closest:continue
			var angle:=atan2(line.x,line.y)
			if absf(angle_difference(person.facing,angle))>1.912:continue
			if absf(angle_difference(other.facing,angle+PI))>1.912:continue
			partner=other
			closest=line.length_squared()
		if partner:
			var start:=person.dye.a*10.217+2.32
			person.neighbour(partner.home,start)
			partner.neighbour(person.home,start-1.74)

# Keep close-range contacts live while the player stands still. Actors
# outside the camera can still be met when the player turns around.
func passersby(center:Vector3,quality:int,dt:float) -> void:
	if paths==null:return
	var player:=Vector2(center.x,center.z)
	paths.bodies.clear()
	var neighbours:Array[Vector2]=[]
	for other:Node3D in party.values():
		if other.visible:
			var mark:=Vector2(other.position.x,other.position.z)
			neighbours.append(mark)
			if other.get_meta("waiting_host",false) and mark.distance_squared_to(player)<36.:
				paths.bodies.append(mark)
	var reach:float=[33.5,41.5,50.5][quality]
	for family in people:
		for person:WALKER in family:
			if person.home.distance_squared_to(player)>reach*reach:continue
			person.sample(time,dt,player,neighbours,paths)
			var at:=Vector2(person.pose.origin.x,person.pose.origin.z)
			if player.distance_squared_to(at)<196.:paths.bodies.append(at)

func refresh(center: Vector3,quality: int,delta: float,camera:Camera3D=null) -> void:
	time+=delta
	if groups.is_empty():return
	if held:
		observers.hide()
		for batch in groups:batch.visible_instance_count=0
		for batch in nearby:batch.visible_instance_count=0
		contact.visible_instance_count=0
		last=Vector3.INF
		return
	ground_ink.set_shader_parameter("house_clock",time)
	for i in groups.size():
		if people[i].is_empty():continue
		inks[i].set_shader_parameter("house_clock",time)
		inks[i].set_shader_parameter("attention",Vector3(center.x,alarm,center.z))
	var frame:=camera!=null
	var changed:=frame and update_view(camera)
	if paths!=null:passersby(center,quality,delta)
	elif not changed and last.distance_squared_to(center)<13.3 and previous==quality:
		observers.animate(time)
		return
	observers.begin()
	previous=quality
	last=center
	var distance: float=[24.,32.,41.][quality]
	# Base both tiers on projected height so close-ups and wide lenses agree.
	# Hysteresis avoids toggling on small movements of the shoulder camera.
	# Portraits in the court are framed against a defocused background.
	# Reserve the detailed silhouettes for a visible face in the foreground.
	var budget:float=[1.02,1.339,1.874][quality] if still else [1.334,1.953,2.331][quality]
	var near_limit:=budget/maxf(.288,side_limit.y)
	if frame and camera.projection==Camera3D.PROJECTION_ORTHOGONAL:near_limit=8.
	var feet:=0
	for i in groups.size():
		if people[i].is_empty():continue
		var count:=0
		var close:=0
		for person:WALKER in people[i]:
			var pose: Transform3D=person.pose
			if frame and outside(pose.origin):continue
			if market_lane:
				pose.origin.y=preload("res://mithila/space/promise/gate_road.gd").street(pose.origin.x,pose.origin.z)
				person.pose=pose
			if not still and center.distance_squared_to(pose.origin)>distance*distance:continue
			var threshold:float=near_limit*(1.12 if person.detailed else .94)
			var detailed:=frame and view_origin.distance_squared_to(pose.origin+Vector3.UP)<threshold*threshold
			person.detailed=detailed
			if not frame or not observers.present(person,time,view_origin.distance_squared_to(pose.origin+Vector3.UP),side_limit.y,quality):
				var target:=nearby[i] if detailed else groups[i]
				var slot:=close if detailed else count
				target.set_instance_transform(slot,pose)
				target.set_instance_color(slot,Color.WHITE)
				target.set_instance_custom_data(slot,person.colour())
				if detailed:close+=1
				else:count+=1
			var projection:Color=person.ground
			var stretch:=Basis.IDENTITY.scaled(Vector3(projection.a,1.,projection.a))
			contact.set_instance_transform(feet,Transform3D(stretch,pose.origin+Vector3.UP*(.049 if still or market_lane else .022)))
			contact.set_instance_color(feet,Color(person.dye.g,person.dye.b,person.welcome))
			contact.set_instance_custom_data(feet,projection)
			feet+=1
		groups[i].visible_instance_count=count
		nearby[i].visible_instance_count=close
	if contact.instance_count>0:contact.visible_instance_count=feet
	observers.animate(time)

func guests(root: Node3D,cache: Dictionary,ceremony: bool) -> void:
	var positions: Array=[]
	for side in [-1.,1.]:
		# Alternate ages and poses. The families form two arcs with gaps
		# for the side aisles, the elders and Lakshmana.
		var line: Array=[3,0,5,6,3,5,4] if side<.0 else [4,5,3,0,6,3,5]
		var n:=0
		for z in [-5.05,-4.19,-3.31,-1.83,-.83,.13,1.24]:
			var x: float=side*(4.3+.15*cos(z*4.22))
			# Leave a clear sight line over the king's shoulder.
			var place:float=z
			if side<.0 and not ceremony:
				if n==2:place=-2.477
				if n==3:place=-1.511
				if n==4:place=-.598
			var guest:=[x,place,atan2(-x,-place-.69)+.12*sin(6.91*z),line[n]]
			# The third suitor watches the failed lifts from the front
			# row. The musicians take the two aisle seats at the wedding.
			if not ceremony and side<.0 and n==5:guest.append("ThirdClaimant")
			if ceremony and side<.0 and n==5:guest.append("Ketu")
			if ceremony and side>.0 and n==4:guest.append("FestivalDrummer")
			positions.append(guest)
			n+=1
		if ceremony:
			for i in 5:
				var x: float=side*(5.08+.13*sin(1.74*i))
				var z: float=-4.76+1.14*i
				positions.append([x,z,atan2(-x,-z-.69)-.13*sin(z),[5,0,6,3,0][4-i if side<0. else i]])
	meet(root,cache,positions,true,ceremony,true)
