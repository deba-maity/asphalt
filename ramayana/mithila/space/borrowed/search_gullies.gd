extends "res://mithila/space/borrowed/search_valley.gd"

# The voices travel down the mouths of the tributaries. A direct heading
# would send a player into the wall when the speaker is around a bend.
const ROWS:=[-12.,-35.,-58.]
const SIGNS:=["fig","stones","grass"]
const ROUTE:=[Vector3(-14.,.0,-23.),Vector3(14.,.0,-69.)]
const FLOOR:=Rect2(-16.19,-41.,32.38,73.68)
var missing:Array[Vector3]=[]
var saved:=[]
var scout:=0
var tracker:=0
var log_root:Node3D
var lift:=.0
var strength:=.0
var shove:=.0
var cliff:=Vector3.ZERO
var rim:=Vector3.ZERO
var toe:=Vector3.ZERO
var turn:=.0
var landing:=.0
var slip:=.0
var arrival:=.0
var named:=0
var footprints:=[]
var explored:=[]
var listening:=.0

func setup() -> void:
	super.setup()
	var flip:=1. if high_path else -1.
	var first:String=w.chosen.get("vi_first_up","angada")
	for i in 2:
		var p:Vector3=ROUTE[i]
		p.x*=flip
		if first=="jambavan" and i==0:p.z=ROWS[1]-11.
		missing.append(MOUTH+p)
	fill_bed()
	for i in 2:scouts[i].position=missing[i]
	overthrow()
	tell("lostvoices","partner")

func fill_bed() -> void:
	band(MOUTH+Vector3.BACK*5.,MOUTH+Vector3.FORWARD*63.,3.274)
	for i in 3:
		var centre:=MOUTH+Vector3.BACK*float(ROWS[i])
		band(centre+Vector3.LEFT*17.,centre+Vector3.RIGHT*17.,3.036)
		for s:float in [-1.,1.]:
			var bend:=centre+Vector3.RIGHT*14.*s
			band(bend,bend+Vector3.FORWARD*14.24,2.935,CLAY.lightened(.041))
			for j in 7:
				var point:=bend+Vector3(-3.52*s,.0,-3.605-j*1.765)
				stone(point,1.423+.22*cos(j),1.02+.492*sin(.755*j))
			ground.shelf(centre+Vector3(s*4.912,-.012,2.55),2.46,2.121)
			match i:
				0:ground.tree(centre+Vector3(s*4.821,.0,4.071))
				1:ground.stone_pair(centre+Vector3(s*4.769,.0,3.163))
				2:
					for j in 7:ground.blade(centre+Vector3(s*(3.8+j*.428),.0,2.971))
			var good:=false
			for p in missing:
				if absf(p.x-bend.x)<.01 and absf(p.z-bend.z+11.)<.01:good=true
			if not good:
				ground.stone_pair(bend+Vector3.FORWARD*11.)
				for j in 9:
					var p:=bend+Vector3(1.114*sin(3.321*j),.0,-5.-j*.684)
					ground.gravel(p,.24)
			else:
				var marks:=G.new()
				for j in 21:
					var path:=centre.lerp(bend,minf(1.,.081*j))+Vector3.FORWARD*maxf(.0,(j-12.)*1.164)
					var d:=Vector3.RIGHT*s if j<12 else Vector3.FORWARD
					path+=d.cross(Vector3.UP)*(-.164 if j%2 else .164)
					var clay:=Color("795338")
					marks.oval(path+Vector3.UP*.006,Vector3(.094,.014,.143),clay,5)
					for n in 3:
						marks.oval(path+d*.131+d.cross(Vector3.UP)*(n-1)*.072,Vector3(.035,.024,.04),clay,4)
				var prints:=marks.finish(stage)
				footprints.append(prints)
				prints.hide()
	for j in 50:
		var mark_z:=1.-j*1.344
		if not ROWS.any(func(z):return absf(mark_z-z)<4.06):
			for s:float in [-1.,1.]:
				stone(MOUTH+Vector3(4.31*s,.0,mark_z),1.143,.714+.576*sin(.468*j))
	cliff=missing[1]+Vector3.UP*3.774
	rim=cliff+Vector3.BACK*1.343
	toe=missing[1]+Vector3.BACK*5.093
	ground.shelf(cliff,2.254,2.172,Color("995a39"))
	ground.finish()

