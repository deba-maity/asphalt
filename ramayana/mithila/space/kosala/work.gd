extends RefCounted
# Directed inserts play on interaction at a real piece of scenery. They
# share the free-roam rigs so costume, shadows and possessions persist.
const BUILD:=["posts","frame","cover","roof","pitcher"]
const LENGTH:={
	"fruit":8.467,"vessel":4.691,"rejoin":7.48,"equip":4.87,"raft":10.861,
	"haul":5.73,"vine":3.36,"fodder":3.91,"rest":6.341,"pitcher":5.771,
	"posts":6.645,"frame":10.54,"cover":5.757,"roof":8.906
}
var mode:=""
var w
var elapsed:=.0
var length:=.0
var start_pose:Transform3D
var second:Transform3D
var display:=""

func setup(journey) -> void:
	w=journey

func start(which:String) -> void:
	mode=which
	length=LENGTH.get(mode,2.89)
	elapsed=.0
	display=w.target.title
	if mode in BUILD:
		w.props.shelter.begin(mode)
		return
	start_pose=w.hero.transform
	if mode=="fruit":
		w.props.tribute.begin()
		return
	if mode=="vessel":
		w.props.returning.boarding()
		return
	if mode=="rejoin":
		for id in ["sumantra","sita","lakshmana","rama"]:
			w.view.actors[id].stop()
		w.view.has_shown=false
		return
	if mode in ["fodder","rest"]:
		w.props.fodder.start(mode=="rest")
		return
	if mode in ["raft","haul","vine"]:
		w.props.builder.take(mode)
		return
	# The teacher's armoury.
	assert(mode=="equip")
	second=w.view.actors.lakshmana.transform
	var anchor:Vector3=w.place(w.target_point)
	w.hero.position=anchor+Vector3(-.74,.0,.56)
	w.view.actors.lakshmana.position=anchor+Vector3(.82,.0,.55)
	w.hero.rotation.y=2.56
	w.view.actors.lakshmana.rotation.y=-2.59
	for id in ["rama","lakshmana"]:
		var who=w.view.actors[id]
		who.stop()
		who.travelling=false
	w.props.armoury.start()
	w.view.has_shown=false

func tick(dt:float) -> bool:
	elapsed+=dt
	var f:=clampf(elapsed/length,.0,1.)
	if mode=="fruit":
		w.props.tribute.prepare(dt,f)
		if f>=1.:w.props.tribute.finish()
		return f>=1.
	if mode=="vessel":
		w.props.returning.deliver(dt,f)
		return f>=1.
	if mode in ["fodder","rest"]:
		w.props.fodder.pose(dt,f)
		if f>=1.:w.props.fodder.leave()
		return f>=1.
	if mode in ["raft","haul","vine"]:
		w.props.builder.prepare(mode,dt,f)
		return f>=1.
	if mode=="rejoin":
		w.props.camp.boarding(dt,elapsed)
		return f>=1.
	if mode=="equip":
		w.props.armoury.take(dt,f)
		if f>=1.:
			w.hero.transform=start_pose
			w.view.actors.lakshmana.transform=second
		return f>=1.
	w.props.shelter.prepare(mode,dt,f)
	if f>=1.:w.props.shelter.finish(mode)
	return f>=1.
