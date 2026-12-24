extends RefCounted

# A spatial choice on the dusk return. The afternoon route and all the
# original checkpoint numbers survive. A player who already reached
# Dasharatha on an older save is never sent back to light the street.
const WOOD=preload("res://mithila/space/promise/woodwork.gd")
const BRAZIER:=Vector3(3.,1.35,-30.)

const CONTACT:=Vector3(.0,.049,.0)
const WAYS:=["avenue","market"]
const STREET_Z:=[-30.,-6.,18.,42.,54.]
const DEPART:=-.232
const TAKE:=1.36
const END:=2.41
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var family:=preload("res://mithila/space/kosala/family.gd").new()
var taper:Node3D
var glow:MeshInstance3D
var light:MeshInstance3D
var active:=false
var old:=false
var lamp:=BRAZIER
var age:=.0

var guarded:=false
var lit:=false
var contact:=INF
var gap:=.0
var thumb_gap:=.0
var grip_fit:=preload("res://mithila/space/promise/first_string.gd").new()

var row:=0
var place:=.0

func configure(rows:Array,progress:Dictionary) -> void:
	var old_leg:int=int(progress.get("leg",0)) if progress.get("area","")=="vigil" else 0
	var path:String=progress.get("choices",{}).get("vigil","")
	old=old_leg>=5 and path not in WAYS
	if old:return
	var options:Array=[]
	for i in 2:
		var name:String=WAYS[i]
		var lantern:=BRAZIER+Vector3.LEFT*22.*i
		options.append({"step":2,"x":lantern.x-.92,"z":lantern.z,
			"title":"The broad avenue" if i==0 else "The flower market",
			"action":"Light the avenue lamps" if i==0 else "Light the market lamps",
			"fork":"Choose the avenue or the flower market",
			"scene":"","task":name,"piece":"Ring","person":""})
	rows.insert(2,{"step":2,"options":options})
	if path in WAYS:choose(rows,path)

# At dusk the two stallholders stay beside the flower stalls. Leave
# the lane between the taper and the gate open for the procession.
func clear_lane(layout:Dictionary) -> void:
	if old:return
	for person:Array in layout.crowd:
		if person.size()<7 or absf(person[1]+26.05)>.021:continue
		for offset:float in [.0,-22.]:
			if absf(person[0]-offset-6.5)<.02:
				person[4]=offset+3.97
				person[5]=-26.87

func choose(rows:Array,path:String) -> void:
	place=.0 if path=="avenue" else -22.
	lamp=BRAZIER+Vector3.RIGHT*place
	for entry in rows:
		# Meet him at the gate, then escort him via the street he saw
		# from outside. Janaka meets the party by the north arcade.
		if entry.step==6:
			entry.x=22. if path=="avenue" else -22.
			entry.z=48.
			entry.action="Lead him past the garlands" if path=="market" else "Show him the open stalls"
		elif entry.step==8:
			entry.x=.0
			entry.z=.0

func build(w) -> void:
	if old:return
	if w.step_id()>=5:
		w.district.lanterns.street=place
		var passed:int=clampi(int(w.chosen.get("lights",1)),1,5)
		if w.step_id()>=6:passed=5
		ignite(w,passed)
	if w.step_id()>2:return
	var stick:=WOOD.new()
	stick.beam(Vector3(-.094,0.,.0),Vector3(.293,.0,.0),.012,WOOD.OAK)
	for i in 4:
		var x:=.049*i-.072
		stick.beam(Vector3(x,0.,.0),Vector3(x+.016,0.,.0),.014,WOOD.BRASS)
	stick.beam(Vector3(.296,.0,.0),Vector3(.326,.0,.0),.026,WOOD.COPPER)
	stick.beam(Vector3(.313,.0,.0),Vector3(.352,.0,.0),.014,WOOD.ROPE)
	taper=stick.finish(w.district.root)
	taper.name="Taper"
	taper.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	taper.hide()
	light=MeshInstance3D.new()
	light.mesh=w.district.lanterns.wick.mesh
	light.material_override=w.district.lanterns.ink
	light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	taper.add_child(light)
	light.scale=Vector3.ONE*.71
	glow=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(.86,.86)
	glow.mesh=quad
	glow.material_override=w.district.flicker
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	taper.add_child(glow)

func ignite(w,to:int) -> void:
	while row<to:
		w.district.wicks.append([place,STREET_Z[row]])
		row+=1
	w.chosen.lights=row

func start(w) -> void:
	choose(w.rows,w.chosen.vigil)
	w.district.lanterns.street=place
	active=true
	age=.0
	w.phase="kindle"
	w.interact_lock=.27
	var body=w.hero
	body.position=lamp+Vector3(-.764,-lamp.y,.0)
	body.rotation.y=PI*.5
	body.stop()
	w.view.manual_camera=false
	w.view.hold()
	w.view.resume_render()
	taper.show()
	w.guide.refresh()

func shield() -> void:
	guarded=true

func restore() -> void:
	hands.restore()
	family.restore()

