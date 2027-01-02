extends RefCounted

# A rolling perimeter behind the playable paths. The river can still run
# uninterrupted through a gap at either end of every open channel.
const BOUNDS:=preload("res://mithila/space/promise/paths.gd").LIMITS
const RIDGE:=preload("res://mithila/space/promise/woodline.gdshader")
var rng:=RandomNumberGenerator.new()
var channels:Array=[]
var sea_drop:=false
var open_coast:=false
var river_bend:=false
var edge_vertices:=0
var strength:=1.
var turn:=.0
var crown:Array[Transform3D]=[]
var crowns:=PackedColorArray()
var leaves:Array[Transform3D]=[]
var shrubs:=PackedColorArray()

func run(root:Node3D,grove,layout:Dictionary,soil:Texture2D,extended:=false)->void:
	channels=layout.water
	river_bend=extended
	sea_drop=layout.get("sea_drop",false)
	open_coast=layout.get("open_coast",false)
	if open_coast:channels=[[channels[0][0],198.]]
	if layout.get("siege_inlet",false):
		# The Setu crosses the southern waterway behind Suvela. Keep
		# the inland tree line on the two headlands beside the strait.
		channels=channels.duplicate()
		channels.append([30.,198.])
	var name_key:String=grove.locale
	strength=1.29 if name_key in ["ridge","rain"] else (.71 if name_key in ["sarayu","ford"] else 1.)
	rng.seed=772371+absi(name_key.hash())
	turn=rng.randf_range(.0,TAU)
	var ridge:=SurfaceTool.new()
	ridge.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The short sides include the corners. All four start below the level
	# field so there is no terrain seam under a low camera.
	for side in [-1.,1.]:
		bank(ridge,Vector2(side,.0),Vector2(.0,1.),82.,30.,74)
		bank(ridge,Vector2(.0,side),Vector2(1.,.0),86.,23.,72)
	if name_key=="rain" and not sea_drop:floodplain(ridge)
	var earth:=ShaderMaterial.new()
	earth.shader=RIDGE
	earth.set_shader_parameter("soil",soil)
	earth.set_shader_parameter("evening",grove.evening)
	var bluff:=MeshInstance3D.new()
	bluff.mesh=ridge.commit()
	bluff.layers|=4
	bluff.material_override=earth
	bluff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bluff)
	var models:=forms()
	plant(root,models[0],grove.canopy,crown,crowns)
	plant(root,models[1],grove.canopy,leaves,shrubs)

# The floodplain beyond the monsoon reach cannot be entered from the
# playable shore. The old abrupt cut left a ruler-straight shelf visible
# all the way across the water. Continue it into the hills with three
# low spits, clumps of roots, and islands of taller sal behind them.
func spit(x:float)->float:
	var bank:float=channels[0][0]
	return bank+2.33+2.41*sin(.127*x+turn)+.93*cos(.458*x)+.46*sin(.871*x+turn)+.19*cos(2.558*x)

func spit_top(x:float,depth:float)->float:
	var fold:=1.77+.75*sin(.279*x-.5)+.34*sin(.642*x+.316*depth+turn)+.11*cos(2.52*x)
	var top:=fold*smoothstep(.0,5.68,depth)+.53*smoothstep(.03,.79,depth)-.361
	var hill:=rise(Vector2(x,spit(x)-depth))
	return lerpf(top,hill,smoothstep(8.3,15.,depth))

func floodplain(shelf:SurfaceTool)->void:
	const STEPS:=146
	const ROWS:=[-.7,.0,.39,.85,1.81,3.32,4.82,7.4,10.9,15.3]
	var stride:=ROWS.size()
	var first:=edge_vertices
	edge_vertices+=(STEPS+1)*stride
	for i in STEPS+1:
		var x:=lerpf(-74.,74.,float(i)/STEPS)
		for row in stride:
			var depth:float=ROWS[row]
			var dx:=x+.177*sin(.44*x+1.561*row)
			var point:=Vector3(dx,spit_top(dx,depth),spit(dx)-depth)
			var slope:=Vector3(spit_top(dx-.511,depth)-spit_top(dx+.511,depth),1.022,spit_top(dx,depth+.511)-spit_top(dx,depth-.511)).normalized()
			shelf.set_uv(Vector2(point.x,point.z))
			shelf.set_color(Color(.87,.0,.0,smoothstep(.1,1.61,depth)))
			shelf.set_normal(slope)
			shelf.add_vertex(point)
			if i==0 or row==0:continue
			var k:=first+i*stride+row
			for v in [k-stride-1,k-stride,k,k,k-1,k-stride-1]:shelf.add_index(v)
		if i==STEPS:continue
		var fringe:=.5+.5*sin(.293*x+turn)
		if rng.randf()<.76+.21*fringe:
			var depth:=rng.randf_range(.57,3.82)
			var base:=Vector3(x,spit_top(x,depth)-.194,spit(x)-depth)
			var height:=rng.randf_range(.55,1.23)*(.65+.54*fringe)
			var scale_at:=Vector3(.92+.26*height,height,1.296)
			leaves.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(scale_at),base))
			shrubs.append(Color(.0,.19+.62*fringe,rng.randf_range(.12,.81),.0))
		if i%3!=0 or rng.randf()>.73+.21*fringe:continue
		var step:=rng.randf_range(2.94,7.45)
		var h:=rng.randf_range(.34,.94)*(.76+.53*fringe)
		var root:=Vector3(x,spit_top(x,step)-.49,spit(x)-step)
		var pose:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(h*1.13,h,h))
		crown.append(Transform3D(pose,root))
		crowns.append(Color(.0,rng.randf_range(.23,.87),.24+.58*fringe,.0))

