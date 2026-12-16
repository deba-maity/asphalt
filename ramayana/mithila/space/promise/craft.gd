extends RefCounted
# Puzzle state is independent of the view. The same actions drive touch, keys and a controller.
const PETALS:=[
	["00100","01110","11111","00100","01110"],
	["11011","11011","00100","01110","00100"],
	["10001","11011","11111","01010","00100"],
	["001100","011110","110011","110011","011110","001100"],
	["010010","111111","111111","011110","001100","001100"],
	["0001000","0101010","0111110","1111111","0111110","0011100","0001000"]]
const TUNES:=[
	[[0,2,1],[0,2,1,3]],[[1,2,1],[1,2,1,0],[1,2,1,0,3]],
	[[3,1,2,0],[3,1,2,0,2]],[[1,0,2,1],[2,3,2,0],[1,0,2,1,3]],
	[[0,2,3,2],[0,3,2,3,1],[0,3,2,3,1,0]],[[0,2,1,3],[0,2,1,3,2],[0,2,1,3,2,1]],
	[[0,2,1,3],[3,1,2,0,2],[0,2,1,3,2,1,0]]]
const ORDER:=[3,0,2,1]
const DIRECTIONS:=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const NAMES:={"echo":"Call and response","canal":"A path for water","rope":"The tangled line","weave":"Flowers on the loom","lamps":"The chain of lights","flags":"The four standards"}
const HELP:={
	"echo":"Listen and watch, then repeat the notes in order. You can hear them again.",
	"rope":"Choose two knots to exchange their places. Separate every crossing strand.",
	"canal":"Turn the stones to carry water through every tile, from west to east.",
	"weave":"Fill the flower. Numbers give the lengths of filled runs in each row and column. Leave a gap between runs.",
	"lamps":"Light all the lamps. Touching one also switches its four neighbours.",
	"flags":"Recall the four banners in the order you raised them. Choose their emblems."}
var kind: String
var level: int
var n: int
var cells: Array=[]
var answer: Array=[]
var water: Dictionary={}
var first:=-1
var cursor:=0
var moves:=0
var round_index:=0
var notes: Array=[]
var observed: Array=[]
var played: Array=[]
var showing:=false
var flash:=-1
var highlighted:=-1
var flash_time:=0.
var beat:=0.
var beat_number:=0
var solved:=false
var message:=""
var rng:=RandomNumberGenerator.new()
var changed: Array=[]
var timer:=0.
var undo_list: Array=[]
var rescued:=0
var crosses:=0
var sound:=-1
var hints:=0
var flowers: Array=[]
var flags: Array=[]

func start(code: String) -> void:
	kind=code.rstrip("0123456789")
	level=maxi(1,int(code.substr(kind.length())))
	rng.seed=19791+level*83
	match kind:
		"echo":
			notes=TUNES[level-1]
			n=4
			replay()
		"flags":
			n=4
			notes=[ORDER]
			message="Think back to the pools."
		"rope":
			n=5+level
			cells=range(n)
			for i in range(0,n-2,2): swap_slots(i,i+2)
			swap_slots(1,n-1)
			if level>1: swap_slots(1,3)
			count_crossings()
			if crosses==0: swap_slots(1,2)
			count_crossings()
		"canal":
			n=[3,4,4,5,6][level-1]
			make_course()
		"weave":
			var motif: Array=PETALS[level-1]
			n=motif.size()
			for row: String in motif:
				for ch in row:
					answer.append(int(ch))
					cells.append(0)
			# A few anchor beads disambiguate the symmetrical patterns.
			for i in [n-1,n*n-1,n*n/2,0,n*(n-1),n+1]:
				if answer[i]==1:
					cells[i]=1
					flowers.append(i)
		"lamps":
			n=[3,3,4,4,5][level-1]
			for i in n*n: cells.append(1)
			for i in [[1,3,8],[0,1,6,8],[1,5,11,14],[0,7,8,9,13,14],[0,3,6,9,11,17,19,22]][level-1]:
				toggle(i)
			evaluate()

