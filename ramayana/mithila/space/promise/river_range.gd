extends RefCounted

# The old firing point was in the arch. Keep the invitation there, but
# move the whole line of fire beyond the east pier. Nothing crosses it.
const WEAVE=preload("res://mithila/space/dandaka/carving.gd")
const SHIFT:=Vector3(12.72,.0,.0)
const LINE:=Vector3(12.72,.0,78.)
const STOP:=Vector3(13.32,3.157,62.38)
const HALF:=5.11
const CLAY:=Color("83472a")
const WICKER:=Color("bf894e")
const GRASS:=Color("68763c")
const WOOD:=Color("6e3d24")

static func mound(parent:Node3D) -> void:
	var mesh:=WEAVE.new()
	var left:=STOP.x-HALF-.33
	var wide:=HALF*2.+.66
	# Packed earth retained by willow hurdles. The near face is at STOP.z.
	for j in 13:
		var t:=j/12.
		var x:=left+wide*t
		var h:=3.35+.19*sin(1.96*j)
		var p:=Vector3(x,.0,STOP.z-.023)
		mesh.rod(p,p+Vector3.UP*h,.062,.049,WOOD,8)
		for side:float in [1.,-1.]:
			var v:=p+Vector3.RIGHT*side*.09
			mesh.rod(v,v+Vector3.UP*(h-.122),.026,.018,WICKER,5)
		if j==12:break
		var dx:=Vector3.RIGHT*wide/12.
		for k in 8:
			var foot:=p+Vector3.UP*.41*k-Vector3.BACK*.073
			var head:=foot+Vector3.UP*.415
			var soil:=CLAY.lightened(.034*sin(j*.56+k*13.37))
			mesh.section(foot,foot+dx,head+dx,head,soil.darkened(.12),soil)
			for n in 3:
				var y:=foot+Vector3(.0,n*.06,.081)
				mesh.rod(y,y+dx,.028,.031,WICKER.darkened(.19*n),6)
		var edge:=p+Vector3(.0,3.27,-.091)
		var far:=p+Vector3.FORWARD*2.74
		mesh.section(edge,edge+dx,far+dx,far,GRASS,CLAY)
		for i in 7:
			var blade:=edge+dx*i/7.
			mesh.rod(blade,blade+Vector3(.049,.173+.129*sin(i+j),-.173),.048,.0,GRASS,4)
	for t in [0.,1.]:
		var v:=Vector3(left+t*wide,.0,STOP.z-.091)
		mesh.section(v,v+Vector3.UP*3.27,v+Vector3.FORWARD*2.74,v+Vector3.FORWARD*1.77,CLAY,CLAY.darkened(.34))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	mat.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	mesh.finish(parent).material_override=mat
