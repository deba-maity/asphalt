extends RefCounted
# Rama can go round each flight along the verge, or cut straight through
# the gap between flights. Every line has a saved approach and a real roll.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const CUTS:=[Vector2(-4.963,-12.6),Vector2(4.963,-19.81),Vector2(-4.963,-26.93)]
const START:=Vector2(5.419,-6.51)
const RAMP:=-30.182
const TOP:=-33.574
const HALF:=6.117
const CLEAR:=3.571
const LOOSE:=1.144
const LAND:=1.829
const REPEAT:=3.174
const EDGE:=1.389
var feet:=START
var anchor:=START
var line:=0
var timer:=.0
var flying:=false
var landed:=false
var released:=0
var resolved:=0
var dodged:=0
var lost:=0
var next_step:=.0
var clearance
var progress:float:
	get:return timer/LAND

func deck(s) -> void:
	var work:=FORM.new()
	# A sloping stack of planks is continuous with the reed platform. Three
	# beams carry the sloped planks so they read from either side.
	for i in 24:
		var a:=i/24.
		var b:=(i+.973)/24.
		var z0:=lerpf(RAMP,TOP,a)
		var z1:=lerpf(RAMP,TOP,b)
		var left:=1.587+.044*sin(1.482*i)
		var right:=1.581+.031*cos(1.412*i)
		var lower:=Vector3(-left,a*s.HILL.y,z0)
		var upper:=Vector3(right,b*s.HILL.y,z1)
		var tint:=Color("8e522c").lightened(.047*(i%4))
		work.section(lower,Vector3(right,lower.y,z0),upper,Vector3(-left,upper.y,z1),tint,tint.lightened(.112))
		for side:float in [-1.,1.]:
			var x:=right if side>0. else -left
			var edge:=Vector3(x,a*s.HILL.y,z0)
			var end:=Vector3(x,b*s.HILL.y,z1)
			work.section(edge,end,end-Vector3.UP*.114,edge-Vector3.UP*.114,tint.darkened(.3),tint.darkened(.49))
	for offset:float in [-1.273,-.638,.0,.638,1.273]:
		work.rod(Vector3(offset,-.087,RAMP),Vector3(offset,s.HILL.y-.121,TOP),.113,.109,Color("67381e"))
		work.rod(Vector3(offset,.0,TOP),Vector3(offset,s.HILL.y-.138,TOP),.09,.09,Color("4b2917"))
	work.finish(s.crest)
	s.shade(Vector3(.0,.0,(TOP+RAMP)*.5),Vector2(4.166,4.427),s.crest)

func enter(s,saved:Dictionary) -> void:
	line=clampi(int(saved.get("line",0)),0,CUTS.size())
	var z:float=START.y if line==0 else CUTS[line-1].y-1.662
	anchor=Vector2(clampf(float(saved.get("side_mm",5419))*.001,-HALF,HALF),z)
	s.lead_as("rama")
	clearance=s.w.hero.walk_clearance
	s.w.hero.walk_clearance=null
	s.w.acting.showing("lakshmana",false)
	s.shield.hide()
	s.crest.show()
	s.state="advance"
	s.age=.0
	s.volley.multimesh.visible_instance_count=36
	restart(s)
	s.w.view.has_shown=false

func restart(s) -> void:
	feet=anchor
	var hero=s.w.hero
	hero.stop()
	hero.position=s.ORIGIN+flat(feet)
	hero.rotation.y=PI
	hero.roll_until=-1.
	begin(s)

func begin(s) -> void:
	timer=.0
	flying=false
	landed=false
	s.volley.hide()

func flat(at:Vector2) -> Vector3:return Vector3(at.x,.0,at.y)

func path_box(s,rolling:bool) -> Rect2:
	var end:float=RAMP+.047 if rolling or absf(feet.x)>EDGE else s.HILL.z
	var start:=START.y+.47 if line==0 else anchor.y+.292
	var bound:=EDGE if feet.y<RAMP else HALF
	return Rect2(Vector2(s.ORIGIN.x-bound,s.ORIGIN.z+end),Vector2(bound*2.,start-end))

func evade(s,raw:Vector2) -> void:
	if s.recover>.0 or feet.y<=RAMP or s.w.interact_lock>.0:return
	var v:=flat(raw) if raw.length()>.17 else Vector3.FORWARD
	var hero=s.w.hero
	if hero.start_roll(v,path_box(s,true),s.w.clock):
		s.w.director.audio.effect("promise-tumble",-11.)
	elif hero.brace_until>s.w.clock:s.w.message_for("No room. Bracing.",.96)

func point(i:int) -> Vector3:
	var side:=signf(CUTS[line].x)
	var x:=side*lerpf(-HALF,CLEAR,float(i%12)/11.)
	return Vector3(x,.0,CUTS[line].y+(floori(i/12.)-1)*.692)

