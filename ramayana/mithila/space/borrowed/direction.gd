extends "res://mithila/space/dandaka/direction.gd"

func role(group,name:String) -> String:
	var aliases:Dictionary=group.walk.segment.get("roles",{})
	return aliases.get(name.to_lower(),name.to_lower())

func gather(group) -> Array:
	var names_here:Array=[]
	for row in group.walk.lines:
		var id:=role(group,row[0])
		if id in group.cast and id not in names_here:names_here.append(id)
	for id in [group.view.lead]+Array(group.companions):
		if id not in names_here and names_here.size()<4:names_here.append(id)
	return names_here

func change(group) -> void:
	super.change(group)
	var hero:=role(group,group.walk.lines[group.walk.line][0])
	if hero in names:
		speaker=hero
		if listener==speaker and names.size()>1:listener=names[0] if speaker!=names[0] else names[1]
