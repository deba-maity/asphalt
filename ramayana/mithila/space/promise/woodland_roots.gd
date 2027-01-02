extends RefCounted

# The same two rectangles drive movement, torch-free hints and the
# sculpted cut wood, including the low limit under the arched roots.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const WOOD:=Color("673821")
const OLD:=Color("493328")
const MOSS:=Color("637336")

static func bent(g,points:Array,radius:float,tip:float,tint:Color) -> void:
	var trail:=PackedVector3Array([points[0]])
	for n in range(points.size()-1):
		var a:Vector3=points[maxi(0,n-1)]
		var b:Vector3=points[n]
		var c:Vector3=points[n+1]
		var d:Vector3=points[mini(n+2,points.size()-1)]
		for j in range(1,5):trail.append(b.cubic_interpolate(c,a,d,j*.25))
	var length:=.0
	var last:=PackedVector3Array()
	var axis:Vector3=(trail[1]-trail[0]).normalized()
	var edge:=axis.cross(Vector3.RIGHT if absf(axis.x)<.86 else Vector3.FORWARD).normalized()
	for i in trail.size():
		var along:=i/float(trail.size()-1)
		axis=(trail[mini(i+1,trail.size()-1)]-trail[maxi(0,i-1)]).normalized()
		var out:=axis.cross(edge).normalized()
		edge=out.cross(axis).normalized()
		var rad:=lerpf(radius,tip,along)*(1.+.047*sin(12.3*along)+.029*cos(28.6*along))
		var ring:=PackedVector3Array()
		for j in 10:
			var a:=j*TAU/10.
			var pos:=trail[i]+(edge*cos(a)+out*sin(a))*rad*(1.+.041*cos(3.*a+along*4.1))
			ring.append(pos)
		if i>0:
			var next_length:=length+trail[i].distance_to(trail[i-1])
			for j in 10:
				var next:=(j+1)%10
				var stripe:=tint.darkened(.06+.046*cos(j*1.62))
				var tile:=2. if radius>=.19 else 1.
				var u:=j*tile*.1
				var v:=(j+1)*tile*.1
				var a:=length*.84
				var b:=next_length*.84
				var verts:=[last[j],last[next],ring[next],ring[j]]
				var uv:=[Vector2(u,a),Vector2(v,a),Vector2(v,b),Vector2(u,b)]
				for corner:int in [0,1,2,2,3,0]:
					g.surface.set_color(stripe if corner<2 else tint)
					g.surface.set_uv(uv[corner])
					g.surface.add_vertex(verts[corner])
			length=next_length
		last=ring
	g.surface.set_uv(-Vector2.ONE)