func flight(s,dt:float,old:Vector2,rolled:bool) -> void:
	var prior:=timer
	timer+=s.w.tasks.warning(dt,timer/LOOSE)
	if prior<.164 and timer>=.164:s.w.director.audio.effect("bow-creak",-16.)
	if timer<LOOSE:return
	if not flying:
		s.volley.show()
		released+=1
		flying=true
		s.w.director.audio.effect("promise-flight",-12.)
	var f:=clampf((timer-LOOSE)/(LAND-LOOSE),.0,1.)
	for j in 36:
		var end:=point(j)-Vector3.UP*.077
		var start:=end+Vector3(.479*sin(j*2.891),7.41,-13.86)
		var pos:=start.lerp(end,f)+Vector3.UP*1.362*sin(PI*f)
		var slope:=Vector3.UP*1.362*PI*cos(PI*f)
		var axis:=Basis(Quaternion(Vector3.DOWN,(end-start+slope).normalized()))
		s.volley.multimesh.set_instance_transform(j,Transform3D(axis,pos))
	if timer>=LAND and not landed:
		landed=true
		resolved+=1
		s.w.foley.play("timber",-11.)
		# Compare the position at impact with the same marks used for the
		# visible shafts. A pressed button alone never grants immunity.
		var at:=old.lerp(feet,clampf((LAND-prior)/maxf(timer-prior,.001),.0,1.))
		var distance:=INF
		for j in 36:distance=minf(distance,flat(at).distance_squared_to(point(j)))
		if distance<.613*.613:
			if rolled or s.w.hero.rolling:dodged+=1
			else:
				s.missed+=1
				lost+=1
				s.recover=1.127
				s.w.foley.play("breath",-11.)
	if timer>=REPEAT:begin(s)

func step(s,raw:Vector2,dt:float) -> void:
	var hero=s.w.hero
	var old:=feet
	var rolled:bool=hero.rolling
	var wish:=flat(raw.limit_length(1.))
	if line==CUTS.size() and feet.y<=RAMP and wish.z<-.37:
		wish.x=clampf(-feet.x*1.821,-.84,.84)
	hero.walk(wish*(2.463 if feet.y<RAMP else 4.27),dt,path_box(s,false),s.w.clock)
	var local:Vector3=hero.position-s.ORIGIN
	feet=Vector2(local.x,local.z)
	hero.position.y=s.HILL.y*clampf((feet.y-RAMP)/(TOP-RAMP),.0,1.)
	if feet.distance_to(old)>.0001:
		s.w.director.played_seconds+=dt
		next_step-=dt
		if next_step<=.0 and not hero.rolling:
			if feet.y<RAMP:s.w.foley.play("timber",-21.)
			else:s.w.director.audio.effect("leaf-step",-21.)
			next_step=.226 if feet.y>RAMP else .321
	if line<CUTS.size():
		flight(s,dt,old,rolled)
		if s.recover<=.0 and feet.y<CUTS[line].y-1.671:
			line+=1
			anchor=Vector2(feet.x,CUTS[line-1].y-1.662)
			begin(s)
			s.save()
	if line<CUTS.size():
		s.ring(flat(CUTS[line]),feet.x*signf(CUTS[line].x)>CLEAR+.55,1.04)
	else:
		s.ring(Vector3(.0,.05,RAMP+.5) if feet.y>=RAMP else s.HILL,true,1.074)
	var delta:=smoothstep(-28.5,-33.417,feet.y)
	var focus:Vector3=hero.position+Vector3(-feet.x*.236,.893,-1.657)
	var camera:Vector3=hero.position+Vector3(-feet.x*.186,3.841-delta*1.25,5.391)
	s.w.view.frame(camera,focus,48.6,dt,false,false)
	if line==CUTS.size() and feet.y<=s.HILL.z+.326 and absf(feet.x)<.56 and not hero.rolling:
		hero.stop()
		hero.walk_clearance=clearance
		s.marker.hide()
		s.volley.hide()
		s.raise_bow()
		s.save()

func recommended() -> Vector2:
	if line<CUTS.size():
		var across:Vector2=CUTS[line]-feet
		if feet.x*signf(CUTS[line].x)<4.583:return Vector2(across.x,.0)
		return Vector2(across.x,across.y-2.84)
	if feet.y>=RAMP and absf(feet.x)>.647:return Vector2(-feet.x,.0)
	return Vector2(-feet.x,-5.)

func hud(s,ui) -> void:
	if s.recover>.0:
		ui.header("An arrow reached Rama","Try the clear edge or roll through the flight.")
		return
	if line>=CUTS.size():
		ui.header("Rama   ·   The timber ramp","Go up the planks for a clear shot.")
	else:
		var goal:Vector2=CUTS[line]
		var direction:="left" if goal.x<.0 else "right"
		ui.header("Rama   ·   Reach high ground   %d / 3"%(line+1),"Take the "+direction+" edge or roll through the flight.")
		var tint:=Color("ffb33e") if not s.w.director.profile.contrast else Color("ffeb52")
		var f:=clampf(timer/LAND,.0,1.)
		var zone:=PackedVector2Array()
		for i in [0,11,35,24]:
			zone.append(ui.projected(s.ORIGIN+point(i)+Vector3.UP*.042))
		if not landed:
			ui.draw_colored_polygon(zone,Color(tint,.125+.23*f))
			zone.append(zone[0])
			ui.draw_polyline(zone,Color("382018"),6.14,true)
			ui.draw_polyline(zone,tint,3.16,true)
			for j in 6:
				var place:=zone[0].lerp(zone[1],(j+.5)/6.)
				ui.diamond(place,6.+f*4.,tint,true)
			var left:=Vector2(28.,119.)
			ui.draw_line(left,left+Vector2.RIGHT*512.,ui.INK,7.)
			ui.draw_line(left,left+Vector2.RIGHT*512.*(1.-f),tint,5.)
	if s.w.touch:ui.piloting()
