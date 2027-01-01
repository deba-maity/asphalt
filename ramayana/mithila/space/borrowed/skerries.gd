extends RefCounted

const AIR=preload("res://mithila/space/scenery/skerries.gdshader")
# x, z, width, height, departure from a radial view. The western arch
# catches the morning light. Two staggered rows at the east break up the
# opposite view on the return. Both approaches to Lanka remain open.
const OUTER:={
	"ReefCliff":[[-54.2,24.7,1.24,.973,-.23],[52.8,-37.2,1.251,1.157,.34],
		[54.6,35.1,.858,.682,.71]],
	"ReefSpit":[[-47.8,-26.1,.927,1.184,.11],[46.8,11.3,.984,.913,-.319],
		[54.58,-8.37,1.471,.874,2.147]],
	"ReefEye":[[-50.2,-4.31,1.058,1.081,.026],[48.18,51.2,.809,.931,-.135]],
	"ReefNeedle":[[-44.71,52.6,.811,.824,.16],[-46.3,-51.13,1.044,.793,-.131],
		[-61.3,-12.07,.881,1.126,.721],[46.5,-22.6,1.064,.758,.635],[64.15,23.04,1.14,1.051,.141]]
}
const SHELVES:={
	# Local x, z and the two radii of each tidal ledge. In particular the
	# opening in ReefEye must have moving blue water through its centre.
	"ReefCliff":[Vector4(.31,.307,6.419,4.718),Vector4(-.641,3.411,5.126,2.34)],
	"ReefSpit":[Vector4(-.083,.387,6.947,4.669),Vector4(-4.021,-1.813,3.28,2.131)],
	"ReefEye":[Vector4(-4.917,-.484,3.521,3.564),Vector4(4.821,.0,3.572,3.812)],
	"ReefNeedle":[Vector4(-.091,-.081,3.659,2.471),Vector4(-.97,2.246,3.866,1.426)]
}
const HEIGHTS:={"ReefCliff":7.17,"ReefSpit":2.263,"ReefEye":4.532,"ReefNeedle":7.31}
const RESOLUTION:=192
const SIDE:=156.
static var reef_map:ImageTexture
static var tidal_edges:Image

static func shelf(mask:Image,at:Vector2,axes:Vector2,yaw:float,height:float) -> void:
	var pitch:=SIDE/RESOLUTION
	var shade:=Vector2(.47,-.771)*height*.647
	var centre:=(at/SIDE+Vector2.ONE*.5)*RESOLUTION
	var width:=ceili((maxf(axes.x,axes.y)+shade.length()+4.4)/pitch)
	var turn:=Transform2D(yaw,Vector2.ZERO)
	var scale:=minf(axes.x,axes.y)
	for i in range(-width,width+1):
		for j in range(-width,width+1):
			var k:=Vector2i(centre)+Vector2i(i,j)
			if k.x<0 or k.y<0 or k.x>=RESOLUTION or k.y>=RESOLUTION:continue
			var delta:=(Vector2(k)+Vector2.ONE*.5-centre)*pitch
			var edge:=((turn*delta/axes).length()-1.)*scale
			var shadow:=((turn*(delta-shade)/axes).length()-1.)*scale
			var c:=mask.get_pixelv(k)
			c.r=maxf(c.r,1.-smoothstep(-1.45,4.13,edge))
			c.g=maxf(c.g,1.-smoothstep(-.849,1.647,shadow))
			mask.set_pixelv(k,c)

static func shallows() -> ImageTexture:
	if reef_map:return reef_map
	# Make one shared 72 KiB mask. Red carries the surf profile and green
	# describes the lee shadow. Both stay still when the water scrolls.
	tidal_edges=Image.create_empty(RESOLUTION,RESOLUTION,false,Image.FORMAT_RG8)
	for id in OUTER:
		for row in OUTER[id]:
			var p:=Vector2(row[0],row[1])
			var yaw:float=atan2(-p.x,-p.y)+row[4]
			for shoal:Vector4 in SHELVES[id]:
				var offset:Vector2=Vector2(shoal.x,shoal.y).rotated(-yaw)*row[2]
				var axes:=Vector2(shoal.z,shoal.w)*float(row[2])
				shelf(tidal_edges,p+offset,axes,yaw,float(HEIGHTS[id])*float(row[3]))
	reef_map=ImageTexture.create_from_image(tidal_edges)
	return reef_map

static func shoal_copy() -> Image:
	# Three watch stations add local shelves. Do not read an image back
	# from the graphics card, or leave a shelf behind on the next flight.
	if not tidal_edges:shallows()
	return tidal_edges.duplicate() as Image

static func install(parent:Node3D,scenery,water:ShaderMaterial) -> ShaderMaterial:
	var ink:=ShaderMaterial.new()
	ink.shader=AIR
	ink.set_shader_parameter("mineral",scenery.material.get_shader_parameter("mineral"))
	# Shared with the walkable woodline and staged before every voyage.
	ink.set_shader_parameter("branches",load(preload("res://mithila/space/assets.gd").SPRAYS))
	ink.set_shader_parameter("foam_map",water.get_shader_parameter("foam_map"))
	ink.set_shader_parameter("evening",water.get_shader_parameter("evening"))
	ink.set_shader_parameter("sea_level",parent.global_position.y)
	water.set_shader_parameter("reef_mask",shallows())
	for id in OUTER:
		for side:float in [-1.,1.]:
			var poses:=[]
			for row in OUTER[id]:
				if side*row[0]<.0:continue
				var at:=Vector3(row[0],.0,row[1])
				var orientation:=Basis(Vector3.UP,atan2(-at.x,-at.z)+row[4])
				var shape:=orientation.scaled(Vector3(row[2],row[3],row[2]))
				poses.append(Transform3D(shape,at))
			if not poses.is_empty():
				var land:MultiMeshInstance3D=scenery.group(parent,id,poses)
				land.material_override=ink
				land.extra_cull_margin=.211
	return ink