func title() -> String: return NAMES.get(kind,"Mithila")
func instructions() -> String: return HELP.get(kind,"")
func count() -> int: return n if kind in ["echo","rope","flags"] else n*n
func position(i: int) -> Vector2i: return Vector2i(i%n,i/n)

func compass(a: int,b: int) -> int:
	return 1<<DIRECTIONS.find(position(b)-position(a))

func make_course() -> void:
	# Make a continuous ribbon which must reach every plot. Reflect it horizontally or
	# vertically in the later rounds so that identifying the inlet is only the first step.
	var path: Array=[]
	if n%2==1:
		for y in n:
			for i in n:
				path.append(y*n+(i if y%2==0 else n-i-1))
	else:
		for x in n:
			for i in n: path.append((i if x%2==0 else n-1-i)*n+x)
	if level==3: path=[0,4,8,12,13,14,15,11,10,9,5,1,2,6,7,3]
	if level==4: path=[0,1,2,3,4,9,8,7,6,5,10,15,20,21,16,11,12,17,22,23,18,13,14,19,24]
	if level==5: path=[0,1,2,8,7,6,12,18,24,30,31,25,19,13,14,20,26,32,33,34,35,29,23,17,16,22,28,27,21,15,9,3,4,10,11,5]
	answer.resize(n*n)
	cells.resize(n*n)
	for j in path.size():
		var incoming:=8 if j==0 else compass(path[j],path[j-1])
		var outgoing:=2 if j==path.size()-1 else compass(path[j],path[j+1])
		answer[path[j]]=incoming|outgoing
		var shape: int=answer[path[j]]
		for turn in rng.randi_range(0,3): shape=turn_tile(shape)
		cells[path[j]]=shape
	if cells==answer: cells[0]=turn_tile(cells[0])
	pour()

func turn_tile(v: int) -> int:
	return ((v<<1)&15)|(v>>3)

func outlet() -> int: return n*n-1 if n%2==1 else n-1

func pour() -> void:
	water.clear()
	var index:=0
	var entry:=3
	while index>=0 and not water.has(index) and int(cells[index])&(1<<entry):
		water[index]=true
		var side:=0
		while side<4 and (side==entry or not (int(cells[index])&(1<<side))): side+=1
		if side==4: break
		var p: Vector2i=position(index)+DIRECTIONS[side]
		if not Rect2i(0,0,n,n).has_point(p):
			solved=index==outlet() and side==1 and water.size()==n*n
			break
		entry=(side+2)%4
		index=p.x+p.y*n
	message="%d of %d stones carry water"%[water.size(),n*n]

func swap_slots(a: int,b: int) -> void:
	var value=cells[a]
	cells[a]=cells[b]
	cells[b]=value

func count_crossings() -> void:
	crosses=0
	for i in n:
		var a:=cells.find(i)
		var b:=cells.find((i+1)%n)
		for j in range(i+1,n):
			var c:=cells.find(j)
			var d:=cells.find((j+1)%n)
			if c==a or d==a or c==b or d==b: continue
			if (mini(a,b)<c and c<maxi(a,b))!=(mini(a,b)<d and d<maxi(a,b)): crosses+=1
	message="%d crossings left"%crosses if first<0 else "Choose a second knot"

func runs(line: int,vertical: bool,pattern: Array) -> Array:
	var length:=0
	var result: Array=[]
	for i in n:
		if pattern[line+n*i if vertical else line*n+i]==1:
			length+=1
		elif length>0:
			result.append(length)
			length=0
	if length>0: result.append(length)
	if result.is_empty(): result.append(0)
	return result

func toggle(index: int) -> void:
	changed.clear()
	if index in played: played.erase(index)
	else: played.append(index)
	for dir in [Vector2i.ZERO,Vector2i.UP,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.LEFT]:
		var p: Vector2i=position(index)+dir
		if Rect2i(0,0,n,n).has_point(p):
			cells[p.x+p.y*n]=1-int(cells[p.x+p.y*n])
			changed.append(p.x+p.y*n)