func coast(z:float)->float:
	var factor:=1.
	for band:Array in channels:
		var delta:=maxf(float(band[0])-z,z-float(band[1]))
		factor=minf(factor,smoothstep(-.18,3.37,delta))
	return factor

func channel_lip(p:Vector2)->float:
	# RiverReachBanks carries the channel past this near ridge. Leave
	# shore trees above the lip, never in the middle of the current.
	if river_bend:
		var gap:=1.
		for band:Array in channels:
			var delta:=maxf(float(band[0])-p.y,p.y-float(band[1]))
			var slope:=7.53+.93*sin(.215*p.x+turn)+.49*cos(.473*p.x)
			gap=minf(gap,smoothstep(.38,slope,delta))
		return gap
	if sea_drop:return coast(p.y)
	# The river runs into the distance beyond the playable span. A bend
	# under a stand of trees hides the two exposed ends of the water mesh.
	var curve:=2.1*sin(.291*p.y+turn)+1.62*cos(.35*p.y)-.71*sin(.56*p.y)
	return maxf(coast(p.y),smoothstep(56.,73.,absf(p.x)+curve))

func rise(p:Vector2)->float:
	var q:Vector2=p.abs()-BOUNDS.end
	var v:=maxf(q.x*.061,q.y*.081)
	var winds:=sin(p.x*.119+p.y*.041+turn)+.74*cos(p.y*.124-p.x*.052+turn)
	var t:=clampf(v+.044*winds,.0,1.)
	var rim:=smoothstep(.016,1.,t)
	var ledge:=.59*sin(p.x*.484+p.y*.345)+.37*cos(.438*p.y+turn)
	var lip:=channel_lip(p)
	var base:=-.317-8.*(1.-lip) if sea_drop else -.317
	# The inlet can fall to -0.65 at the trough of a wave. Continue
	# the submerged part of the perimeter below the whole swell.
	if open_coast:base-=1.19*(1.-lip)
	return base+(2.72+1.37*winds+1.15*strength+ledge)*rim*strength*lip

func position(p:Vector2)->Vector3:
	return Vector3(p.x,rise(p),p.y)

func bank(rock:SurfaceTool,outer:Vector2,along:Vector2,span:float,width:float,steps:int)->void:
	var edge:Vector2=outer*BOUNDS.end
	const ROWS:=9
	var start:=edge_vertices
	edge_vertices+=(steps+1)*(ROWS+1)
	for i in steps+1:
		var s:float=lerpf(-span,span,float(i)/steps)
		var line:=edge+s*along
		for j in ROWS+1:
			var p:=line+outer*(width*float(j)/ROWS-.1)
			var point:=position(p)
			rock.set_uv(p)
			var tx:=rise(p-Vector2(.74,0))-rise(p+Vector2(.74,0))
			var tz:=rise(p-Vector2(0,.74))-rise(p+Vector2(0,.74))
			rock.set_normal(Vector3(tx,1.48,tz).normalized())
			rock.set_color(Color(.0,.0,.0,smoothstep(2.,9.,outer.dot(p-edge))))
			rock.add_vertex(point)
			if i*j==0:continue
			var k:=start+i*(ROWS+1)+j
			for index in [k-ROWS-2,k-1,k,k,k-ROWS-1,k-ROWS-2]:rock.add_index(index)
		if i==steps:continue
		# Three offset layers with clusters and clearings. Keep the plants
		# rooted on their own slope even as the ridge rolls away from us.
		var space:=3.41+1.54*cos(.188*s+turn)
		for row in 3:
			var t:=float(row)+rng.randf()
			var p:Vector2=line+outer*(space+width*.288*t)+along*rng.randf_range(-1.44,1.44)
			if channel_lip(p)<.46:continue
			var base:=position(p)
			var sun:=rng.randf()
			var group:=.5+.5*sin(s*.171+turn+t*.414)
			if row!=0 or rng.randf()<.53:
				var h:=rng.randf_range(.71,1.47)*(.79+.576*group)*(.92+t*.096)
				var w:=h*rng.randf_range(.65,1.178)
				var pose:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(w,h,w))
				crown.append(Transform3D(pose,base-Vector3.UP*.59))
				crowns.append(Color(.0,sun,minf(1.,group*.453+sun*.543),float(i%2)))
			if row<2:
				var bush:=rng.randf_range(.76,1.58)
				var growth:=Vector3(1.4+bush,bush*.92,1.82+bush*.276)
				leaves.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(growth),base-Vector3.UP*.36))
				shrubs.append(Color(.0,sun,.43*group+.31*sun,.0))

