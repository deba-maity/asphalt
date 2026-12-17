extends RefCounted

# Dialogue and scene direction are original. See the source notes for the corresponding sargas.
const CHAPTERS := [
	["Mithila","The weight of a promise","road"],
	["Ayodhya and exile","The empty throne","boons"],
	["Panchavati","The golden deer","janasthana"],
]
const ORDER := ["road","janaka","lift","thunder","wedding","boons","departure","sandals","regent","seasons","janasthana","counsel","glint","hunt","cry","stranger","sky","witness","end"]
# Camera plate, quadrant, location, music, subtitle lines.
const SCENES := {
	"road":["mithila",0,"The road to Mithila","promise-breeze",[
		["Lakshmana","Yesterday we guarded your fire. Today you have us walking towards another king’s.",5.1],
		["Vishvamitra","Janaka is holding a sacrifice. We shall be his guests. See the pale line above the river? That is Mithila.",6.4],
		["Rama","And the bow the travellers spoke of?",3.6],
		["Vishvamitra","I would rather see your face when they bring it out.",4.6]]],
	"janaka":["mithila",1,"Janaka’s court","river-road",[
		["Janaka","My house has kept Shiva’s bow for generations. Those who came to court my daughter could scarcely shift its chest.",6.8],
		["Sita","Father, look at him. They all looked first to see who was watching. He is looking at the bow.",5.6],
		["Rama","May I take it in my hands?",3.2],
		["Vishvamitra","Go on, Rama.",2.9]]],
	"thunder":["mithila",2,"Mithila","",[
		["","[The bow’s report echoes from one end of the hall to the other.]",3.5],
		["Janaka","I have kept an old promise so long I had almost forgotten it could be fulfilled.",5.7],
		["Janaka","Send riders to Ayodhya. Let his father come and meet his daughter.",4.7]]],
	"wedding":["mithila",3,"Beside the sacred fire","promise-garden",[
		["","When Dasharatha arrives, the two households gather around the fire.",4.7],
		["Janaka","Sita, my daughter, has chosen to share your path. May you hear one another, even in a crowded hall.",5.55],
		["Sita","Rama, where there is joy, let us be generous with it. Where there is sorrow, let neither of us bear it alone.",6.86],
		["Rama","I will listen for your voice before I take the next step.",3.75],
		["Sita","Then take this one with me.",2.82],
		["","",10.9],
		["Sita","Everyone will remember the noise you made in my father’s hall.",4.4],
		["Rama","What would you have me remember?",3.8],
		["Sita","This moment. We can hear the fire.",5.5],
		["","",5.4]]],
	"boons":["exile",0,"Ayodhya · the eve of the coronation","empty-throne",[
		["Kaikeyi","When I saved you in battle, you gave me two wishes. You asked me to keep them until I had need.",6.4],
		["Dasharatha","Ask me for anything that leaves my son here in the morning.",4.5],
		["Kaikeyi","Let Bharata be crowned. Let Rama go into the forest, dressed in bark, for fourteen years.",6.5],
		["Rama","Mother, you have only to tell me what my father promised. I leave today.",5.2]]],
	"departure":["exile",1,"The palace threshold","empty-throne",[
		["Sita","You have told me where to leave my jewels. You have not asked me where I want to live.",5.6],
		["Rama","The forest paths will cut your feet.",3.5],
		["Sita","Then I shall learn their stones. This bundle is mine to carry.",4.8],
		["Lakshmana","Give me the path ahead of you. There will be a hut by evening if we begin now.",5.4]]],
	"sandals":["exile",2,"Chitrakuta","empty-throne",[
		["","Returning to Ayodhya, Bharata finds his father dead and the crown waiting for him. He follows his brothers into the forest.",7.1],
		["Bharata","I never asked her for this. Come home. All those people at the river came to bring you home.",5.9],
		["Rama","We both owe him something. Keep the kingdom safe for the years I owe his word.",5.1],
		["Bharata","Then stand in these sandals once more. I can carry them back when I cannot carry you.",5.2]]],
	"regent":["witness",0,"Nandigrama","empty-throne",[
		["Bharata","Each petition will come before these sandals. When the fourteenth year is over, the seat is yours.",6.0],
		["","Bharata rules from Nandigrama. Rama’s sandals occupy the place of honour.",4.6]]],
	"seasons":["exile",3,"The forest years","gold-between-trees",[
		["Sita","At Chitrakuta I knew the women who came for water by the sound of their pitchers.",5.2],
		["Lakshmana","In Dandaka the rains outlasted two roofs. I think this one will hold.",4.7],
		["Rama","Agastya spoke of five banyans by the Godavari. We can make a home there.",4.9],
		["","At Panchavati, the old vulture Jatayu, a friend of Dasharatha, offers to watch over Sita.",5.7]]],
	"janasthana":["witness",1,"Janasthana · then Lanka","borrowed-voice",[
		["","When Shurpanakha threatens Sita, Lakshmana disfigures her. She appeals to Khara. His attack on the hermitage costs him his life.",7.7],
		["Shurpanakha","Your watchmen brought you no news. Look at me. Look what has happened in Janasthana.",5.5],
		["","She tells Ravana about Sita. He sets out for the hermitage of Maricha.",4.8]]],
	"counsel":["panchavati",0,"Maricha’s hermitage","borrowed-voice",[
		["Ravana","You can take the shape of any creature. Take one she will never have seen before.",5.8],
		["Maricha","I have met Rama. A forest full of trees is a forest full of places I imagine seeing him.",6.2],
		["Ravana","Draw him away from the hut. Choose whether you face him there, or me here.",5.3],
		["Maricha","If I must die, I know whose face I would rather see last.",4.8]]],
	"glint":["panchavati",1,"Panchavati · the Godavari grove","gold-between-trees",[
		["Sita","Rama. There, between those trees. It is as if the sun has learned to walk.",5.0],
		["Lakshmana","I know the deer that drink here. None of them shines in the shade.",4.8],
		["Sita","If it is a forest creature, bring it back alive. Look how its ears turn towards us.",5.2],
		["Rama","Stay by the hermitage, Lakshmana. I will come back to you.",4.6]]],
	"cry":["panchavati",2,"The hermitage","borrowed-voice",[
		["Maricha, in Rama’s voice","Ah, Sita! Lakshmana!",3.3],
		["Sita","That was your brother. I heard him call your name.",4.1],
		["Lakshmana","I heard his voice. That is what frightens me. He made me promise to stay.",5.2],
		["Sita","And if it is him, who will answer?",3.6],
		["","At last Lakshmana takes the forest path. The hermitage falls quiet again.",4.2]]],
	"stranger":["witness",2,"The empty doorway","borrowed-voice",[
		["","A stranger in an ascetic’s robe asks for water. Sita offers the hospitality of the hut.",5.5],
		["Ravana","Look at me. I am Ravana, king of Lanka. You could have a palace beside the sea.",5.4],
		["Sita","I chose this home. I have given you water. Now leave it.",4.8],
		["","Ravana takes her by force. As the trees fall away below, Sita calls to the great bird in the branches.",6.2]]],
	"sky":["panchavati",3,"Above the forest","borrowed-voice",[
		["Sita","Jatayu! If you cannot stop him, tell Rama which way we went!",4.8],
		["Jatayu","Dasharatha was my friend. While these wings can lift me, you will not pass.",5.1],
		["","He tears the canopy and smashes the chariot. Ravana strikes down the old bird and carries Sita south.",6.5]]],
	"witness":["witness",3,"Panchavati · beneath the broken wings","empty-throne",[
		["Lakshmana","Flowers from her hair. Here, where the earth is torn.",4.4],
		["Jatayu","Ravana took her. I tried to hold him here. He went south.",5.1],
		["Rama","Rest, friend of my father. You will have the rites I could not give him.",6.3],
		["","The brothers stand beside the Godavari until the last ember fades.",5.1]]],
}

static func voice_key(id: String,i: int) -> String:
	if id=="wedding":
		if i>=1 and i<=4: return "promisevow-"+str(i-1)
		if i==5 or i==9: return ""
		if i>=6: return "wedding-"+str(i-5)
	return id+"-"+str(i)

static func next(id: String) -> String:
	var i:=ORDER.find(id)
	return ORDER[mini(i+1,ORDER.size()-1)] if i>=0 else "road"

static func chapter(id: String) -> int:
	var i:=ORDER.find(id)
	return 0 if i<5 else (1 if i<10 else 2)

static func skip_to_handoff(id: String) -> String:
	for i in range(ORDER.find(id)+1,ORDER.size()):
		if ORDER[i] in ["lift","hunt","end"]: return ORDER[i]
	return "end"
