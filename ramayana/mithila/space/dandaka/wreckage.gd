extends RefCounted
# An overturned carriage lies between both archers. Work in the local space
# of its real planks so a gap beside a panel stays a gap from either end.
const DECK:=[
	AABB(Vector3(-1.273,.024,-1.658),Vector3(2.546,.261,3.315)),
	AABB(Vector3(-1.211,.231,1.481),Vector3(2.422,.743,.143)),
	AABB(Vector3(-1.259,.23,-1.603),Vector3(.131,.688,3.206)),
	AABB(Vector3(1.128,.23,-1.603),Vector3(.131,.688,3.206))]
const LEE:=Vector2(-1.516,-2.625)
const NEXT:=Vector2(-3.874,-1.811)
var panels:Array[Transform3D]=[]
var inverses:Array[Transform3D]=[]
var stopped:={}
var launched:={}
var elapsed:=.0
var prior:=""
var shelter:=false
var early:=false
var covered:=0
var blocked:=0
var hidden:=false
var lost:=0
var rut:=.0
var braked:=false
const TIP:=preload("res://scripts/arrow.gd").LENGTH
const LIMIT:=24
var lodged:MultiMesh
var caught:=0
var returned:=0

func build(a) -> void:
	for side in [-1,1]:
		if a.mode=="axle" and side==1:continue
		var h:=.899 if a.mode=="axle" else (1.374 if side<0 else .987)
		var x:float=LEE.x if a.mode=="axle" else 1.813*side
		var at:=Vector3(x,h,-4.589 if side<0 else -5.082)
		var back:MeshInstance3D=a.w.props.part("carriage",a.stage,at,.0,false)
		back.rotation=Vector3(1.376,side*.201,-side*.097)
		back.scale=Vector3(.693,.719,(h+.109)*.698)
		var charred:ShaderMaterial=a.wagon.deck.duplicate()
		charred.set_shader_parameter("dusk",.477)
		charred.set_shader_parameter("covered",false)
		charred.set_shader_parameter("broken",.904)
		back.material_override=charred
		panels.append(back.global_transform)
		inverses.append(back.global_transform.affine_inverse())
		var pos:=Vector3(x+side*.138,.723,at.z+.864)
		var rim:MeshInstance3D=a.w.props.part("wheel",a.stage,pos,1.577,false)
		rim.rotation.z=-.342
		rim.material_override=a.wagon.wheels[0].material_override
	reset()

func reset() -> void:
	stopped.clear()
	launched.clear()
	caught=0
	returned=0
	if lodged:lodged.visible_instance_count=0
	elapsed=.0
	prior=""
	shelter=false
	early=false
	covered=0
	blocked=0
	hidden=false
	lost=0
	rut=.0
	braked=false

func contact(from:Vector3,to:Vector3) -> Vector3:
	var nearest:=Vector3.INF
	var distance:=INF
	for i in panels.size():
		var p:Vector3=inverses[i]*from
		var q:Vector3=inverses[i]*to
		for part:AABB in DECK:
			var point=part.intersects_segment(p,q)
			if point==null:continue
			var hit:Vector3=panels[i]*point
			var d:=from.distance_squared_to(hit)
			if d<distance:
				distance=d
				nearest=hit
	return nearest

func tick(a,attack:float,key:String) -> void:
	if key!=prior or attack<elapsed:
		launched.clear()
		stopped.clear()
		braked=false
	prior=key
	elapsed=attack
	# A wheel enters the rut just before the horses commit. The driver
	# steers to open ground if the player has led them up to the wood.
	if key=="charge" and attack>=.42 and not braked:
		var hero:Vector3=a.w.hero.position
		braked=contact(hero+Vector3.UP,hero+Vector3.UP+Vector3.FORWARD*7.).is_finite()
	rut=sin(PI*smoothstep(.247,.765,attack)) if key=="charge" else .0

func sight(a,target:Vector3) -> void:
	var masked:bool=prior!="charge" and contact(a.w.hero.eye_position(),target).is_finite()
	if masked and not hidden:lost+=1
	hidden=masked

# Keep the splintered carriage readable as cover from either side. Old
# shafts remain in the timber as the next flight comes in, in one draw.
func embed(a,point:Vector3,line:Vector3,outgoing:bool) -> void:
	if not lodged:
		var pins:=MultiMeshInstance3D.new()
		a.stage.add_child(pins)
		pins.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pins.material_override=a.w.props.shafts
		lodged=MultiMesh.new()
		lodged.transform_format=MultiMesh.TRANSFORM_3D
		lodged.mesh=a.shots[0].get_child(0).mesh
		lodged.instance_count=LIMIT
		lodged.visible_instance_count=0
		pins.multimesh=lodged
		pins.custom_aabb=AABB(Vector3(-5.,-1.4,-8.),Vector3(10.,7.,6.))
	var length:=1. if outgoing else 1.74
	var size:=Vector3(2.431,2.431,length)
	var frame:=Basis.looking_at(line,Vector3.UP,true)*Basis.from_scale(size)
	var start:Vector3=point-a.base-line.normalized()*(TIP*length-.053)
	lodged.set_instance_transform(caught%LIMIT,Transform3D(frame,start))
	caught+=1
	if outgoing:returned+=1
	lodged.visible_instance_count=mini(LIMIT,caught)

func incoming(a,shaft:Node3D,i:int,attack:float,start:Vector3,end:Vector3) -> void:
	if not launched.has(i):
		# Commit the release point and the line at the bowstring. Moving
		# the cart after the shot may no longer bend the arrow around cover.
		end.z=a.w.hero.position.z-a.base.z
		launched[i]=[start,end]
	var shot:Array=launched[i]
	var line:Vector3=shot[1]-shot[0]
	var u:=smoothstep(.54,1.,attack)
	var point:Vector3=shot[0]+line*u
	shaft.basis=Basis.looking_at(line,Vector3.UP,true)*Basis.from_scale(Vector3(3.7,3.7,1.74))
	if not stopped.has(i):
		var hit:=contact(a.base+shot[0],a.base+point)
		if hit.is_finite():
			stopped[i]=hit-a.base
			embed(a,hit,line,false)
			a.w.foley.play("timber",-15.)
	if stopped.has(i):shaft.hide()
	else:shaft.position=point-shaft.basis.z*TIP

func screen(a) -> bool:
	if prior=="charge":return braked
	if not stopped.has(0):return false
	covered+=1
	var feet:Vector2=a.w.at()-Vector2(a.base.x,a.base.z)
	if a.mode=="axle" and prior=="bow" and feet.distance_to(LEE)<1.137:
		shelter=true
		a.note("The wood held. Step left for his next pass.",1.27)
	else:a.note("The broken cart caught his arrow.",.824)
	return true

func record(key:String) -> void:
	if key=="rim":early=not shelter

func turn() -> float:
	if not braked:return .0
	return 2.374*smoothstep(.42,.792,elapsed)

func edge(a) -> Vector2:
	return NEXT if shelter and prior in ["bow","rim"] else a.TACTICS.mark(a.mode,a.count)

func overlay(ui,a) -> void:
	if a.mode=="axle" and prior=="bow" and not shelter:
		var at:Vector2=ui.projected(a.base+Vector3(LEE.x,.109,LEE.y))
		var near:bool=Vector2(a.w.hero.position.x-a.base.x,a.w.hero.position.z-a.base.z).distance_to(LEE)<.765
		ui.diamond(at,16.,ui.MINT,near)
		ui.text_ink("Cover",at+Vector2.DOWN*37.,18,ui.CREAM,136.,true)
