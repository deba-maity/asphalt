extends SceneTree
# Store the off-line lighting bake as a mipmapped texture on import.
func _initialize() -> void:
	var args:=OS.get_cmdline_user_args()
	var pixels:=FileAccess.get_file_as_bytes(args[0])
	var width:=roundi(sqrt(float(pixels.size())*.25))
	var height:=width
	if args.size()>2:
		width=int(args[2])
		height=width/2
	if width*height*4!=pixels.size():
		quit(2)
		return
	var tex:=Image.create_from_data(width,height,false,Image.FORMAT_RGBA8,pixels)
	var status:=tex.save_webp(args[1],true,.953)
	print("Branch atlas ",width," x ",height," ",status)
	quit(status)
