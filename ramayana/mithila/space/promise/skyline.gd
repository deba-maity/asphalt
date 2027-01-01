extends RefCounted

# Batch the perimeter by quadrant so the frustum can cull the districts
# behind the camera. Larger landmarks are staged with their chapter.
const MATERIAL=preload("res://mithila/space/promise/skyline.gdshader")
const UPLAND=preload("res://mithila/space/promise/upland.gd")
const CHANNELS:={"sarayu":Vector2(-27,-10),"tamasa":Vector2(-5,5),"ganga":Vector2(-29,29),
	"vatsa":Vector2(-82,-58),"yamuna":Vector2(-27,27),"saket":Vector2(-81,-50)}
const CITY:=["mithila","kosala","saket","lanka","roofs","palace","siege"]
const RIVER:=["sarayu","ganga","yamuna","tamasa","ford"]
static var meshes:Dictionary={}

class Builder:
	var panels:Array[ArrayMesh]=[]
	var points:=PackedVector3Array()
	var colours:=PackedColorArray()
	var indices:=PackedInt32Array()
	var windows:=PackedVector2Array()
	var cover:=preload("res://mithila/space/promise/bluffshade.gd").new()
	var random:=RandomNumberGenerator.new()
	var detail:=0
	var copper:=Color("b86436")
	var gold:=Color("e1a756")
	var limestone:=Color("d39e68")
	var shale:=Color("535462")
	var bark:=Color("514136")

	func add(v:Vector3,ink:Color,glow:=.0) -> void:
		points.append(v)
		colours.append(Color(ink,glow))

	# A course of arched openings follows each side of the tapered walls.
	# Keep the corner posts true and give every storey its own lamp pattern.
	func wall(p:Vector3,r:float,h:float,ink:Color,sides:int,angle:float) -> void:
		var bays:=maxf(1.,roundf(1.92*r*sin(PI/sides)/2.25))
		var levels:=maxf(1.,roundf(h/3.87))
		var first:=points.size()
		windows.resize(first)
		for i in sides:
			var a:=angle+TAU*i/sides
			var b:=angle+TAU*(i+1)/sides
			var left:=Vector3(cos(a),.0,sin(a))*r
			var right:=Vector3(cos(b),.0,sin(b))*r
			var cornice:=p+Vector3.UP*h
			var index:=points.size()
			add(p+left,ink*.678,.036)
			add(cornice+left*.907,ink,.036)
			add(p+right,ink*.678,.036)
			add(cornice+right*.907,ink,.036)
			indices.append_array(PackedInt32Array([index,index+1,index+2,index+2,index+1,index+3]))
			var offset:=Vector2(floorf(p.x)+7*i,floorf(p.z))
			windows.append(offset)
			windows.append(offset+Vector2(.0,levels))
			windows.append(offset+Vector2(bays,.0))
			windows.append(offset+Vector2(bays,levels))

	# A tapered band between two profiles. Close every roof at its apex.
	func band(p:Vector3,r:float,top:float,height:float,ink:Color,sides:=6,angle:=.0,glow:=.0,offset:=Vector3.ZERO) -> void:
		var first:=points.size()
		if top==.0:
			# A crown narrows to a single apex. Avoid a degenerate triangle
			# per side and the duplicate tips on every clump of leaves.
			add(p+Vector3.UP*height+offset,ink,glow)
			for j in sides:
				var a:=angle+TAU*j/sides
				add(p+Vector3(cos(a)*r,.0,sin(a)*r),ink*.81,glow)
				indices.append_array(PackedInt32Array([first+1+j,first,first+1+(j+1)%sides]))
			return
		for j in sides:
			var a:=angle+TAU*j/sides
			var ray:=Vector3(cos(a),.0,sin(a))
			add(p+ray*r,ink*.81,glow)
			add(p+ray*top+Vector3.UP*height+offset,ink,glow)
			var m:=first+j*2
			var n:=first+((j+1)%sides)*2
			indices.append_array(PackedInt32Array([m,m+1,n,n,m+1,n+1]))

	static var roofs:Dictionary={}
	var theme:=0
	var reserved:=[]

	# The geometry for the named temples and beacons loads separately.
	# Keep the same plinths clear in all detail levels and camera reverses.
	func reserved_site(at:Vector3,r:float) -> bool:
		for site:Transform3D in reserved:
			var delta:=at-site.origin
			var radius:=7.473*site.basis.x.length()+r*1.147
			if delta.x*delta.x+delta.z*delta.z<radius*radius:return true
		return false

	func foundation(p:Vector3,r:float,height:float,plaster:Color,sides:int,a:float) -> void:
		# A rising slope should bury stonework instead of cutting a window
		# in half. Expose the first row of openings above the central grade.
		var depth:=minf(height-maxf(1.631,.62*r),foot(p).y-p.y+.136)
		if depth>.123:
			band(p,r*1.061,r,depth,plaster*.625,sides,a)
			p+=Vector3.UP*depth
			height-=depth
		wall(p,r,height,plaster,sides,a)

	func pavilion(p:Vector3,r:float,h:float,a:float,grand:bool) -> void:
		var plaster:=limestone.lerp(shale,random.randf_range(.0,.38))
		if reserved_site(p,r):return
		cover.cast(p,r,h)
		var height:=h if grand else h-.884*r
		foundation(p,r,height,plaster,8 if grand else 4,a)
		var variant:=1 if sin(p.x*.786+p.z*.283)>.461 else 0
		var key:=Vector4i(theme,int(grand),variant,detail)
		if not roofs.has(key):
			var form:=Builder.new()
			preload("res://mithila/space/promise/chhatri.gd").build(form,theme,grand,variant,detail>0)
			form.windows.resize(form.points.size())
			roofs[key]=form
		var model:Builder=roofs[key]
		var base:=p+Vector3.UP*height
		var turn:=Transform3D(Basis(Vector3.UP,-a).scaled(Vector3.ONE*r),base)
		var start:=points.size()
		var corners:=model.indices.duplicate()
		for j in corners.size():corners[j]+=start
		indices.append_array(corners)
		points.append_array(turn*model.points)
		colours.append_array(model.colours)
		windows.resize(start)
		windows.append_array(model.windows)

	func fir(p:Vector3,h:float,lean:float,seed:int) -> void:
		var angle:=p.x*.143+p.z*.213
		var radius:=h*(.986+.154*cos(3.47*angle))
		var stem:=Basis(Vector3.UP,angle).scaled(Vector3(radius,h,radius))
		stem.y.x=lean*.511*h
		var model=UPLAND.form(UPLAND.FIR+posmod(seed,8),detail)
		model.append_to(self,Transform3D(stem,p))

	func palm(at:Vector3,height:float,seed:int) -> void:
		var root:=foot(at)
		if root.y<.91:return
		cover.cast(root,height*.167,height)
		var turn:=Basis(Vector3.UP,2.45*seed).scaled(Vector3.ONE*height)
		var model=UPLAND.form(UPLAND.PALM+posmod(seed,6),detail)
		model.append_to(self,Transform3D(turn,root))

	var ground:=PackedVector3Array()
	var stride:=0

	func slope(a:Vector3,b:Vector3,c:Vector3,p:Vector3) -> float:
		var ab:=Vector2(b.x-a.x,b.z-a.z)
		var ac:=Vector2(c.x-a.x,c.z-a.z)
		var v:=Vector2(p.x-a.x,p.z-a.z)
		var cross_area:=ab.cross(ac)
		var u:=v.cross(ac)/cross_area
		var w:=ab.cross(v)/cross_area
		if minf(u,w)<-.00007 or u+w>1.00007:return NAN
		return a.y+(b.y-a.y)*u+(c.y-a.y)*w

	# Locate the true planting height in the two triangles of each
	# annular cell. The terrain has radial warping but ordered rings.
	func foot(p:Vector3) -> Vector3:
		if stride==0:return p
		var angle:=fposmod(atan2(p.z,p.x),TAU)
		var j:=mini(stride-1,floori(angle*stride/TAU))
		var next:=(j+1)%stride
		for first in range(0,ground.size()-stride,stride):
			var a:=ground[first+j]
			var b:=ground[first+stride+j]
			var c:=ground[first+next]
			var y:=slope(a,b,c,p)
			if not is_finite(y):y=slope(c,b,ground[first+stride+next],p)
			if is_finite(y):return Vector3(p.x,y,p.z)
		return p

	func grove(p:Vector3,h:float,pine:bool,near_city:=false) -> void:
		# Keep the same two draws in the street generator so a change of
		# foliage detail never moves an adjoining building or rock.
		var lean:=random.randf_range(-.115,.115)
		var choice:=random.randf()
		var root:=foot(p)
		cover.cast(root,h*(.166 if pine else .282),h)
		if pine:
			fir(root,h,lean,floori(choice*8.))
			return
		var stem:=floori(choice*8.)%8
		var angle:=p.x*.47+p.z*.69
		var high:=maxf(h*.72,h-(root.y-p.y)) if near_city else h
		var spread:=high*((.744 if near_city else 1.)+lean*1.37)
		var basis:=Basis(Vector3.UP,angle).scaled(Vector3(spread,high,spread))
		var model=UPLAND.form(stem,detail)
		model.append_to(self,Transform3D(basis,root))

	func scrub(p:Vector3,h:float,seed:int) -> void:
		var root:=foot(p)
		var basis:=Basis(Vector3.UP,2.24*seed).scaled(Vector3(h*1.71,h,h*1.427))
		var model=UPLAND.form(8+posmod(seed,5),detail)
		model.append_to(self,Transform3D(basis,root))

	func crag(p:Vector3,r:float,h:float,snow:=false) -> void:
		var root:=foot(p)
		cover.cast(root,r,h)
		var angle:=random.randf_range(.0,PI)
		var identity:=floori(random.randf()*8.)%8
		var rock:=UPLAND.SLATE if snow else UPLAND.GNEISS
		var model=UPLAND.form(rock+identity,0)
		var turn:=Basis(Vector3.UP,angle).scaled(Vector3(r,h,r))
		model.append_to(self,Transform3D(turn,root))

	func next_quadrant(j:int,count:int) -> void:
		if j>0 and floori(4.*j/count)!=floori(4.*(j-1)/count):bake()

	func bake(title:="OuterDistrict") -> void:
		if points.is_empty():return
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=colours
		data[Mesh.ARRAY_INDEX]=indices
		if not windows.is_empty():
			windows.resize(points.size())
			data[Mesh.ARRAY_TEX_UV]=windows
		var mesh:=ArrayMesh.new()
		mesh.resource_name=title
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		panels.append(mesh)
		points=PackedVector3Array()
		colours=PackedColorArray()
		indices=PackedInt32Array()
		windows=PackedVector2Array()

