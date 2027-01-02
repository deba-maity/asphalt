extends RefCounted

# The same ranks and iron bar continue into the playable fight.
var w
var stage:Node3D
var ranks
var mace
var base:Vector3
var commander:Node3D
var line:=1.
var shot:=-1

func start(walk,passage:String,_anchor:Vector3) -> void:
	w=walk
	base=w.place(w.target_point)
	stage=w.props.bundle(w.district.root,base)
	if passage=="riders":
		ranks=preload("res://mithila/space/dandaka/formation.gd").new()
		ranks.form(w,stage,7,2,"ChariotGuard")
		ranks.prepare()
	else:
		line=1. if w.chosen.get("wheel_line","right")=="right" else -1.
		commander=w.view.actors.guha
		mace=preload("res://mithila/space/dandaka/combatant.gd").new()
		mace.build(w,commander,"bar",stage)
		w.view.actors.rama.position=base
		w.view.actors.rama.rotation.y=PI

func pose(f:float) -> void:
	if ranks:
		# Raise the front rank, leaving the actual throw to the player.
		var turn:=.353*smoothstep(.03,.896,f) if w.line>0 else .0
		ranks.order("fourteen",0,turn,.0,.0)
		return
	commander.position=base+Vector3(1.471*line,.0,-8.911+1.788*f)
	commander.rotation.y=-line*.156
	mace.arm(.0,w.clock,.17+.074*f,true)
	w.view.sync_shadow("guha")

func lens(index:int,f:float) -> Array:
	var cut:=shot!=index
	shot=index
	if ranks:
		if index==0:return []
		return [base+Vector3(3.321,2.271,-3.437),base+Vector3(.0,1.552,-12.55),46.-3.*f,cut]
	var at:=commander.position+Vector3.UP*1.06
	return [at+Vector3(-1.327*line,.448,4.178-.61*f),at,39.,cut]

func leave() -> void:
	if mace:mace.clear()
	if is_instance_valid(stage):
		stage.hide()
		stage.queue_free()
