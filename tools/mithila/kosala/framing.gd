extends RefCounted
# Projection probes for Chapter II shots with physical story cues.
# These measure the active camera in the game, including any sight correction.
var frames:={}

func on_screen(w,point:Vector3) -> Vector2:
	return w.view.camera.unproject_position(point)/Vector2(w.view.viewport.size)

func joint(w,who,bone:String) -> Vector2:
	return on_screen(w,w.props.family.bind_point(who,bone,Vector3.ZERO))

func bharata(test,w) -> void:
	var mode:String=w.tasks.mode
	var beat=w.tasks.bharata
	var key:=mode+("-act" if beat.responding else "-look")
	if beat.age<.291 or frames.has(key):return
	if beat.responding and beat.elapsed<(.96 if mode=="disarm" else .411):return
	frames[key]=true
	var place:={}
	if mode=="halt":
		var column=w.props.fleet.column
		place.bharata=on_screen(w,w.hero.eye_position())
		place.hand=joint(w,w.hero,"hand_r")
		place.guard=on_screen(w,column.front*Vector3(.0,2.416,.0))
		place.standard=on_screen(w,column.banner.to_global(column.banner.get_aabb().get_center()))
		test.require(Rect2(.101,.164,.712,.602).has_point(place.bharata),"Bharata lost at riverbank")
		test.require(Rect2(.43,.12,.536,.662).has_point(place.guard) and Rect2(.5,.125,.464,.651).has_point(place.standard),"Troops outside the halt shot")
	elif mode=="grass":
		for i in 2:place[str(i)]=beat.points[i]/Vector2(w.size)
	elif mode=="disarm":
		var bows=w.props.ridge.arms.bows
		for i in 2:
			place[str(i)]=on_screen(w,bows[i].position)
			test.require(Rect2(.084,.177,.832,.742).has_point(place[str(i)]),"Weapons left the shot")
	print("  BHARATA ",key," ",place)

func trial(test,w) -> void:
	var mango=w.props.palace.mango
	if w.line==3:
		test.require(not w.guide.memories[0].visible and not w.guide.memories[1].visible,"Mango controls over the blessing")
		return
	if w.line_clock<.27:return
	var expected:int=w.line+1 if w.line<2 else 0
	var tag:="court-"+str(w.line)
	if not frames.has(tag):
		test.require(mango.piece.is_visible_in_tree(),"Branch missing from chamber")
		var view:int=mini(1,w.line)
		if w.touch:
			var button:Button=w.guide.memories[view]
			test.require(button.visible and button.size.y>=85.,"Hidden look control")
			button.pressed.emit()
		else:
			var e:=InputEventKey.new()
			e.pressed=true
			e.keycode=KEY_A if view==0 else KEY_D
			w.handle(e)
		test.require(mango.choice==expected,"Look command lost")
		frames[tag]=true
		return
	if expected==0 or w.line_clock<.91 or frames.has(tag+"-done"):return
	var point:Vector3=mango.piece.global_position if w.line==0 else w.view.actors.dasharatha.eye_position()
	var focus:=on_screen(w,point)
	test.require(Rect2(.31,.166,.382,.514).has_point(focus),"Mango story points outside the view")
	print("  COURT ",tag," ",focus)
	frames[tag+"-done"]=true

func sample(test,w) -> void:
	if w.passage=="king":
		trial(test,w)
		return
	var key:String=w.passage+"/"+str(w.line)
	if key not in ["home/1","wife/3","meeting/2","meeting/3","meeting/4"]:return
	var t:float=w.line_clock/maxf(.25,w.line_time)
	var num:=floori(t*8.)
	if num<=0 or num>=8:return
	var tag:=key+"-"+str(num)
	if frames.has(tag):return
	frames[tag]=true
	var cast=w.view.actors
	var focus:={}
	if key=="wife/3":
		var jewel=w.props.family.jewel
		focus.eye=on_screen(w,cast.sita.eye_position())
		focus.lotus=on_screen(w,jewel.jewel.global_position)
		focus.wrist=joint(w,cast.sita,"hand_r")
		test.require(Rect2(.19,.107,.63,.572).has_point(focus.eye),"Sita outside frame")
		test.require(Rect2(.143,.214,.733,.571).has_point(focus.lotus),"Lotus hidden by captions")
	elif key=="home/1":
		var roof=w.props.street.roof
		focus.roof=on_screen(w,roof.ROOF)
		focus.worker=on_screen(w,cast.dipika.eye_position())
		focus.sita=on_screen(w,cast.sita.eye_position())
		if num in [4,5,6]:
			test.require(Rect2(.21,.17,.593,.572).has_point(focus.roof),"Flowered roof outside the view")
	else:
		for person in ["rama","bharata","lakshmana","shatrughna","sita"]:
			var actor=cast[person]
			focus[person]=on_screen(w,actor.eye_position())
			if person=="lakshmana" or person=="rama":focus[person+"_torso"]=joint(w,actor,"spine_03")
		focus.right=joint(w,cast.rama,"hand_r")
		focus.left=joint(w,cast.rama,"hand_l")
		if key=="meeting/2":
			test.require(focus.lakshmana_torso.x<.017,"Extra torso behind Bharata")
			test.require(maxf(focus.right.y,focus.left.y)<.781,"Hands under the caption")
			test.require(focus.rama.distance_to(focus.bharata)>.143,"Brothers overlap")
	print("  FRAME ",tag," ",focus)