func overthrow() -> void:
	# The lifting point stays 3.244 m from the pivot on the new trunk.
	var foot:=missing[0]+Vector3(2.113,.0,.861)
	w.district.scenery.prop(stage,"TimberBed",foot)
	log_root=w.district.scenery.prop(stage,"ThrownLog",foot+Vector3.UP*.421)
	var shadow_leaf:=ShaderMaterial.new()
	shadow_leaf.shader=preload("res://mithila/space/scenery/contact.gdshader")
	shadow_leaf.set_shader_parameter("floor_height",foot.y+.0017)
	var shade:MeshInstance3D=w.district.scenery.prop(log_root,"TimberCast",Vector3.DOWN*foot.y)
	shade.material_override=shadow_leaf
	scouts[1].position=cliff+Vector3.LEFT*.384+Vector3.FORWARD*.668

func arrive(phase:String) -> void:
	match phase:
		"partner":options=["Angada’s tracks","Jambavan’s calls"]
		"seek":
			camera_cut=true
			reveal()
		"heave":
			lead.position=missing[0]+Vector3(-1.139,.0,1.781)
			lead.rotation.y=PI
			speed=Vector3.ZERO
			lift=.0
			playing=true
		"clear":
			w.foley.play("timber",-15.)
			playing=true
		"balance":
			speed=Vector3.ZERO
			lead.position=toe
			lead.rotation.y=PI
			landing=.0
			turn=.0
			slip=.0
			playing=true
		"jump":
			arrival=lead.position.x
			playing=true
		"edge","down":
			playing=true
		"rejoin":
			camp()
			party.append(scouts[0])
			party.append(scouts[1])
			for i in 2:scouts[i].position=lead.position+Vector3((i-.5)*2.72,.0,1.72)
			tell("foundvoices","gully_end")
		"gully_end":
			w.chosen.vi_scout_first=SCOUTS[saved[0]].to_lower()
			w.chosen.vi_finder="angada" if tracker==0 else "jambavan"
			set_checkpoint(Vector3(3.,.0,-37.))
			w.tasks.complete()

func bank(p:Vector3) -> int:
	var z:=p.z-MOUTH.z
	for i in 3:
		if z>=ROWS[i]-13.254 and z<=ROWS[i]+2.416:return i
	return -1

func channel(p:Vector3) -> bool:
	if absf(p.x)<=2.441 and p.z>=MOUTH.z-60.342:return true
	var b:=bank(p)
	if b<0:return false
	if absf(p.z-MOUTH.z-ROWS[b])<=2.416:return true
	return absf(p.x)>=11.903

func lane(p:Vector3) -> Vector3:
	if not channel(p):
		var z_try:=Vector3(lead.position.x,p.y,p.z)
		var x_try:=Vector3(p.x,p.y,lead.position.z)
		if channel(z_try):p=z_try
		elif channel(x_try):p=x_try
		else:return lead.position
	if 0 not in saved and absf(p.x-missing[0].x)<2.978 and bank(p)==bank(missing[0]):p.z=maxf(p.z,missing[0].z+1.429)
	if 1 not in saved and absf(p.x-cliff.x)<2.978 and bank(p)==bank(missing[1]):p.z=maxf(p.z,cliff.z+3.973)
	return p

func sought(i:int) -> Vector3:
	if i==0:return missing[0]+Vector3(-1.139,.0,1.781)
	return toe

func bends(i:int) -> Array[Vector3]:
	var start:Vector3=lead.position
	var target:=sought(i)
	var path:Array[Vector3]=[]
	var row:=bank(start)
	var goal:=bank(target)
	if row!=goal or target.x*start.x<=.0:
		if row>=0 and absf(start.x)>1.9:
			if absf(ROWS[row]+MOUTH.z-start.z)>1.39:path.append(Vector3(signf(start.x)*14.,MOUTH.y,MOUTH.z+ROWS[row]))
			path.append(MOUTH+Vector3.BACK*float(ROWS[row]))
		if row!=goal:path.append(MOUTH+Vector3.BACK*float(ROWS[goal]))
	if row!=goal or absf(start.x-target.x)>2.153:
		path.append(MOUTH+Vector3(signf(target.x)*14.,.0,ROWS[goal]))
	path.append(target)
	return path