static func lower_city(builder:Builder) -> void:
	# The rooftop kit ends at -6.32 m. An octagonal street grid fills
	# the gaps below it without touching a playable roof or jump.
	var centre:=Vector3(.0,-6.235,-16.)
	var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	for j in info.roofs.size():
		var roof:Dictionary=info.roofs[j]
		for side:float in [-1.,1.]:
			var along:=Vector3.BACK
			var outer:=Vector3.RIGHT*side
			var sill:=Vector3(roof.x+side*roof.w*.5,roof.y-2.347,roof.z)
			var cover:=builder.copper if j%3==0 else Color("2c7772") if j%3==1 else Color("a93938")
			for k in 8:
				var start:=sill+along*(k-4.)*.117*float(roof.d)
				var stop:=start+along*.117*float(roof.d)
				var slope:=outer*1.181-Vector3.UP*.438
				var n:=builder.points.size()
				var shade:=cover if k%2 else cover.lightened(.227)
				builder.add(start,cover)
				builder.add(stop,cover)
				builder.add(start+slope,shade)
				builder.add(stop+slope,shade)
				builder.add(start.lerp(stop,.5)+slope-Vector3.UP*.227,builder.gold)
				builder.indices.append_array(PackedInt32Array([n,n+1,n+2,n+1,n+3,n+2,n+2,n+3,n+4]))
			for s:float in [-1.,1.]:
				var lamp:=sill+along*float(roof.d)*.441*s+outer*1.08
				var foot:=Vector3(lamp.x,-6.203,lamp.z)
				builder.band(foot,.089,.061,lamp.y+5.79,builder.bark,6)
				builder.band(lamp-Vector3.UP*.527,.151,.172,.102,builder.gold,6)
				builder.band(lamp-Vector3.UP*.421,.135,.142,.327,builder.gold,6,.0,.98)
				builder.band(lamp-Vector3.UP*.094,.238,.0,.23,builder.copper,6)
				# Pools of warm light land below the windows.
				for k in 3:
					var h:=k*.009
					builder.band(foot+Vector3.UP*h,1.19-.317*k,.0,.007,Color("714735"),11,.0,.073+.049*k)
	# The seven awnings belong to the playable houses, below their eaves.
	builder.bake("RoofAwnings")
	builder.band(centre,66.,.001,.016,Color("795844"),32,.0,.047)
	for x in range(-6,7):
		for z in range(-8,9):
			var foot:=centre+Vector3(x*4.48,.023,z*4.632)
			if (x+z)%4==0 or x==0:
				builder.band(foot,3.011,.016,.014,Color("966745"),4,PI*.25,.047)
			if x%3==0 or z%4==1:
				var at:=foot+Vector3(1.721,.0,1.417)
				builder.band(at,.113,.081,1.153,builder.copper,4)
				builder.band(at+Vector3.UP*1.152,.186,.142,.297,builder.gold,5,.0,.938)
				builder.band(at+Vector3.UP*1.447,.28,.0,.227,builder.copper,5)
			elif (x+z)%3==1 and abs(x)>1:
				var height:=builder.random.randf_range(.971,1.677)
				var ink:=builder.copper if (x-z)%2==0 else Color("307170")
				builder.band(foot,1.873,1.694,height,builder.shale,4,PI*.25)
				builder.band(foot+Vector3.UP*height,2.22,.016,.534,ink,4,PI*.25)
	builder.bake("LowerStreets")
	# The second row is supplied by the roof course's citadel GLB.

