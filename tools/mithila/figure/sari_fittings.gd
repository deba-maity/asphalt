extends "../cast/movement.gd"
# Fifth capture argument selects the cut used by the household wardrobe.
# Use Malini's body with road and Sita's with janaka as the source scenes.
func delivery(actor:Actor,scene:String,rate:int,_interrupt:bool) -> void:
	var costume:=OS.get_cmdline_user_args()[4]
	actor.sari.cut(costume)
	actor.sari.warm=false
	if scene=="road":
		walk(actor,rate)
	else:
		performance(actor,scene,rate)
