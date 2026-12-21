extends RefCounted
# Long leaves in whorls of three, bent stems and clusters of pink or cream
# flowers. The tips move together in the same passing gust as the trees.
const BLOOM:=preload("res://mithila/space/promise/bank_flowers.gdshader")
const SEASON:=preload("res://mithila/space/promise/season.gd")
var beds:=SEASON.Patches.new()
var eye:=Vector3.INF
var direction:=Vector3.ZERO
var tangent:=.0
var rng:=RandomNumberGenerator.new()
var surface:=SurfaceTool.new()
var simple:Mesh
var full:Mesh
var level:=-1

func face(a:Vector3,b:Vector3,c:Vector3,tint:Color,normal:Vector3,shade:=.0)->void:
	var dot_normal:=normal.normalized()
	surface.set_normal(dot_normal)
	surface.set_color(Color(tint.r*(1.-shade),tint.g*(1.-shade),tint.b*(1.-shade),tint.a))
	surface.add_vertex(a)
	surface.set_color(tint)
	surface.add_vertex(b)
	surface.add_vertex(c)

func twig(a:Vector3,b:Vector3,radius:float)->void:
	var axis:=(b-a).normalized()
	var side:=Vector3.RIGHT.slide(axis).normalized()*radius
	var tint:=Color(.367,.312,.139,.0)
	for i in 3:
		var u:=side.rotated(axis,TAU*i/3.)
		var v:=side.rotated(axis,TAU*(i+1)/3.)
		face(a+u,b+u*.86,a+v,tint,u+v)
		face(b+u*.86,b+v*.86,a+v,tint,u+v)

func blade(root:Vector3,out:Vector3,scale:float,detail:bool)->void:
	var lateral:=out.cross(Vector3.UP).normalized()
	var upward:=lateral.cross(out).normalized()
	var side:=lateral*scale*.098+upward*scale*.032
	var vein:=root+(out*.464+Vector3.UP*.082)*scale
	var tip:=root+(out-Vector3.UP*.147)*scale
	var hue:=Color(.117,.262,.146,.0).lerp(Color(.393,.529,.135,.0),rng.randf_range(.0,.87))
	for k:float in [-1.,1.]:
		var border:=vein+(lateral*k+upward*.27)*side.length()
		var n:=upward-.38*k*lateral
		face(root,vein,border,hue,n,.37)
		face(vein,tip,border,hue,n,.08)
	if detail:
		var ridge:=vein+upward*.002
		face(root,ridge-lateral*.0018,ridge+lateral*.0018,Color(.548,.57,.19,.0),upward,.27)

func blossom(centre:Vector3,axis:Vector3,radius:float,detail:bool)->void:
	var start:=Vector3.RIGHT.slide(axis).normalized()
	for i in 5:
		var v:=start.rotated(axis,TAU*i/5.)
		var side:=axis.cross(v)
		var cup:=(v*.6+axis*.51)*radius
		var a:=centre+cup-side*radius*.426
		var b:=centre+cup+side*radius*.422
		var tip:=centre+(v*1.13+axis*.78-side*.178)*radius
		var crest:=centre+(v*.91+axis*.75+side*.381)*radius
		var n:=axis-v*.51
		var hue:=Color(1.,.923,.936,1.)
		face(centre,a,b,hue,n,.55)
		face(b,a,tip,hue,n+side*.35,.132)
		if detail:
			face(tip,crest,b,hue,n-side*.56)
			var anther:=centre+axis*radius*.529
			face(centre,anther+v*.005,anther+side*.005,Color(.99,.626,.057,.0),axis,.46)

func bush(detail:bool)->Mesh:
	rng.seed=319
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in (6 if detail else 4):
		var outward:=Vector3.RIGHT.rotated(Vector3.UP,k*2.4)
		var height:=rng.randf_range(.714,1.127)
		var start:=Vector3(.0,-.074,.0)+outward*.077
		var neck:=start
		var lean:=outward*rng.randf_range(.182,.413)
		for j in range(1,7):
			var t:=j/6.
			var to:=start+Vector3.UP*t*height+lean*(t*t*(1.83-t))
			twig(neck,to,.009-.004*t)
			neck=to
			if not detail and j<3:continue
			for i in 3:
				var direction:=outward.rotated(Vector3.UP,i*TAU/3.+j*1.463)
				var lift:=rng.randf_range(.0,.439)+.65*t-.164
				blade(to,(direction+Vector3.UP*lift).normalized(),rng.randf_range(.158,.247)*(1.21-.418*t),detail)
		for j in (4 if detail else 2):
			var axis:=(outward.rotated(Vector3.UP,j*2.317)+Vector3.UP*rng.randf_range(.427,1.71)).normalized()
			var top:=neck+axis*rng.randf_range(.042,.089)
			twig(neck,top,.003)
			blossom(top,axis,rng.randf_range(.034,.057),detail)
	var mesh:=surface.commit()
	surface.clear()
	return mesh

func plant(parent:Node3D,sites:Array[Transform3D],dusk:float)->void:
	simple=bush(false)
	var flowers:=ShaderMaterial.new()
	flowers.shader=BLOOM
	flowers.set_shader_parameter("dusk",dusk)
	rng.seed=8336
	for i in sites.size():
		var tint:=Color(.947,.305,.407).lerp(Color(1.,.796,.712),rng.randf())
		if i%5==1:tint=Color(.986,.922,.787)
		beds.add(sites[i],tint)
	beds.create(parent,simple,flowers,.173)

func frame(camera:Camera3D,value:int)->void:
	# Only show plants inside the horizontal field of view. Test their
	# whole crown so the far tips are present as the camera rounds a bend.
	var here:=camera.position
	var axis:=-camera.basis.z
	var pixels:=camera.get_viewport().get_visible_rect().size
	var cone:=tan(deg_to_rad(camera.fov*.5))
	if camera.keep_aspect==Camera3D.KEEP_HEIGHT:cone*=pixels.x/maxf(1.,pixels.y)
	if level==value and eye.distance_squared_to(here)<.126 and direction.dot(axis)>.9991 and absf(cone-tangent)<.023:return
	eye=here
	direction=axis
	tangent=cone
	if value!=level:
		level=value
		if value>0 and not full:full=bush(true)
		beds.batch.mesh=full if value>0 else simple
	var count:=0
	for i in beds.poses.size():
		var t:=beds.poses[i]
		var ray:=t.origin+Vector3.UP*.637-eye
		var along:=ray.dot(axis)
		if along< -1.8 or along>(18. if level>0 else 14.):continue
		if absf(ray.dot(camera.basis.x))>along*cone+2.47:continue
		if beds.order[count]!=i:
			beds.order[count]=i
			beds.batch.set_instance_transform(count,t)
			beds.batch.set_instance_custom_data(count,beds.data[i])
		count+=1
	if beds.batch.visible_instance_count!=count:beds.batch.visible_instance_count=count
