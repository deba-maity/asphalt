extends RefCounted
# Curves in the portrait rig's local frame. The hairline follows the skull,
# with finer, lighter ends that move in the air independently.
static func tuft(points:PackedVector3Array,normal_side:float,strand:int,a:Array)->void:
	var n:=points.size()-1
	var slices:=7 if strand==0 else 3
	var key:=float(strand)*2.471+normal_side
	var end:=1. if strand==0 else .54+.45*(.5+.5*sin(key*.65))
	var flank:=.0 if strand==0 else (2.02+.14*strand)*cos(key)
	var lift:=.0 if strand==0 else (.74+.261*strand)*sin(key)
	var cross_axis:=Vector3(.733*normal_side,.0,-.68).normalized()
	var step_count:=n*7
	var index:int=a[Mesh.ARRAY_VERTEX].size()
	for i in step_count+1:
		var t:=float(i)/step_count
		var u:=t*n*end
		var slot:=mini(int(u),n-1)
		var o:Vector3=points[slot].cubic_interpolate(points[slot+1],points[maxi(slot-1,0)],points[mini(slot+2,n)],u-slot)
		o.x*=normal_side
		var side:=Vector3(.648*normal_side,.0,.766)
		var amp:=.82+.48*sin(t*PI)-.71*t
		var z:=sin(2.17+key*.47+t*8.43)
		o+=cross_axis*flank*amp+side*(lift*amp+.41*z)
		var width:=2.36*(1.-.49*t) if strand==0 else .161+.124*cos(key)*cos(key)
		width*=1.-.991*smoothstep(.17,1.,t)
		for j in slices:
			var x:=float(j)/(slices-1)
			var l:=2.*x-1.
			var p:=o+width*(l*cross_axis+side*.51*(1.-l*l))
			a[Mesh.ARRAY_VERTEX].append(p*.001)
			a[Mesh.ARRAY_NORMAL].append((side+.87*l*cross_axis).normalized())
			a[Mesh.ARRAY_TEX_UV].append(Vector2(x,t))
			a[Mesh.ARRAY_TEX_UV2].append(Vector2(float(strand),normal_side))
			if j>0 and i>0:
				var v:=index+i*slices+j
				a[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([v-slices-1,v-1,v,v-slices-1,v,v-slices]))
# The ear chain is pinned at the flower in the braid and at the
# stud. A shorter strand wraps above the ear, the drops fall below it.
static func ornament(a:Array, at:Vector3, radius:Vector3, pearl:bool) -> void:
	var index:int=a[Mesh.ARRAY_VERTEX].size()
	var span:int=12
	for latitude in 7:
		var angle:=PI*(latitude/6.-.5)
		for lon in span:
			var u:=TAU*lon/span
			var dir:=Vector3(cos(angle)*sin(u),sin(angle),cos(angle)*cos(u))
			a[Mesh.ARRAY_VERTEX].append((at+radius*dir)*.001)
			a[Mesh.ARRAY_NORMAL].append((dir/radius).normalized())
			a[Mesh.ARRAY_TEX_UV].append(Vector2(float(lon)/span,latitude/6.))
			a[Mesh.ARRAY_TEX_UV2].append(Vector2(-3. if pearl else -2.,0.))
			if latitude>0:
				var i:=index+latitude*span+lon
				var j:=index+latitude*span+((lon+1)%span)
				a[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([i-span,j-span,j,i-span,j,i]))
static func ear_chain(a:Array,s:float)->void:
	var hook:=Vector3(67.3*s,39.6,27.) if s<0. else Vector3(71.6*s,39.5,38.)
	var pin:=Vector3(83.*s,73.,3.) if s<0. else Vector3(87.*s,70.,18.)
	var c:=Vector3(83.*s,43.,35.) if s<0. else Vector3(82.*s,43.,36.)
	var d:=Vector3(88.*s,56.,23.) if s<0. else Vector3(91.*s,57.,29.)
	for j in 40:
		var q:=float(j)/39.
		var at:=hook.bezier_interpolate(c,d,pin,q)
		ornament(a,at,Vector3.ONE*.61,false)
	for j in 18:
		var q:=float(j)/17.
		var at:=hook.bezier_interpolate(c,d,pin,q)
		var pearl:=j%3==1
		var r:=1.39 if pearl else 1.12
		ornament(a,at,Vector3.ONE*r,pearl)