static func city_blocks(builder:Builder,region:String) -> void:
	var urban:=region=="roofs"
	var walled:=region in ["roofs","lanka","siege"]
	var local:=region=="palace"
	var origin:=Vector3(.0,-5.,-16.) if urban else Vector3(.0,-4.,.0)
	builder.theme=1 if walled else 2 if region in ["kosala","saket"] else 0
	builder.reserved=landmark_sites(region)
	for site:Transform3D in builder.reserved:
		var size:=site.basis.x.length()
		builder.cover.cast(site.origin,6.241*size,21.*size)
	if walled:
		builder.limestone=Color("986043")
		builder.copper=Color("883431")
		builder.gold=Color("efa02d")
	if urban:lower_city(builder)
	var count:=24 if urban else 34
	for j in count:
		builder.next_quadrant(j,count)
		var angle:float=TAU*j/count
		var ray:=Vector3(cos(angle),.0,sin(angle))
		var lane:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.z),.001))
		var inner:=minf(24./maxf(absf(ray.x),.001),36./maxf(absf(ray.z),.001)) if urban else 38. if local else lane+11.
		var size:=1.68 if urban else 2.8 if local else 4.6
		var high:=j%4==0 or j%9==2
		var a:=angle+PI*.25
		var radius:=size*builder.random.randf_range(.82,1.45)
		var at:=origin+ray*(inner+size*builder.random.randf_range(.43,1.68))
		# The ordinary houses at the limit of the two capitals stand in
		# front of the ceremonial towers. Leave their tiled roofs clear.
		var north:=region in ["kosala","mithila","saket"] and at.z< -92. and absf(at.x)<95.
		if north:at.z=minf(at.z,-116.947-radius*1.147)
		elif region in ["kosala","mithila"] and absf(at.x)>78.:
			at.x=signf(at.x)*maxf(absf(at.x),89.77+radius*1.113)
		if open_river(region,at,2.14*radius):continue
		if region=="siege" and ray.z>.0:
			# Outside the wall the player can turn back to the causeway.
			# Leave a low opening behind the bridge instead of enclosing
			# the attackers inside a second ring of the city's towers.
			if ray.z>.541:continue
			var shoulder:=smoothstep(.11,.75,absf(ray.x))
			var bank:=ray.cross(Vector3.UP)
			if j%2==1 and shoulder>.34:
				builder.crag(at+ray*7.,radius*1.74,radius*2.86)
			for k in 3:
				var offset:=bank*(k-1)*7.117+ray*3.147*sin(j*1.517+k)
				var tree:=at+offset+Vector3.UP*2.64
				builder.grove(tree,radius*(1.413+shoulder*.884+.447*sin(1.136*j+k)),false)
			continue
		var street:=(j%9==1 or j%13==5) and not walled
		if street:
			if local:
				var saved:=builder.random.state
				builder.grove(origin+ray*38.229,13.167+2.231*sin(j),false,true)
				builder.random.state=saved
			continue
		var h:=builder.random.randf_range(2.09,3.99)*size- at.y
		builder.pavilion(at,radius,h,a,false)
		var far:=origin+ray*(inner+(6.41 if urban else 5.1)*size)
		if north:far.z-=16.311
		# The close film cameras see past the arcade into a dedicated
		# second row of chhatris supplied by ceremony.high_roofs.
		if high and not local:
			builder.pavilion(far,radius*1.743,h*1.416,a,true)
			if builder.detail>0:
				var wing:=ray.cross(Vector3.UP)*radius*1.865
				for direction in [-1.,1.]:
					builder.pavilion(far+wing*direction-ray*1.746*radius,radius*.558,h*1.266,a,true)
		elif j%3==0 and local:
			# high_roofs owns this row. Keep the existing random sequence
			# of heights and bays on the other sides of the film set.
			builder.random.randf()
		elif j%3==0 or walled:
			builder.pavilion(far,radius*1.39,h*1.5,a,false)
		if not walled and j%3!=0:
			var height:=h*(.87 if region in ["kosala","mithila"] else .653 if local else 1.42)
			var grove:=at+ray.cross(Vector3.UP)*size*1.7
			if local:grove=origin+ray*37.862+ray.cross(Vector3.UP)*size*1.327
			builder.grove(grove,height,false,region in ["mithila","kosala","palace"])
		if not urban and not (region=="siege" and ray.z>.0):
			for bank:float in [-1.,1.]:
				var foot:=at-ray*radius*1.273+ray.cross(Vector3.UP)*radius*.839*bank
				builder.scrub(foot,1.314+.413*bank+.827*cos(j),j+17*int(bank))
		if walled and builder.detail>0:
			var side:=ray.cross(Vector3.UP)
			var buttress:=at+side*size*1.42
			if builder.reserved_site(buttress,size*1.363):continue
			builder.foundation(buttress,size*1.363,h*.72,builder.shale,4,a)
			builder.cover.cast(buttress,size*1.2,h*.72)
			var coping:=buttress+Vector3.UP*h*.72
			builder.band(coping,size*1.386,size*1.312,.067*size,builder.copper,4,a)
			builder.band(coping+Vector3.UP*.067*size,size*1.312,.0,.018*size,builder.shale,4,a)
			for i in 4:
				var at_top:=at+Vector3.UP*h*.72+side*size*(.82+.44*i)-ray*.73*size
				builder.band(at_top,size*.21,size*.205,size*.287,builder.limestone,4,a)
				builder.band(at_top+Vector3.UP*size*.287,size*.219,.0,size*.057,builder.copper,4,a)

