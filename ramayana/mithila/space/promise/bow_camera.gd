extends RefCounted

# A turn of the player's wrist decides when the draw continues. Use
# continuous moves during each action and cut on the changes of grip.
const MOTION:=preload("res://scripts/ceremonial_bow.gd")
var last:=-1
var at_latch:=.0
var glass:=preload("res://mithila/space/promise/focus.gd").new()

func play(trial,dt:float,immediate:bool)->void:
	var view=trial.view
	if trial.braced and not view.manual_camera:view.orbit_input(dt)
	if not trial.braced or view.manual_camera:
		last=-1
		at_latch=.0
		if glass.plane:glass.plane.hide()
		view.frame_orbit(trial.hero.position,dt,immediate)
		return
	if not glass.plane:glass.fit(view.camera)
	var t:float=trial.clock
	var phase:int=trial.part
	var draw:=smoothstep(MOTION.LATCH,3.161,t)
	var weight:=smoothstep(.81,1.92,t)
	var shock:=maxf(.0,t-MOTION.BREAK)
	var face:Vector3=trial.hero.eye_position()
	var grip:Vector3=trial.bow.to_global(trial.bow.grip)
	if phase==1:at_latch+=dt
	# Keep the establishing side when the player relaxes the pull. Rewinding
	# the lift should never repeat cuts on either side of the rest position.
	var take:=0
	if t>.87 or last>0:take=1
	if phase==1 and (t>2.137 or last==2):take=2
	if phase==2 and shock<.117:take=2
	if phase==2 and shock>=.117:take=3 if shock<.819 else 4
	var eye:Vector3
	var aim:Vector3
	var subject:Vector3
	var fov:float
	var focus:=.0
	match take:
		0:
			# The hand settles on the grip just above the two rests.
			var lead:=smoothstep(.0,1.,t)
			eye=Vector3(1.57,1.03,-1.93).lerp(Vector3(1.47,.737,-1.79),lead)
			aim=Vector3(-.06,.895,-.286).lerp(grip+Vector3(.0,.093,.0),lead)
			subject=grip
			fov=38.-11.7*lead
			focus=.757+.207*lead
		1:
			# The whole bow leaves the rest. Continue a small arc without
			# forcing a draw while the player holds the newly acquired weight.
			var pause:=1.-exp(-at_latch*.61)
			eye=Vector3(3.04,1.11,.92).lerp(Vector3(3.24,1.304,-1.765),weight)
			eye+=Vector3(-.426,.16,-.342)*pause
			aim=Vector3(-.174,.942+.263*weight,-.437)
			subject=face.lerp(grip,.435)
			fov=43.26-3.26*pause
			focus=.432
		2:
			# View the string hand and the eyes together. The camera pulls
			# in with the player's fingers and can ease back on a release.
			eye=Vector3(1.982,1.475,-1.476).lerp(Vector3(1.542,1.501,-1.272),draw)
			aim=face.lerp(grip,.39)+Vector3(-.058,-.053,-.103)
			subject=face.lerp(grip,.141)
			fov=28.7-4.18*draw
			focus=.862
		3:
			var king:Vector3=view.actors.janaka.eye_position()
			var daughter:Vector3=view.actors.sita.eye_position()
			var reach:=smoothstep(.12,.656,shock)
			eye=Vector3(-.407,1.505,-.719).lerp(Vector3(-.516,1.534,-.784),reach)
			aim=king.lerp(daughter,.403+.119*reach)+Vector3.DOWN*.061
			subject=aim
			fov=29.23
			focus=.859
		_:
			# Give the two halves room to separate. Settle with the crowd
			# and the witnesses visible beyond the empty rest.
			var still:=smoothstep(.824,1.622,shock)
			eye=Vector3(2.363,.944,-2.184).lerp(Vector3(3.435,1.491,-2.541),still)
			aim=Vector3(-.061,.741,-.382).lerp(Vector3(-.045,.814,-.315),still)
			subject=grip
			fov=44.38-4.433*still
			focus=.297*(1.-still)
	if shock>.0 and not trial.director.profile.reduce_motion:
		var impulse:=exp(-7.81*shock)
		eye+=Vector3(.046*sin(shock*51.),.056*sin(shock*42.),-.096*sin(shock*25.))*impulse
		aim.y+=.064*sin(shock*32.)*impulse
	view.frame(eye,aim,fov,dt,immediate or last!=take)
	glass.rack(view,subject,focus)
	last=take