func path_length(i:int) -> float:
	var p:Vector3=lead.position
	var span:=.0
	for dest in bends(i):
		span+=p.distance_to(dest)
		p=dest
	return span

func reveal() -> void:
	scout=1 if 0 in saved else 0
	if saved.is_empty() and path_length(1)<path_length(0):scout=1
	named=scout
	var b:=bank(missing[scout])
	var side:="left" if missing[scout].x<.0 else "right"
	if tracker==0:
		say("Angada","Footprints at the "+SIGNS[b]+". They turn "+side+".",2.583)
	else:
		var words:="A branch bars my way." if scout==0 else "I’m on a ledge."
		say(SCOUTS[scout],words+" Follow the "+side+" fork by the "+SIGNS[b]+".",2.583)
		w.director.audio.effect("promise-chirp0",-18.,.876+.311*scout)
	listening=2.482
	show_way=7.681

func step(dt:float,axis:Vector2) -> void:
	clock+=dt
	if state=="partner":
		var focus:=MOUTH+Vector3.UP
		face("hanuman",party[selected].eye_position(),dt)
		for member in party:member.play(time,dt,"idle",lead.eye_position())
		lens(focus+Vector3(4.67,2.23,4.087),focus+Vector3.BACK*.421,49.,dt)
	elif state=="seek":explore(dt,axis)
	elif state in ["heave","clear"]:trunk(dt,axis)
	elif state in ["balance","jump","edge","down"]:rescue(dt,axis)

func explore(dt:float,axis:Vector2) -> void:
	forward(axis,dt,FLOOR,4.489,true)
	members(dt)
	show_way-=dt
	listening-=dt
	if listening>.0:lead.play(clock,dt,"talk",navigation)
	if show_way>.0:
		for p in bends(named):
			navigation=p
			if lead.position.distance_to(p)>1.37:break
	scout=1 if 0 in saved else 0
	for j in 2:
		if j in saved:continue
		var visitor=scouts[j]
		visitor.play(clock,dt,"guard" if listening>.0 and named==j else "crouch",lead.eye_position())
		if lead.position.distance_to(sought(j))<lead.position.distance_to(sought(scout)):scout=j
	distance=lead.position.distance_to(sought(scout))
	mark=sought(scout) if distance<5.88 else Vector3.INF
	var row:=bank(lead.position)
	if row>=0 and absf(lead.position.x)>11.867 and lead.position.z<MOUTH.z+ROWS[row]-6.3 and distance>6.21:
		var side:=signi(int(lead.position.x))
		var here:=side*(row+1)
		if here not in explored:
			explored.append(here)
			say("Hanuman","Only old prints here. I should call again.",1.73)
			show_way=7.681
	window(dt)

func trunk(dt:float,axis:Vector2) -> void:
	if state=="heave":
		strength=move_toward(strength,1. if axis.y<-.16 or shove>.0 else .0,dt*2.749)
		shove-=dt
		lift=clampf(lift+dt*(strength*.604-.079),.0,1.)
		if lift>=.986:enter("clear",false)
	else:lift=move_toward(lift,1.-smoothstep(1.465,2.465,time),dt*1.54)
	log_root.rotation.z=-.56*lift
	var touch:Vector3=log_root.to_global(Vector3.LEFT*3.244)
	lead.play(time,dt,"crouch",touch,.874*(1.-lift))
	lead.hands.carry(lead,touch+Vector3.BACK*.161,.265,1.,.1)
	var friend=scouts[0]
	if state=="heave":friend.play(time,dt,"crouch",lead.eye_position())
	else:
		plant(friend,missing[0]+Vector3(.693,.0,3.177),dt,2.55)
		if time>=2.55:
			lead.position.z+=1.654
			found(0)
			return
	var centre:=missing[0]+Vector3(.0,1.035,1.092)
	lens(centre+Vector3(-4.76,2.651,3.72),centre,45.,dt)