static func open_river(region:String,at:Vector3,margin:float) -> bool:
	if not CHANNELS.has(region) or absf(at.x)>145.+margin:return false
	var band:Vector2=CHANNELS[region]
	return at.z>=band.x-margin and at.z<=band.y+margin

static func woodland(builder:Builder,region:String) -> void:
	var snowy:=region=="peaks"
	var riverside:=region in RIVER or region=="vatsa"
	const COUNT:=60
	for j in COUNT:
		builder.next_quadrant(j,COUNT)
		var angle:=TAU*(j+builder.random.randf_range(-.32,.32))/COUNT
		var ray:=Vector3(cos(angle),.0,sin(angle))
		var edge:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.z),.001))
		var at:=ray*(edge+builder.random.randf_range(6.,19.))-Vector3.UP*1.23
		var width:=builder.random.randf_range(2.7,5.74)
		if open_river(region,at,2.43):
			# Across the last bend is a second, more distant stand. Fill
			# the low saddle behind the water instead of floating trees
			# across the channel in front of it.
			for k in 3:
				var offset:=Vector3(signf(at.x)*(155.6+k*8.412+3.119*cos(j+k)),.0,
					at.z+4.716*(k-1)+2.337*sin(j+.47*k))
				builder.grove(offset,12.316+4.362*cos(j*2.171+k),false)
				builder.scrub(offset+Vector3.BACK*3.71,3.173,j+k)
			continue
		if riverside and j%8==3 and not open_river(region,at,width*1.413):
			builder.pavilion(at,width,width*1.52,angle+PI*.25,true)
			continue
		if snowy:
			var side:=ray.cross(Vector3.UP)
			var depth:=12.361+5.172*sin(j*4.316)
			builder.crag(at+ray*depth,width*1.87,width*(2.621+.826*sin(j*1.761)),true)
			for k in 2:
				var offset:=width*(-.81+1.163*k)+1.478*sin(j*2.631+k)
				var pos:=at+side*offset+ray*(3.291*sin(j+k*2.718))
				builder.grove(pos,width*builder.random.randf_range(1.744,3.83),true)
			if j%2==0:
				var young:=at+side*(width*1.127)-ray*2.776
				builder.cover.cast(young,width*.218,width*1.017)
				builder.fir(builder.foot(young),width*1.321,.126*sin(j*1.96),j+1)
			continue
		if j%5==0 and not open_river(region,at,width*2.61):
			builder.crag(at+ray*6.,width*1.87,width*1.81)
		# Stagger the tall trees along the crests, then grow lower
		# thickets between and below them. A changing corridor width
		# breaks up straight banks and leaves gaps to the mountains.
		var right:=ray.cross(Vector3.UP)
		var sun:=cos(angle*9.173)+.38*sin(angle*23.377)
		var total:=4 if j%2==0 else 3
		for k in total:
			var shift:=k*2.411+j*1.167
			var depth:=5.813+8.521*k+sin(shift*.862)*(1.487+2.571*k)
			var offset:=right*(.0 if k==0 else 7.864*cos(shift*1.471))
			var pos:=ray*(edge+depth)+offset
			var height:=9.84+1.879*k+1.983*sun+3.166*cos(shift*.719)
			if open_river(region,pos,3.65):continue
			builder.grove(pos,height,false)
			if k<2:
				for side:float in [-1.,1.]:
					var bush:=pos+right*(3.283*side)+ray*1.88*sin(shift+side)
					if open_river(region,bush,2.83):continue
					var size:=2.157+1.183*cos(4.86*shift+side)
					builder.scrub(bush,size,3*j+2*k+int(side))