func evaluate() -> void:
	match kind:
		"rope":
			count_crossings()
			solved=crosses==0
		"canal": pour()
		"lamps":
			solved=cells.count(1)==n*n
			message="%d of %d lamps burning"%[cells.count(1),n*n]
		"weave":
			var done:=0
			for row in n:
				for vert in [true,false]:
					if runs(row,vert,answer)==runs(row,vert,cells): done+=1
			solved=done==n*2
			message="%d of %d lines complete"%[done,n*2]
	if solved: message="Complete"

func replay() -> void:
	if kind!="echo": return
	showing=true
	beat=.50
	beat_number=0
	observed.clear()
	flash=-1
	flash_time=0.
	message="Listen   ·   Verse %d of %d"%[round_index+1,notes.size()]

func tick(delta: float) -> void:
	timer+=delta
	flash_time-=delta
	if flash_time<=0.: flash=-1
	if not showing: return
	beat-=delta
	if beat>0.: return
	if beat_number>=notes[round_index].size():
		showing=false
		message="Your turn   ·   Verse %d of %d"%[round_index+1,notes.size()]
		return
	signal_note(notes[round_index][beat_number])
	beat_number+=1
	beat=.61

func signal_note(i: int) -> void:
	flash=i
	flash_time=.39
	sound=i

func press(i: int,mark:=false) -> void:
	if solved or showing or i<0 or i>=count(): return
	highlighted=-1
	cursor=i
	if kind in ["echo","flags"]:
		signal_note(i)
		moves+=1
		if i!=notes[round_index][observed.size()]:
			if kind=="echo": replay()
			else: observed.clear()
			message="Almost. Listen once more." if kind=="echo" else "Try again. The first pool was blue."
			return
		observed.append(i)
		if observed.size()==notes[round_index].size():
			round_index+=1
			if round_index==notes.size():
				solved=true
				message="Complete"
			else:
				replay()
				beat=1.06
				message="Good. Listen for the next phrase."
		return
	if kind=="rope" and first<0:
		first=i
		message="Choose a second knot"
		return
	if i in flowers: return
	if undo_list.size()>96: undo_list.pop_front()
	undo_list.append([cells.duplicate(),played.duplicate()])
	changed=[i]
	match kind:
		"weave": cells[i]=0 if cells[i]==(-1 if mark else 1) else (-1 if mark else 1)
		"canal": cells[i]=turn_tile(cells[i])
		"lamps": toggle(i)
		"rope":
			swap_slots(first,i)
			first=-1
	moves+=1
	timer=0.
	evaluate()

func undo() -> void:
	if solved: return
	first=-1
	highlighted=-1
	if kind=="echo":
		replay()
	elif kind=="flags":
		if not observed.is_empty(): observed.pop_back()
	elif not undo_list.is_empty():
		var prior: Array=undo_list.pop_back()
		cells=prior[0]
		played=prior[1]
		evaluate()

func step_hint() -> int:
	if solved: return -1
	match kind:
		"rope":
			if first>=0: return cells.find(first)
			for i in n:
				if cells[i]!=i: return i
		"canal":
			for i in n*n:
				if cells[i]!=answer[i]: return i
		"weave":
			for i in n*n:
				if (cells[i]==1)!=(answer[i]==1): return i
		"lamps":
			if played.size(): return played.front()
		"echo","flags": return notes[round_index][observed.size()]
	return -1

func hint() -> void:
	if showing: return
	if kind=="rope" and first>=0 and cells[first]==first: first=-1
	highlighted=step_hint()
	if highlighted<0: return
	hints+=1
	message="Try the marked "+str({"echo":"note","flags":"standard","rope":"knot","lamps":"lamp","canal":"stone","weave":"square"}.get(kind,"piece"))