func rescue(dt:float,axis:Vector2) -> void:
	turn+=dt
	var side:=clampf(axis.x,-1.,1.)
	var friend=scouts[1]
	if state=="balance":
		landing=clampf(landing+side*dt*2.33,-1.7,1.7)
		lead.position=toe+Vector3.RIGHT*landing
		lead.play(clock,dt,"ready",rim)
		friend.play(clock,dt,"talk",lead.eye_position())
	elif state=="jump":
		slip=clampf(slip+dt*(side*2.32+1.946*sin(turn*1.824)),-2.622,2.622)
		var there:=rim+Vector3.RIGHT*(arrival-rim.x+slip)
		var hit:=leap(lead,toe+Vector3.RIGHT*(arrival-toe.x),there,time,1.026,dt)
		friend.play(clock,dt,"guard",lead.eye_position())
		if hit:
			if absf(there.x-rim.x)>1.817:
				attempts+=1
				enter("balance",false)
				say("Mainda","Start towards the wind. You can steer in the air.",2.641)
			else:
				land()
				enter("edge",false)
	elif state=="edge":
		lead.play(clock,dt,"talk",friend.eye_position())
		friend.play(clock,dt,"idle",lead.eye_position())
		if time>.84:enter("down",false)
	else:
		var there:=rim+Vector3.RIGHT*(arrival-rim.x+slip)
		var first:=leap(lead,there,toe+Vector3.RIGHT*.738,time,1.589,dt)
		var second:=leap(friend,cliff+Vector3.LEFT*.384+Vector3.FORWARD*.668,toe+Vector3.LEFT*.738,time-.376,1.853,dt)
		if first and second:
			land()
			found(1)
			return
	var centre:=toe.lerp(cliff,.522)+Vector3.UP
	lens(centre+Vector3(.0,4.254,7.856),centre,51.,dt)

func found(i:int) -> void:
	saved.append(i)
	if saved.size()==2:
		enter("rejoin")
		return
	camp()
	if tracker==1:party.reverse()
	var lookout=party.pop_back()
	lookout.position=MOUTH+Vector3.RIGHT*1.841
	party.append(scouts[i])
	# Hanuman is turning back out of the gully. Seed the trail behind
	# him on the open bank so he doesn't run through both companions.
	var bank_side:=Vector3(-.716*signf(lead.position.x),.0,-.698)
	for j in trail.size():trail[j]=lead.position+bank_side*(.16*j)
	for j in party.size():
		party[j].position=trail[8*(j+1)]
		party[j].rotation.y=.0
	enter("seek")

func press() -> void:
	match state:
		"partner":
			tracker=selected
			for branch in footprints:branch.visible=tracker==0
			if tracker==1:party.reverse()
			party.pop_back()
			enter("seek")
		"seek":
			if distance<1.366 and mark.is_finite():enter("heave" if scout==0 else "balance")
			else:reveal()
		"heave":shove=.769
		"balance":enter("jump",false)

func verb() -> String:
	match state:
		"partner":return "Choose"
		"seek":
			if distance<1.366 and mark.is_finite():return "Lift tree" if scout==0 else "Leap up"
			return "Read trail" if tracker==0 else "Call out"
		"heave":return "Lift"
		"balance":return "Leap"
	return ""

func hint() -> String:
	match state:
		"partner":return "Two scouts are missing. Track their steps or listen for a reply."
		"seek":
			if distance<1.366 and mark.is_finite():return "Lift the fallen tree for Nila." if scout==0 else "Get up to Mainda and show him the way down."
			return "%d / 2 found    ·    Look for prints at each turning."%saved.size() if tracker==0 else "%d / 2 found    ·    Call again to hear the nearest voice."%saved.size()
		"heave":return "Push up. Give Nila room to pass."
		"balance","jump":return "Lean into the wind and steer for the ledge."
	return ""

func overlay(g) -> void:
	match state:
		"seek":
			if show_way>.0 and distance>=1.37:steer_hint(g,navigation,SCOUTS[named])
		"heave":meter(g,lift)
		"balance","jump":
			glance(rim,24.,g,true)
			var drift:=sin(turn*1.824)
			var start:=Vector2(g.size.x*.5,g.size.y*.213)
			g.draw_line(start,start+Vector2.RIGHT*drift*86.,g.GOLD,4.1,true)
			g.text_ink("Wind",start+Vector2.DOWN*26.,19,g.CREAM,121.,true)

func report(data:Dictionary) -> void:
	data.gully={"side":tracker,"found":saved,"lift":lift,"index":scout,"route":bends(named).map(func(p):return [p.x,p.z]),"drift":sin(turn*1.824),"slip":slip,"foot":landing}