func plant(root:Node3D,model:ArrayMesh,ink:ShaderMaterial,poses:Array[Transform3D],dyes:PackedColorArray)->void:
	var mass:=MultiMesh.new()
	mass.transform_format=MultiMesh.TRANSFORM_3D
	mass.use_custom_data=true
	mass.use_colors=true
	mass.mesh=model
	mass.instance_count=poses.size()
	for i in poses.size():
		mass.set_instance_transform(i,poses[i])
		mass.set_instance_color(i,Color.WHITE)
		mass.set_instance_custom_data(i,dyes[i])
	var stand:=MultiMeshInstance3D.new()
	stand.multimesh=mass
	stand.layers|=4
	stand.material_override=ink
	stand.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(stand)

# Four faces of a tapering stem and layered sprays from the same atlas
# as the playable trees. One copy of each mesh per district.
func forms()->Array[ArrayMesh]:
	var trunk:=SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var split:=Vector3(.12,3.04,.21)
	stem(trunk,Vector3.ZERO,split,.217)
	for k in 5:
		var axis:=Vector3.FORWARD.rotated(Vector3.UP,float(k)*2.4)
		var top:=split+axis*(1.354 if k<4 else .177)+Vector3.UP*(1.77 if k<4 else 3.253)
		stem(trunk,split,top,.126)
		for j in 6:
			var angle:=j*2.37+k*1.38
			var ray:=axis.rotated(Vector3.UP,angle)
			var offset:=ray*(1.63 if j<3 else 1.)+Vector3.UP*(.26 if j<3 else 1.533)
			var plane:=ray.cross(Vector3.UP).normalized()*1.68
			# Adjacent foliage leans at different inclinations so the
			# canopy has a broken edge in silhouette and in overhead shots.
			spray(trunk,top-Vector3.UP*.73,top+offset,plane+Vector3.UP*.64*sin(angle),16,k==4)
	var cover:=SurfaceTool.new()
	cover.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 9:
		var ray:=Vector3.FORWARD.rotated(Vector3.UP,k*2.39)
		var origin:=ray*.224
		var end:=origin+ray*.68+Vector3.UP*(1.141+.64*sin(.72*k))
		spray(cover,origin,end,ray.cross(Vector3.UP)*.87,22,k>4)
	return [trunk.commit(),cover.commit()]

func stem(tree:SurfaceTool,a:Vector3,b:Vector3,r:float)->void:
	var axis:=(b-a).normalized()
	var side:=axis.cross(Vector3.RIGHT).normalized()
	tree.set_color(Color(.61,.238,.0,29./255.))
	tree.set_uv(Vector2(.5,.5))
	for j in 4:
		var u:=side.rotated(axis,j*PI*.5)
		var v:=side.rotated(axis,(j+1)*PI*.5)
		tree.set_normal((u+v).normalized())
		for p in [a+u*r,a+v*r,b+v*r*.522,a+u*r,b+v*r*.522,b+u*r*.522]:
			tree.add_vertex(p)

func spray(tree:SurfaceTool,a:Vector3,b:Vector3,half:Vector3,tile:int,lit:bool)->void:
	var launch:=(b-a).normalized()
	tree.set_normal((launch+Vector3.UP*.721).normalized())
	for uv:Vector2 in [Vector2.DOWN,Vector2.ONE,Vector2.ZERO,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT]:
		var tip:=1.-uv.y
		tree.set_color(Color(.72 if lit else .49,(.563 if lit else .317)+.414*tip,.165+.65*tip,tile/255.))
		tree.set_uv(uv*.972+Vector2.ONE*.014)
		tree.add_vertex(a.lerp(b,tip)+half*(uv.x*2.-1.)*(.59+.41*tip))
