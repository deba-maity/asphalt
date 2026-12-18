extends SceneTree
# Use the game’s own font metrics, including fallback shaping on the
# title, journal, action banner and touch captions.
var font:Font
var problems:=0
var tested:=0

func _initialize() -> void:
	call_deferred("begin")

func measure(text:String,pixels:int,width:float,rows:int,where:String) -> void:
	var actual:=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,width,pixels)
	var max_size:=font.get_height(pixels)*rows+float(rows)
	var single:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x
	tested+=1
	if actual.y>max_size or rows==1 and single>width:
		print("TEXT ",where," size ",single," wrapped ",actual," available ",width," x ",max_size,"   ",text)
		problems+=1

func begin() -> void:
	font=ThemeDB.fallback_font
	var dialogue:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala.json"))
	var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/kosala-ways.json"))
	for key:String in dialogue:
		for line:Array in dialogue[key]:
			measure(line[1],21,621.,3,"journal/"+line[2])
			measure(line[1],23,704. if key.begins_with("walk_") else 924.,4,"dialogue/"+line[2])
	for name:String in book.areas:
		var area:Dictionary=book.areas[name]
		measure("On the road   ·   "+area.name,24,621.,1,"page/"+name)
		for item:Dictionary in area.legs:
			for task:Dictionary in item.get("options",[item]):
				measure(task.title,20,315.,1,"objective/"+name)
				measure(task.action,22,519.,1,"action/"+name)
				measure(task.action,20,343.,3,"map/"+name)
	print("Checked ",tested," strings, ",problems," outside their bounds")
	quit(1 if problems else 0)