static func headlands(builder:Builder,local:bool) -> void:
	# Keep the passage ahead and behind the traveller free. The outer
	# rocks of the flying set fit inside its existing sky sphere.
	for i in 9:
		var a:=float(i)*.203-.813
		var size:=builder.random.randf_range(2.06,4.67)
		var distance:=builder.random.randf_range(48.,59.) if local else builder.random.randf_range(173.,226.)
		for bank in [-1.,1.]:
			if (i==3 or i==4) and bank==1.:continue
			var foot:=Vector3(bank*cos(a)*distance,-1.21,sin(a)*distance)
			var scale:=1. if local else 3.4
			builder.crag(foot,size*scale*1.31,size*scale*builder.random.randf_range(.63,1.71))
			builder.crag(foot+Vector3(2.22,-.18,2.93)*scale,size*.71*scale,size*.69*scale)
	if local:return
	builder.bake("OuterCliffs")
	# Low leeward thickets shelter taller trees. Leave the central waves,
	# outer approach to the bridge and South March inlet completely open.
	for side:float in [-1.,1.]:
		for i in 17:
			var seed:=i+19*int(side)
			var a:=i*2.113+side*1.983
			var z:=(i-8.)*11.367+3.987*sin(a)
			var at:=Vector3(side*(118.461+11.969*cos(1.396*a)),.0,z)
			var height:=9.691+4.037*sin(.618*a)
			builder.palm(at,height,seed)
			if i%3!=1:
				builder.palm(at+Vector3(side*4.137,.0,3.116),height*.716,seed+3)
			var lee:=at+Vector3(side*(14.311+7.647*sin(3.156*a)),.0,-2.491)
			if builder.foot(lee).y>.691:
				builder.grove(lee,8.36+4.347*cos(a*1.637),false)
				builder.scrub(lee+Vector3(-side*4.145,.0,.917),2.391+cos(a*.939),seed)
				builder.scrub(lee+Vector3(-side*1.724,.0,3.441),3.173+cos(a*1.348),seed+3)
		builder.bake("SeaGroveEast" if side>.0 else "SeaGroveWest")

