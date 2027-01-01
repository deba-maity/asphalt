extends RefCounted

# Match the actual distant trees and skyline in each view. A compact field
# in hillside space follows the entire district into a cutaway. None of
# these contacts are attached to the hero, the streets or the fighting area.
const WIDTH:=352
static var discs:Dictionary={}
var light:Image
var resolution:=1.

func begin(local:bool,seaward:=false) -> void:
	light=Image.create_empty(WIDTH,WIDTH,false,Image.FORMAT_RGBA8)
	light.fill(Color.BLACK)
	resolution=2. if local else .625 if seaward else 1.

static func disc(radius:int) -> Image:
	if discs.has(radius):return discs[radius]
	var width:=radius*2+1
	var mask:=Image.create_empty(width,width,false,Image.FORMAT_RGBA8)
	for j in width:
		for i in width:
			var d:=Vector2(i-radius,j-radius).length()/radius
			var amount:=.828*(1.-smoothstep(.27,.987,d))
			mask.set_pixel(i,j,Color(1.,1.,1.,amount))
	discs[radius]=mask
	return mask

func stamp(centre:Vector2,r:float) -> void:
	var size:=clampi(roundi(r*resolution),2,23)
	var pixel:=Vector2i((centre*resolution).round())+Vector2i.ONE*(WIDTH/2-size)
	var stamp_size:=Vector2i.ONE*(2*size+1)
	# Keep a black border so the field always samples as clear on the
	# cliffs beyond the city, even with a bilinear footprint.
	if pixel.x<=0 or pixel.y<=0 or pixel.x+stamp_size.x>=WIDTH or pixel.y+stamp_size.y>=WIDTH:return
	light.blend_rect(disc(size),Rect2i(Vector2i.ZERO,stamp_size),pixel)

func cast(at:Vector3,r:float,h:float) -> void:
	if not light:return
	var centre:=Vector2(at.x,at.z)
	var tail:=Vector2(.504,-.864)*minf(h*.839,r*1.872)
	stamp(centre,1.467*r)
	stamp(centre+tail*.489,1.31*r)
	stamp(centre+tail,1.167*r)

func finish(mesh:ArrayMesh) -> void:
	light.convert(Image.FORMAT_R8)
	light.generate_mipmaps()
	mesh.set_meta("bluffshade",ImageTexture.create_from_image(light))
	light=null
