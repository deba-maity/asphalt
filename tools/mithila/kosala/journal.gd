extends SceneTree

# Measure every actual journal cue with the game's font, including the
# illustrated pages and the middle of a scene where only some lines exist.
func _initialize() -> void:
	var checked:=0
	var worst:=INF
	for file in ["kosala","dandaka"]:
		var book=JSON.parse_string(FileAccess.get_file_as_string("res://voices/"+file+".json"))
		var journal=load("res://mithila/space/kosala/chronicle.gd").new()
		var font:=ThemeDB.fallback_font
		for enlarged in [false,true]:
			journal.enlarged=enlarged
			var px:int=journal.body_size()
			for key in book:
				for through in range(1,book[key].size()+1):
					var n:=0
					journal.pages.clear()
					journal.add_scene({"book":book},key,through,key)
					for page in journal.pages:
						for i in page.lines.size():
							var text:String=page.lines[i][1]
							var area:=font.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,621.,px)
							var limit:=457.
							if key=="trio":limit=269.
							if key=="captains":limit=225.
							if key=="fabric" and page.lines.size()<=2:limit=336.
							if i+1<page.lines.size():limit=journal.speaker_y(i+1)-font.get_ascent(21 if enlarged else 18)
							var bottom:float=journal.body_y(i)-font.get_ascent(px)+area.y
							var gap:float=limit-bottom
							worst=minf(worst,gap)
							if gap<0. or area.y>font.get_height(px)*3.+.11 or page.lines[i][2]!=book[key][n][2]:
								print("FAIL ",page.lines[i][2]," enlarged=",enlarged," bottom=",bottom," gap=",gap," height=",area.y," max=",font.get_height(px)*3)
								journal.free()
								quit(1)
								return
							checked+=1
							n+=1
					if n!=through:
						print("FAIL cue count ",key)
						journal.free()
						quit(1)
						return
		journal.free()
	print("PASS journal layout cues=",checked," narrowest gap=",worst)
	quit()