static func panels_for(region:String,level:int,land:Mesh=null) -> Array[ArrayMesh]:
	var detail:=clampi(level,0,1)
	# The two upper settings use the same crown templates at different
	# hillside resolutions. A rooted grove needs the matching hillside.
	var rooted:=region not in ["roofs","shoals"]
	var key:=region+str(level if rooted else detail)
	if meshes.has(key):
		var cached:Array[ArrayMesh]=meshes[key]
		meshes.erase(key)
		meshes[key]=cached
		return cached
	var builder:=Builder.new()
	if rooted and land and land.has_meta("ring_width"):
		builder.ground=land.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		builder.stride=land.get_meta("ring_width")
	if rooted:builder.cover.begin(region=="palace",region=="coast")
	builder.random.seed=3721+absi(region.hash())
	builder.detail=detail
	if region in CITY:city_blocks(builder,region)
	elif region in ["shoals","coast"]:headlands(builder,region=="shoals")
	else:woodland(builder,region)
	builder.bake()
	if rooted:builder.cover.finish(builder.panels[0])
	if meshes.size()>=4:meshes.erase(meshes.keys()[0])
	meshes[key]=builder.panels
	return meshes[key]

static func detail_for(group:MeshInstance3D,region:String,level:int,ground:Mesh=null) -> void:
	var panels:=panels_for(region,level,ground)
	group.mesh=panels[0]
	for i in range(1,panels.size()):
		var layer:=group.get_child(i-1) as MeshInstance3D if i<=group.get_child_count() else null
		if not layer:
			layer=MeshInstance3D.new()
			layer.name=panels[i].resource_name+str(i)
			layer.material_override=group.material_override
			layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(layer)
		layer.mesh=panels[i]

