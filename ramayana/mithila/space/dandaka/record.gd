extends "res://mithila/space/kosala/chronicle.gd"
# The spoken order occupies one line of the page. Below it the player can
# look up the names on each standard without pausing the combat dialogue.
const COMMANDERS:=[["Mahakapala","Trident"],["Sthulaksha","Curved sword"],["Pramathi","Axe"]]
const STANDARDS:=[
	["Shyenagami","Prithugriva","Yajnashatru","Vihangama"],
	["Durjaya","Karaviraksha","Parusha","Kalakarmuka"],
	["Hemamali","Mahamali","Sarpasya","Rudhiraksha"]]

const SILK=preload("res://mithila/space/dandaka/silk.gd")
var memory:=-1
var cottage:=false

func open(ui,w) -> void:
	memory=int(w.chosen.get("thread",-1))
	cottage=w.chosen.get("build",false)
	super.open(ui,w)

func brocade() -> void:
	var font:=ThemeDB.fallback_font
	var width:=float(SILK.BROCADE.get_width())/3.
	var height:=float(SILK.BROCADE.get_height())
	var source:=Rect2(width*memory+.024*width,.221*height,width*.952,height*.558)
	var tile:=Rect2(31.,341.,134.,115.)
	draw_texture_rect_region(SILK.BROCADE,tile,source)
	draw_rect(tile,Color("c4975a"),false,1.31,true)
	draw_string(font,Vector2(189.,368.),"ANASUYA’S GIFT",HORIZONTAL_ALIGNMENT_LEFT,441.,15,SEA)
	draw_string(font,Vector2(189.,401.),SILK.NAMES[memory],HORIZONTAL_ALIGNMENT_LEFT,441.,23,GOLD)
	var imprint:="Lakshmana wove it into the seat by the door." if cottage else "The pattern Sita chose for her home."
	draw_string(font,Vector2(189.,435.),imprint,HORIZONTAL_ALIGNMENT_LEFT,441.,18,CREAM)

func _draw() -> void:
	super._draw()
	if cursor<0:return
	var key:String=pages[cursor].scene
	if key=="fabric" and memory in [0,1,2] and pages[cursor].lines.size()<=2:brocade()
	if key not in ["captains","trio"]:return
	var font:=ThemeDB.fallback_font
	var captains:=key=="captains"
	var y:=231. if captains else 276.
	draw_line(Vector2(29.,y),Vector2(652.,y),Color("596953"),1.)
	draw_string(font,Vector2(30.,y+32.),"THE TWELVE CAPTAINS" if captains else "DUSHANA’S COMMANDERS",HORIZONTAL_ALIGNMENT_LEFT,617.,16,SEA)
	for index in 3:
		var x:=30.+209.*index
		var names:Array=STANDARDS[index] if captains else COMMANDERS[index]
		var group:String=["Left standard","Right standard","Centre standard"][index] if captains else ["On the left","In the centre","On the right"][index]
		draw_string(font,Vector2(x,y+67.),group,HORIZONTAL_ALIGNMENT_LEFT,202.,18,GOLD)
		for j in names.size():
			draw_string(font,Vector2(x,y+105.+34.*j),names[j],HORIZONTAL_ALIGNMENT_LEFT,202.,20,CREAM)