func hint() -> String:
	if lit:return "Watch for the lights down the street."
	if guarded:return "The flame is out of the wind."
	return "Cup your hand to keep the flame alive."

func frame(w,dt:float) -> void:
	# Approach the lit taper from the sheltered side. Wait only for the
	# player's gesture. The same interaction works by tap, key and pad.
	restore()
	if guarded:
		age+=dt
		w.director.directed_seconds+=dt
	else:
		age=minf(.68,age+dt)
		if age<.68:w.director.directed_seconds+=dt
	var body=w.hero
	var cover:=smoothstep(.66,1.08,age)*(1.-smoothstep(1.72,END,age))
	var lower:=smoothstep(1.02,TAKE,age)
	var release:=smoothstep(1.63,END,age)
	var steady:=.0 if w.director.profile.reduce_motion else (1.-cover)*sin(w.clock*8.73)*.024
	var raise:=smoothstep(.0,.58,age)
	body.walk(Vector3.ZERO,dt,w.paths.LIMITS,w.clock,{},.0,lamp)
	w.acting.update(dt)
	var mechanics=family.body(body)
	mechanics.bow(.087+.116*lower-.08*release)
	var protect:=lamp+Vector3(-.111,.053,-.164)
	hands.touch(body,true,protect,Vector3.UP,Vector3.RIGHT-.314*Vector3.FORWARD,cover,.324)
	var tip:=lamp+CONTACT+Vector3(-.112,.123+.41*(raise-1.)+steady,.154+steady)*(1.-lower)+Vector3(-.27,-.314,.092)*release
	var axis:=Vector3(.941,-.174-.29*lower+.38*release,-.218).normalized()
	var grip:=tip-axis*.352
	var err:float=hands.touch(body,false,grip,axis,Vector3.RIGHT+.47*Vector3.UP-.39*Vector3.FORWARD,.92+.08*raise,1.064)
	var pivot:Vector3=hands.slot(body,false).position
	var held_angle:=axis
	if pivot.distance_to(tip)>.28:held_angle=pivot.direction_to(tip)
	var finger:Vector3=body.rig.to_global(grip_fit.tip(body.rig))
	var near:=pivot+held_angle*clampf((finger-pivot).dot(held_angle),-.041,.041)
	var pad:=grip_fit.press_thumb(body,mechanics,near+near.direction_to(finger)*.019,.853+.147*raise)
	if age>=TAKE and age<1.63:thumb_gap=maxf(thumb_gap,(pad-pivot).slide(held_angle).length())
	taper.transform=Transform3D(Basis(Quaternion(Vector3.RIGHT,held_angle)),pivot)
	var ember:Vector3=taper.to_global(Vector3.RIGHT*.352)
	light.global_transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.716),ember)
	glow.global_position=ember+Vector3.UP*.052
	if age>=TAKE and age<=1.63:
		contact=minf(contact,ember.distance_to(lamp+CONTACT))
		gap=maxf(gap,err)
	if age>=TAKE and not lit:
		lit=true
		ignite(w,2 if w.chosen.get("welcome","")=="lamps" else 1)
		w.director.audio.effect("promise-arrival",-19.)
	if age>=END:
		finish(w)
		return
	var focus:=lamp+Vector3(-.388,.043,.0)
	var eye:=focus+Vector3(.577,.212,1.796)
	w.view.frame(eye,focus,37.6,dt,true)
	w.view.sync_shadow("rama")
	w.district.crowd.direct(true)
	w.district.effects(dt,w.crossing,w.step_id())
	w.guide.refresh()
	w.view.render(dt)

func finish(w) -> void:
	if not active:return
	active=false
	restore()
	taper.hide()
	if not lit:
		lit=true
		ignite(w,2 if w.chosen.get("welcome","")=="lamps" else 1)
	w.district.crowd.direct(false)
	w.hero.stop()
	w.hero.rotation.y=DEPART
	w.view.recenter()
	w.view.frame_orbit(w.hero.position,.0,true)
	w.phase="roam"
	w.complete_objective()
	w.message_for("Your father is at the south gate. The lamps mark his road.",3.74)

func approach(w) -> void:
	if old or w.step_id()!=5 or row==0 or row>=STREET_Z.size():return
	if w.hero.position.z<float(STREET_Z[row])-9.87:return
	ignite(w,row+1)
	if row in [3,5] and w.paths.clear_floor(w.at()):
		w.checkpoint_pos=w.at()
		w.return_heading=.0
		w.checkpoint()

# The coloured path follows the lit lane until the garlands. Someone
# cutting through the arcade can still head directly to the gate.
func trail(w,goal:Vector2) -> PackedVector2Array:
	var here:Vector2=w.at()
	if not old and w.step_id()==5 and place<0. and here.y<46. and here.x< -9.:
		var arch:=Vector2(place,48.)
		var street:PackedVector2Array=w.paths.route(here,arch)
		var turn:PackedVector2Array=w.paths.route(arch,goal)
		if street.size()>1 and turn.size()>1:
			street.append_array(turn.slice(1))
			return street
	return w.paths.route(here,goal)