static func finish(reach:float,dusk:float,fire:=false) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=MATERIAL
	mat.set_shader_parameter("canopy",preload("res://mithila/space/art/earth.webp"))
	mat.set_shader_parameter("dusk",dusk)
	mat.set_shader_parameter("fire",1. if fire else .0)
	mat.set_shader_parameter("reach",reach)
	return mat

static func install(root:Node3D,region:String,level:int,dusk:float,fire:=false) -> MeshInstance3D:
	var group:=MeshInstance3D.new()
	group.name="DistantScenery"
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var reach:=74. if region in ["shoals","roofs"] else 128. if region=="palace" else 294. if region=="coast" else 223.
	group.material_override=finish(reach,dusk,fire)
	if region not in ["roofs","shoals"]:
		# District and film-set loading have already staged this atlas.
		group.material_override.set_shader_parameter("branches",load("res://mithila/space/art/road-sprays.webp"))
	detail_for(group,region,level,root.mesh if root is MeshInstance3D else null)
	root.add_child(group)
	return group

static func pose(x:float,y:float,z:float,yaw:float,scale:float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale),Vector3(x,y,z))

static func landmark_sites(region:String) -> Array:
	match region:
		"kosala":
			return [pose(-44.,-1.,-137.,.17,1.27),pose(42.,-1.,-134.,-.13,1.35),
				pose(120.,-1.,-19.,.42,1.12),pose(-115.,-1.,58.,.62,.97)]
		"mithila":
			return [pose(-52.,-1.,-134.,.33,1.42),pose(-69.,-1.,-128.,.13,.89),
				pose(117.,-1.,-53.,-.52,1.17),pose(114.,-1.,62.,.61,.91)]
		"lanka":
			return [pose(-53.,-1.,-130.,.21,1.19),pose(-31.,-1.,-134.,.29,1.74),
				pose(36.,-1.,-126.,-.23,1.13),pose(115.,-1.,-44.,-.42,1.42),
				pose(-117.,-1.,26.,.04,1.1),pose(109.,-1.,77.,.52,.92)]
		"roofs":
			return [pose(-13.,-6.23,-69.,.22,.71),pose(3.,-6.23,-71.,.07,1.13),
				pose(14.,-6.23,-66.,-.36,.57),pose(-43.,-6.23,-45.,.55,.81),
				pose(46.,-6.23,-36.,-.41,.94),pose(-48.,-6.23,-9.,.063,.66),
				pose(43.,-6.23,8.,.196,.813),pose(-8.,-6.23,36.,-.21,.89)]
		"saket":return [pose(-46.,-.43,-117.,.31,.797)]
	return []