# The five shell beads on the nath use the nearest real expression
# anchors from the live Web rig. Leave the metal and both pins intact.
static func nacre(head:MeshInstance3D)->void:
	if not head.mesh.has_meta("deltas"):
		return
	var source:=head.mesh.surface_get_arrays(0)
	var rest:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
	var tex:PackedVector2Array=source[Mesh.ARRAY_TEX_UV]
	var cues:PackedVector2Array=source[Mesh.ARRAY_TEX_UV2]
	var a:Array=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array()
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array()
	a[Mesh.ARRAY_TEX_UV]=PackedVector2Array()
	a[Mesh.ARRAY_TEX_UV2]=PackedVector2Array()
	a[Mesh.ARRAY_TANGENT]=PackedFloat32Array()
	a[Mesh.ARRAY_INDEX]=PackedInt32Array()
	var bed:=PackedVector3Array([Vector3(23.071,57.713,121.411),Vector3(22.956,53.386,121.388),Vector3(19.865,48.148,120.107),Vector3(16.144,45.859,118.539),Vector3(11.89,45.437,116.733)])
	for k in bed.size():
		var base:=bed[k]
		var anchor:=-1
		var best:=5.4
		for j in rest.size():
			if tex[j].x>-.70 or tex[j].x<-.81 or tex[j].y<.56:continue
			var d:=base.distance_squared_to(rest[j]*1000.)
			if d<best:
				best=d
				anchor=j
		if anchor<0:return
		var r:=1.25 if k==4 else 1.512
		var start:int=a[Mesh.ARRAY_VERTEX].size()
		var slices:=18
		for row in 13:
			var phi:=(float(row)/12.-.5)*PI
			for j in slices:
				var theta:=float(j)*TAU/slices
				var n:=Vector3(cos(phi)*sin(theta),sin(phi),cos(phi)*cos(theta))
				a[Mesh.ARRAY_VERTEX].append((base+n*r)*.001)
				a[Mesh.ARRAY_NORMAL].append(n)
				a[Mesh.ARRAY_TANGENT].append_array(PackedFloat32Array([cos(theta),.0,-sin(theta),1.]))
				a[Mesh.ARRAY_TEX_UV].append(Vector2(-.827,1.))
				a[Mesh.ARRAY_TEX_UV2].append(cues[anchor])
				if row>0:
					var left:=start+row*slices+j
					var right:=start+row*slices+((j+1)%slices)
					a[Mesh.ARRAY_INDEX].append_array(PackedInt32Array([left-slices,right,right-slices,left-slices,left,right]))
	var polished:=ArrayMesh.new()
	polished.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var bead:=MeshInstance3D.new()
	bead.mesh=polished
	bead.layers=head.layers
	bead.name="NathPearls"
	bead.material_override=head.material_override
	bead.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(bead)
	head.material_override.set_shader_parameter("fine_nacre",true)

static func mount(head:MeshInstance3D)->void:
	var a:Array=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=PackedVector3Array()
	a[Mesh.ARRAY_NORMAL]=PackedVector3Array()
	a[Mesh.ARRAY_TEX_UV]=PackedVector2Array()
	a[Mesh.ARRAY_TEX_UV2]=PackedVector2Array()
	a[Mesh.ARRAY_INDEX]=PackedInt32Array()
	var near:=PackedVector3Array([Vector3(49,138,82),Vector3(56,120,85),Vector3(56.7,104,87.3),Vector3(61.33,89.,81.9),Vector3(63.74,74,79.26),Vector3(62.43,61,76.4),Vector3(59.21,47.,76.32),Vector3(62.4,33,71.4),Vector3(62.2,15.,69.55),Vector3(58.3,6.3,68.6)])
	var far:=PackedVector3Array([Vector3(51,138,81),Vector3(57.,119.,83),Vector3(58.,111.,87.),Vector3(62,95.,80),Vector3(66.,84.,74.),Vector3(65.,72.,73.),Vector3(61.,62.,73),Vector3(62.,47.,67.5),Vector3(66.,35.,63.)])
	for j in 8:
		tuft(near,-1.,j,a)
		tuft(far,1.,j,a)
	ear_chain(a,-1.)
	ear_chain(a,1.)
	sun_mount(a)
	var curls:=ArrayMesh.new()
	curls.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var locks:=MeshInstance3D.new()
	locks.mesh=curls
	locks.name="TempleLocks"
	locks.layers=head.layers
	locks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheen:=ShaderMaterial.new()
	sheen.shader=preload("res://mithila/space/promise/temple.gdshader")
	locks.material_override=sheen
	head.add_child(locks)
	nacre(head)


static func sun_mount(a:Array)->void:
	var pin:=Vector3(0.,142.65,108.24)
	# Convex gold petals behind round white seeds, on the pitch of the brow.
	for j in 18:
		var r:=float(j)*TAU/18.
		var v:=Vector3(cos(r),sin(r),-.315*sin(r))
		var base:=pin+v*8.65
		ornament(a,base,Vector3(1.77,1.83,1.61),false)
		ornament(a,base+Vector3(0.,.23,1.37),Vector3.ONE*(1.09 if j%2==0 else .79),true)
		ornament(a,pin+v*10.15,Vector3.ONE*.92,false)
		ornament(a,pin+v*6.91,Vector3.ONE*1.33,false)
	for j in 40:
		var r:=float(j)*TAU/40.
		var v:=Vector3(cos(r),sin(r),-.31*sin(r))
		ornament(a,pin+v*10.43,Vector3.ONE*.897,false)
	for j in range(-2,3):
		var ax:=float(j)
		var u:=pin+Vector3(ax*4.12,-11.+ax*ax*.8,3.3)
		ornament(a,u,Vector3(.82,1.44,.78),false)
		ornament(a,u-Vector3.UP*1.73,Vector3(1.17,1.49,1.19),true)
		ornament(a,u-Vector3.UP*3.12,Vector3.ONE*.61,false)
	# A second fine strand drapes beneath the raised braid.
	for s:float in [-1.,1.]:
		for j5 in 98:
			var t5:=float(j5)/97.
			var p5:=Vector3(7.,143.3,108.5).bezier_interpolate(Vector3(30.,142.5,108.),Vector3(59.,114.,88.),Vector3(78.,112.,49.),t5)
			p5.x*=s
			ornament(a,p5,Vector3.ONE*.693,false)
		for j in range(1,19):
			var t:=float(j)/19.
			var p:=Vector3(7.,143.3,108.5).bezier_interpolate(Vector3(30.,142.5,108.),Vector3(59.,114.,88.),Vector3(78.,112.,49.),t)
			p.x*=s
			var rad:=1.50 if j%2==0 else 1.92
			ornament(a,p,Vector3.ONE*(rad+.24),false)
			if j%2==1:
				ornament(a,p+Vector3(.88*s,.21,1.46),Vector3.ONE*1.13,true)
