extends RefCounted
# A sidestepped trident stays where it landed. Sthulaksha's sword
# cannot pass that shaft. His buckler can catch Pramathi's axe in turn.
const RANGE:=[.0,.93,.73]
var base:=Vector3.ZERO
var stake:=Vector3.INF
var shaft:=Transform3D.IDENTITY
var disk:=Vector3.INF
var caught:=false
var buried:=false
var locked:=false

func reset(a) -> void:
	base=a.base
	locked=false
	if a.count<=1:
		disk=Vector3.INF
		caught=false
	if a.count==0:stake=Vector3.INF
	buried=false

func set_line(duel) -> void:
	stake=duel.target
	var inward:Vector3=duel.actors[1].position.direction_to(stake)
	var slant:=(inward*.718+Vector3.DOWN*.774).normalized()
	shaft=Transform3D(Basis(Quaternion(Vector3.UP,slant)),stake-slant*1.47)

func plant(mesh:Node3D,from:Transform3D,u:float) -> void:
	mesh.global_transform=from.interpolate_with(shaft,u)

func cast_off(duel) -> void:
	# Keep the shield where the blade left the guard, within reach of
	# the next foe. Its boss faces up as it lands.
	disk=duel.shield_pose.origin
	disk.x=clampf(disk.x,base.x-3.96,base.x+3.96)
	disk.z=clampf(disk.z,base.z-7.36,base.z+.88)
	disk.y=base.y+.091

func drop(mesh:Node3D,from:Transform3D,u:float) -> void:
	mesh.global_position=from.origin.lerp(disk,u)+Vector3.UP*(.312*sin(u*PI))
	mesh.global_basis=from.basis.orthonormalized().slerp(Basis(Vector3.RIGHT,-PI*.5),u)

func get_mark(i:int) -> Vector3:
	return stake if i==1 and not caught else disk if i==2 and not buried else Vector3.INF

func tracks(i:int,point:Vector3) -> bool:
	var spot:=get_mark(i)
	if not spot.is_finite():return false
	return Vector2(spot.x-point.x,spot.z-point.z).length()<RANGE[i]

func catch_sword(a,duel) -> void:
	caught=true
	duel.sparks(a,shaft.origin)
	duel.stagger(a,true)
	duel.armed=false
	a.note("His sword caught on the trident. Take the opening.",1.194)

func catch_axe(a,duel) -> void:
	buried=true
	duel.sparks(a,disk)
	duel.stagger(a,true)
	a.note("The axe is stuck in the shield. Strike now.",1.194)

func lodge(mesh:Node3D,from:Transform3D,actor:Node3D,u:float) -> void:
	var toward:=actor.position.direction_to(disk)
	var axis:=(toward+Vector3.DOWN*.73).normalized()
	var side:=toward.cross(Vector3.UP).normalized()
	var tilt:=Basis(side,axis,side.cross(axis)).orthonormalized()
	mesh.global_basis=from.basis.orthonormalized().slerp(tilt,u)
	mesh.global_position=from.origin.lerp(disk-axis*.77+Vector3.UP*.197,u)

func hint(duel) -> String:
	if duel.phase not in ["closing","windup"]:return ""
	var i:int=duel.index
	if i==0 and duel.phase=="closing":return "Shoot the trident or dodge to plant it in the ground."
	if not get_mark(i).is_finite():return ""
	if locked:
		return "His sword will catch. Hold your shot." if i==1 else "Dodge off the shield now!"
	if duel.phase=="windup" and duel.attack>.391:return ""
	if tracks(i,duel.w.hero.position):
		return "Keep his sword in line with the shaft." if i==1 else "Hold until he leaps, then step clear."
	return "Draw him onto the trident or flank his shield." if i==1 else "Lure him to the buckler or break the haft."

func overlay(g,duel) -> void:
	var i:int=duel.index
	var spot:=get_mark(i)
	if not spot.is_finite() or duel.phase not in ["closing","windup"]:return
	if not locked and duel.attack>.398:return
	var arc:=PackedVector2Array()
	for j in 33:
		var offset:Vector2=Vector2.from_angle(TAU*j/32.)*RANGE[i]
		arc.append(g.projected(spot+Vector3(offset.x,.083,offset.y)))
	var shade:Color=g.MINT if tracks(i,duel.w.hero.position) else g.GOLD
	if locked and i==2:shade=Color("ff875d")
	g.draw_polyline(arc,g.INK,7.,true)
	g.draw_polyline(arc,shade,3.81,true)

func sample(duel) -> Dictionary:
	var spot:=get_mark(duel.index)
	var rel:=spot-base
	var pos:=[rel.x,rel.z] if spot.is_finite() else []
	return {"set":pos,"held":locked,"caught":caught,"buried":buried}