static func landmarks(district,scenery,place:String) -> void:
	# Follow the landscape when it moves for a cutaway or is hidden indoors.
	var parent:MeshInstance3D=district.view.hills
	if not is_instance_valid(parent):return
	var mat:=finish(223.,minf(1.,district.view.pigments.sunset*1.59))
	if place in ["citygate","highlanes","nightwatch","fireescape","pushpaka"]:
		scenery.group(parent,"BeaconSpire",landmark_sites("lanka")).material_override=mat
		return
	var capital:bool=place in ["ayodhya","farewell","departure","bereft","homestreet","mothers","abhisheka"]
	var city:=capital or place in ["city","court","vigil"]
	var towers:=[]
	var streets:=[]
	if city:
		# Keep Janaka's court and the palace of Ayodhya legible through the
		# north gate. The two capitals have different silhouettes on approach.
		towers=landmark_sites("kosala" if capital else "mithila")
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://mithila/space/scenery/contact.gdshader")
		shade.set_shader_parameter("on_ledge",true)
		shade.set_shader_parameter("side_street",true)
		for side:float in [-1.,1.]:
			# The north, west and east streets lie more than a hundred
			# metres apart. Let the frustum reject each lane separately.
			var side_street:=[]
			for j in 6:
				side_street.append(pose(side*(77.3+1.9*cos(1.78*j)),.0,31.*(j-2.5),
					side*PI*.5+.117*sin(j),1.067+.13*sin(j*1.33+side)))
			var lane:MultiMeshInstance3D=scenery.group(parent,"OuterLane",side_street)
			lane.name="OuterLaneWest" if side<.0 else "OuterLaneEast"
			lane.material_override=mat
			scenery.group(lane,"LaneShade",side_street).material_override=shade
			for j in 4:
				streets.append(pose(side*(11.8+j*23.8),.0,-108.+2.21*sin(j),.094*cos(j),.91))
	else:
		# Low settlements on the far bank. Neither end of the river is blocked.
		var east:=1. if place in ["sarayu","ganga","prayaga","ingudi","messenger"] else -1.
		towers=[pose(east*46.,-.43,-117.,-.31*east,.797)]
		for j in 5:
			streets.append(pose(east*(11.+j*20.),-.17,-105.-1.72*cos(1.48*j),.18*sin(2.37*j),.827+.106*cos(j)))
	scenery.group(parent,"TempleCrest",towers).material_override=mat
	scenery.group(parent,"OuterLane",streets).material_override=mat

static func spires(parent:Node3D,scenery,burning:bool) -> void:
	# Stay outside all seven playable roofs, inside the raised night dome.
	scenery.group(parent,"BeaconSpire",landmark_sites("roofs")).material_override=finish(74.,.86,burning)
