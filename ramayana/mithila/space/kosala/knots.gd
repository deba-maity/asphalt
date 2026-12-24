extends RefCounted
# The ground guide passes the same strips Shatrughna identifies in the
# canopy. A player who sees the smoke can take the direct route instead.
var w
var sites:=PackedVector2Array()
var next:=0
var read:=0
var final:=Vector2.ZERO
var cached:=PackedVector2Array()
var last:=Vector2.INF
var last_index:=-1

func begin(journey,marks:Array) -> void:
	w=journey
	final=Vector2(w.target.x,w.target.z)
	for i in range(1,marks.size()):
		var base:=Vector2(marks[i].x,marks[i].z)
		# The trees are solid. Pass close to the visible side of the
		# trunk without leading a sprint straight through the bark.
		var aim:=base.direction_to(final).orthogonal()
		for j in 12:
			var spot:=base+aim.rotated(j*TAU/12.)*1.416
			if w.paths.clear_floor(spot):
				sites.append(spot)
				break
	if not sites.is_empty():w.target.action="Follow the strips of bark or head for the smoke"

func tick() -> void:
	if next>=sites.size():return
	var here:Vector2=w.at()
	var remaining:=here.distance_to(final)
	while next<sites.size():
		var site:=sites[next]
		if here.distance_to(site)<2.78:
			read+=1
			w.chosen.bark_marks=read
			w.foley.play("leaves",-26.)
		elif remaining>site.distance_to(final)-1.43:break
		next+=1
		if next==sites.size():w.target.action="Follow the smoke to the leaf cottage"

func through(direct:PackedVector2Array) -> PackedVector2Array:
	if next>=sites.size() or direct.is_empty():return direct
	var here:Vector2=w.at()
	if last_index==next and here.distance_to(last)<.372:return cached
	last=here
	last_index=next
	cached=w.paths.route(here,sites[next])
	if cached.is_empty():
		cached=direct
		return cached
	var ahead:PackedVector2Array=w.paths.route(sites[next],final)
	if ahead.is_empty():
		cached=direct
		return cached
	cached.append_array(ahead)
	return cached
