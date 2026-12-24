extends RefCounted
# The same 6 rows by 10 lamps appear in the court and on the wedding
# road. The lit bits drive the actual flames and the light on the paving.
var street:=INF
var wick:MultiMesh
var halo:MultiMesh
var ink:=ShaderMaterial.new()
var glow:ShaderMaterial
var bulbs:=PackedVector3Array()
var lit:=PackedInt32Array([0,0,0,0,0,0])
var previous:=PackedInt32Array()
var heights:=PackedFloat32Array()

func batch(root:Node3D,shape:Mesh,material:ShaderMaterial) -> MultiMesh:
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=shape
	group.instance_count=bulbs.size()
	group.visible_instance_count=0
	var item:=MultiMeshInstance3D.new()
	item.multimesh=group
	item.material_override=material
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(item)
	return group

func set_up(root:Node3D,locations:Array,brass,sprite:Mesh,light:ShaderMaterial) -> void:
	for point:Array in locations:
		bulbs.append(Vector3(point[0],1.35,point[1]))
	ink=brass.ink
	glow=light
	wick=batch(root,brass.casting("Wick"),ink)
	halo=batch(root,sprite,glow)

func update(area:String,hero:Vector3,step:int,saved:Array,ground:ShaderMaterial,ignition:float=-1.) -> void:
	if not wick:return
	var rows:=PackedInt32Array([0,0,0,0,0,0])
	var count:=0
	for i in bulbs.size():
		var p:=bulbs[i]
		var active:=step>=5 and p.x<0.
		if area=="vigil":
			active=step>=10 or (step>=2 and p.z< -35.) or (step>=4 and p.x<0.) or (step>=8 and p.z>0.)
			if is_finite(street) and step<8:
				active=p.z< -35. or (step>=6 and (p.z>=42. or absf(p.x-(22. if street==0. else -22.))<=3.))
			if not active:
				for loc in saved:
					if absf(p.z-loc[1])<.2 and absf(p.x-loc[0])<3.2:
						active=true
						break
		if not active:continue
		var height:=1.
		if ignition>=0. and area=="vigil":
			# From the arch to the far rows. Finish within the 4.87 s take.
			var delay:=minf(4.25,absf(p.z+24.)*.064+absf(p.x)*.045)
			height=smoothstep(delay,delay+.34,ignition)
			if height<=.01:continue
		var row:=5 if p.z>48. else roundi((p.z+54.)/24.)
		var pair:=roundi(p.x/22.)
		var column:=(pair+2)*2+int(p.x>pair*22.)
		rows[row]|=1<<column
		if p.distance_squared_to(hero)>1200.:continue
		if previous.size()<=count:
			previous.append(-1)
			heights.append(0.)
		if previous[count]!=i or heights[count]!=height:
			previous[count]=i
			heights[count]=height
			wick.set_instance_transform(count,Transform3D(Basis.IDENTITY.scaled(Vector3(1.,height,1.)),p))
			halo.set_instance_transform(count,Transform3D(Basis.IDENTITY,p+Vector3.UP*(.09*height)))
		count+=1
	if count!=wick.visible_instance_count:
		wick.visible_instance_count=count
		halo.visible_instance_count=count
	if lit!=rows:
		lit=rows
		ground.set_shader_parameter("wick_rows",lit)
		ink.set_shader_parameter("wick_rows",lit)
