extends RefCounted

# A directed passage with its own staging. All outcomes go through finish()
# whether the player advances the final caption, skips or watches through.
var w
var mode:=""
var base:=Vector3.ZERO
var stage:Node3D
var elapsed:=.0
var index:=0
var line_age:=.0
var passage:=""
var rows:Array=[]
var actor:=""
var words:=""
var duration:=.0
var cut:=true
var directed:=false
var lock:=.0
var end_of_story:=false

func begin(journey,which:String) -> void:
	w=journey
	mode=which.get_slice("_",1)
	base=w.tasks.base
	stage=w.tasks.stage
	directed=w.tasks.freeze
	passage=w.target.get("passage","")
	if directed:
		rows=w.book[passage]
		assert(not rows.is_empty())
	setup()
	if directed:change_line()
	tick(.0,Vector2.ZERO)

func setup() -> void:pass
func entered() -> void:pass
func pose(_dt:float,_axis:Vector2) -> void:pass
func decide() -> void:pass
func result() -> void:pass
func end() -> void:pass
func sample(data:Dictionary) -> void:
	data.line=index
	data.passage=passage
	data.directed=directed

func change_line() -> void:
	line_age=.0
	lock=.23
	if index>=rows.size():
		finish()
		return
	actor=rows[index][0]
	words=rows[index][1]
	var clip:String=rows[index][2]
	w.director.audio.speak(clip)
	duration=w.director.audio.line_seconds(clip,float(rows[index][3]))
	entered()
	bind_speaker()

func bind_speaker() -> void:pass

func advance() -> void:
	index+=1
	change_line()

func finish() -> void:
	if end_of_story:return
	if directed:w.director.audio.finish_line()
	if directed:w.remember(passage,rows.size())
	end_of_story=true
	result()
	w.tasks.complete()

func tick(dt:float,axis:Vector2) -> void:
	elapsed+=dt
	lock-=dt
	line_age+=dt
	if directed and line_age>duration:advance()
	if not end_of_story:pose(dt,axis)
	cut=false

func frame(eye:Vector3,at:Vector3,lens:float,dt:float) -> void:
	w.view.frame(eye,at,lens,dt,cut)

func act() -> void:
	if lock>.0:return
	lock=.23
	if directed:finish()
	else:decide()

func point(_p:Vector2) -> void:
	if directed and lock<=.0:advance()
	elif not directed:act()

func event(e:InputEvent) -> bool:
	if not directed:return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_SPACE,KEY_ENTER]:
		if lock<=.0:advance()
		return true
	return false

func draw(g) -> void:
	if not words.is_empty():g.speech(actor,words)

func advice() -> String:return ""
func prompt() -> String:return "Skip scene" if directed else ""
