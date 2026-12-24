extends "res://mithila/space/dandaka/players.gd"

func _init() -> void:
	take=preload("res://mithila/space/borrowed/direction.gd").new()

func dress(id:String,world,props) -> void:
	if id=="sita" and props.w.area in ["opentothepeople","whatsitasaid","thefallenrise"]:
		var queen=world.actors[id]
		queen.name="Sita"
		WARDROBE.journey_silk(queen,"ayodhya")
		return
	if not props.w.segment.get("homecoming",false):
		super.dress(id,world,props)
		return
	# In Kosala the ferryman, the queen and Guha resume their own parts.
	# The brothers change out of bark only after handing back the sandals.
	var court:bool=props.w.segment.get("royal",false)
	var who=world.actors[id]
	if court and id in ["rama","lakshmana","sita"]:
		who.name=id.capitalize()
		if id=="sita":WARDROBE.journey_silk(who,"ayodhya")
	else:
		WARDROBE.outfit(id,world,props)
		if id=="bharata" and not court:WARDROBE.forest_clothing(who)
	var gear:Node3D=who.find_child("RiverKit",true,false)
	if gear:gear.hide()

func change_cast(first:=false) -> void:
	if not walk.target.has("company"):
		var companions_here:=[]
		for id in ["rama","lakshmana","sita"]:
			if id!=view.lead and id in cast:companions_here.append(id)
		walk.target.company=companions_here
	super.change_cast(first)