static func build(w) -> void:
	var g:=FORM.new()
	g.surface.set_uv(-Vector2.ONE)
	var log:Vector2=w.field.LOG.get_center()
	w.district.scenery.prop(w.district.root,"StormLog",Vector3(log.x,.0,log.y))
	# Deposits along the two sides of the opening, with the beaten
	# ground directly under the fork and the jump left bare.
	var drift:=[]
	for pile:Vector2 in [Vector2(1.55,72.67),Vector2(4.27,72.81),Vector2(.0,72.49),
			Vector2(-5.837,72.22),Vector2(-2.58,72.),Vector2(6.977,70.57),Vector2(-7.93,56.39)]:
		for j in 3:
			var a:=pile.x*3.863+j*2.391
			var p:=pile+Vector2(cos(a),sin(a))*(.51+.242*j)
			var scale:=.734+.251*sin(1.919*a)
			drift.append(Transform3D(Basis(Vector3.UP,a).scaled(Vector3.ONE*scale),Vector3(p.x,.0,p.y)))
	w.district.scenery.group(w.district.root,"DryLeaves",drift)
	# A low fig limb grows out of the living fork. The outer roots
	# twist together beyond the walkable gap. Anchor both trunks to
	# the tested collision discs at (-5.67,72.02) and (-2.72,71.96).
	bent(g,[Vector3(.03,3.53,72.35),Vector3(-1.19,3.01,72.45),
		Vector3(-1.77,2.91,72.48),Vector3(-2.88,2.38,72.03),
		Vector3(-3.69,1.926,71.84),Vector3(-4.61,1.94,72.17),
		Vector3(-5.09,1.83,72.18),Vector3(-5.51,1.62,72.13),
		Vector3(-5.83,1.05,72.11),Vector3(-5.62,.38,72.02),
		Vector3(-5.88,-.14,71.82)],.38,.145,OLD.lightened(.12))
	bent(g,[Vector3(-5.79,-.14,72.1),Vector3(-5.82,.41,71.92),Vector3(-5.59,.89,71.91),
		Vector3(-5.69,1.49,71.79),Vector3(-5.03,2.22,71.96),Vector3(-4.29,2.31,72.04),
		Vector3(-3.32,1.912,72.08),Vector3(-2.98,1.77,72.19),
		Vector3(-2.59,1.25,72.05),Vector3(-2.82,.52,71.95),Vector3(-2.64,-.14,72.01)],.247,.122,WOOD)
	for i in 8:
		var d:=Vector3(sin(i*1.827),.0,cos(i*1.827))
		var h:=.08*sin(i*5.61)
		bent(g,[Vector3(-1.43,3.05,72.38)+d*.214,Vector3(-2.48,2.46+h,72.19)+d*.23,
			Vector3(-2.86,2.27,72.04)+d*.208,Vector3(-2.84,1.7+h,72.02)+d*.14,
			Vector3(-2.67,.78-h,72.08)+d*.166,Vector3(-2.78,.31,71.96)+d*.13,
			Vector3(-2.72,-.046,71.96)+d*(.34+.16*cos(i*4.7))],.077-.004*i,.016,OLD.lightened(.03*i))
	for i in 14:
		var d:=Vector3(cos(2.31*i),.0,sin(2.31*i))
		var p:=Vector3(-5.67,.0,72.02)
		var reach:=.59+.71*maxf(-d.x,absf(d.z)*.67)
		bent(g,[p+d*.14+Vector3.UP*(1.07+.63*cos(1.79*i)),p+d*.24+Vector3.UP*.42,
			p+d*.44+Vector3.UP*(.167+.09*sin(i)),p+d*reach-Vector3.UP*.116],.094+.044*cos(2.98*i),.026,OLD)
	for i in 6:
		var p:=Vector3(-4.95+.13*sin(i),1.91+.043*i,72.37)
		bent(g,[Vector3(-5.67,.48,72.16)+Vector3(.03*i,.0,.045*sin(i)),Vector3(-5.66,1.48,72.31),p,
			Vector3(-4.16,1.92+.053*i,72.246),Vector3(-3.57,1.803+.081*i,72.112),
			Vector3(-2.86,2.18+.027*i,72.18)],.052,.019,OLD.lightened(.128+.052*cos(i*1.92)))
	# Short fern fronds nest in cracks. Keep the swing of the
	# main passage free of hanging roots and overlapping leaves.
	for i in 15:
		var at:=Vector3(-5.36+.22*i,2.254+.193*cos(i*.37)+.68*smoothstep(9.,14.,i),72.217+.14*sin(3.4*i))
		fern(g,at,Vector3(.32*sin(i*1.8),.29*cos(i*.87)-.176,.361+.125*cos(i)))
	for side in [-1,1]:
		var foot:=Vector3(-5.83,.0,72.16) if side<0 else Vector3(-2.63,.0,72.08)
		for i in 9:
			var d:=Vector3(cos(i*2.31),.0,sin(i*2.31))
			fern(g,foot+d*.13,(d*.44+Vector3.UP*.42)*(.38+.55*absf(sin(i*3.23))))
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/promise/root_bark.gdshader")
	ink.set_shader_parameter("skin",preload("res://mithila/space/art/mango-bark.webp"))
	g.finish(w.district.root).material_override=ink
	w.clearing.roots=ink

static func fern(g,p:Vector3,d:Vector3) -> void:
	var tip:=p+d
	var cross:=d.cross(Vector3.UP).normalized()
	var mid:=p.lerp(tip,.54)+Vector3.UP*.13
	bent(g,[p,mid,tip],.009,.003,MOSS)
	for i in 7:
		var t:=i*.129+.095
		var q:=p.lerp(mid,t).lerp(mid.lerp(tip,t),t)
		for side:float in [-1.,1.]:
			var scale:=sin(PI*(.73*t+.092))
			var v:=cross*side*.142*scale+d*.185-Vector3.UP*(.127*t)
			var b:=v.cross(cross.cross(d)).normalized()*.027
			var centre:=q+v*.493+Vector3.UP*.02
			var shade:=MOSS.lightened(.17*t+.044*side)
			g.section(q,centre-b,centre,q+v*.134,shade.darkened(.29),shade)
			g.section(q+v*.134,centre,centre+b,q,shade,shade.darkened(.05))
			g.section(centre-b,q+v,centre+b,centre,shade.darkened(.19),shade)
