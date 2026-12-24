"""Author the forest journey. Steps are persistent checkpoint keys within a place."""
import json
from pathlib import Path
from math import pi

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "ramayana/voices"
areas = {}


def place(key, name, terrain, start, extras="", *, lead="rama", music="gold-between-trees", dusk=.07,
          houses=(), marks=()):
    global page
    page = areas[key] = dict(name=name, map=terrain, start=start, lead=lead, music=music, dusk=dusk,
                             cast=["rama", "sita", "lakshmana", *extras.split()], houses=houses, marks=marks, legs=[])


def stop(x, z, title, action, scene="", task="", *, person="", after="", talk="", auto=False,
         company=None, verb="", fork="", route="", key=""):
    row = dict(x=x, z=z, title=title, action=action, scene=scene, task=task, person=person)
    if auto:
        row["auto"] = True
    for field, value in dict(exchange=talk, after=after.split(), verb=verb, fork=fork, route=route, choice=key).items():
        if value:
            row[field] = value
    if company is not None:
        row["company"] = company.split()
    return row


def stops(*rows):
    for i, row in enumerate(rows):
        if isinstance(row, list):
            row = {"options": row}
        row["step"] = (i + 1) * 10
        page["legs"].append(row)


place("atri", "Atri and Anasuya", "ridge", [0, -20, .35], "valmiki mother",
      houses=[(0, -26), (29, 10), (35, 18)], marks=[(0, -26, "Chitrakuta"), (33, 15, "Atri’s grove"), (-33, 34, "Dandaka")])
stops(
    stop(0, -20, "Chitrakuta", "Leave the hill", "leavetree", auto=True),
    stop(29, 15, "Atri’s grove", "Follow the departing families to Atri", "atria", person="valmiki", talk="walk_threads"),
    stop(35, 23, "A wedding remembered", "Bring Sita to Anasuya", "fabric", "silk", person="mother"),
    stop(-33, 34, "The last birdcall", "Follow the river into Dandaka", "limit", verb="Listen"),
)
place("viradha", "The invulnerable one", "rain", [-20, 53, 2.72], "guha prince", dusk=.33, music="empty-throne",
      marks=[(0, 15, "Spear path"), (0, -14, "The hollow")])
stops(
    stop(0, 17, "A hand in the trees", "Reach Sita in the clearing", "seizure", "rescue", verb="Draw bow"),
    stop(0, 15, "Viradha’s boon", "Face Viradha beside the spear", "boonv", "spear", verb="Face him"),
    stop(0, 11, "The two brothers", "Take the right arm with Lakshmana", "steelv", "grip", after="releasev", verb="Break free"),
)
# Preserve the old saved keys on either side of the close fight.
page["legs"].insert(2,dict(stop(0,13,"Steel against a boon","Close with Viradha beside Lakshmana",
                                    task="steel", verb="Draw swords"),step=25))
place("dandaka", "The forest paths", "vatsa", [-31, 76, pi], "valmiki bharadvaja potter pilot prince",
      houses=[(-7, 48), (37, 16), (-36, -21), (-26, -24)], dusk=.13,
      marks=[(-7, 48, "Sharabhanga"), (37, 16, "The field"), (-36, -21, "Sutikshna"), (0, -52, "Stream")])
stops(
    stop(-6, 53, "Sharabhanga", "Find the sage by his fire", "oldfire", person="valmiki"),
    stop(35, 21, "Abandoned field", "Speak to the woman at the field", "fields", person="potter"),
    stop(-36, 19, "The fig tree", "Help Mala find her brother", task="bough", after="brotherv", person="pilot", company="lakshmana sita potter", verb="Cast a rope"),
    stop(-35, -16, "Sutikshna’s grove", "Lead the family to safety", "grovev", "watchroad", person="bharadvaja", company="lakshmana sita potter pilot"),
    stop(20, -46, "The sword", "Hear Sita by the stream", "warning", talk="walk_stones", person="sita"),
    stop(30, 3, "Seasons", "Return to the hermitage paths", "walkingyears", "harvest", verb="Go on"),
    stop(0, 34, "A sound of hooves", "Find the source of the hoofbeats", "hooves", "antlers", after="escapehorn", verb="Look closer"),
)
# Steps 55 and 57 leave both the warning and the later seasons loadable from old saves.
page["legs"][5:5]=[
    dict(stop(5, -44, "Prints in the mud", "Look with Sita at the tracks", "tracks", "tracks", person="sita", verb="Read tracks"), step=55),
    dict(stop(-23, -42, "A foot in a snare", "Follow the tracks under the trees", "snare", "snare", after="young", verb="Help her"), step=57),
]
place("torrent", "Monsoon crossing", "tamasa", [0, 73, pi], "pilot potter bharadvaja",
      dusk=.39, music="river-road", houses=[(-28, -61), (-18, -67)],
      marks=[(20, 49, "Flood marks"), (-23, 13, "Footbridge"), (29, 10, "Ledge"), (0, -20, "Fallen tree"), (-28, -61, "High ground")])
stops(
    stop(21, 51, "High water", "Find Venu above the flood", "wash", person="pilot"),
    stop(-5, 25, "The flood marks", "Read the water line", "stemd", talk="walk_rain", company="lakshmana sita pilot", verb="Inspect"),
    [stop(x, 10, name, action, task="fordstone" if x>0 else "fordrope", company="lakshmana sita pilot",
          verb="Cross", fork="Choose the footbridge or the stone ledge", route=name, key="river")
     for x,name,action in [(-23,"Footbridge","Use the swaying bridge"),(29,"Stone ledge","Take the exposed ledge")]],
    stop(0, -17, "The jam", "Free the path blocked by the storm", "treed", "vines", company="lakshmana sita pilot", verb="Free the trunk"),
    stop(-27, -56, "The dry bank", "Bring Venu back to his sister", "rejoinv", person="potter", company="lakshmana sita pilot"),
    stop(-17, -62, "Ten rainy seasons", "Visit Sutikshna once more", "tenrains", person="bharadvaja"),
)
place("agastya", "The sage’s gift", "rain", [36, 69, pi], "vasishtha", music="river-road",
      houses=[(29, 47), (18, 46)], marks=[(29, 47, "Agastya"), (-34, -17, "High branch"), (-14, -31, "To Panchavati")])
stops(
    stop(29, 52, "The southern sage", "Visit Agastya’s hermitage", "bowstand", person="vasishtha"),
    stop(20, 51, "The bow of Vishnu", "Receive the bow from Agastya", "agastyabow", "oath", person="vasishtha", verb="Take bow", after="directions"),
    stop(-34, -17, "A shadow overhead", "Find the shadow among the branches", "wing", verb="Call out"),
    stop(-19, -31, "An old friend", "Meet Jatayu by the water", "perch", "soar", verb="Greet Jatayu"),
)
place("panchavati", "Panchavati", "vatsa", [-31, 76, pi], lead="lakshmana", music="river-road",
      houses=[(-8, -16)], marks=[(-8, -16, "New home"), (-34, -47, "Banyan stair"), (35, -49, "Shingle"), (0, -68, "Godavari")])
stops(
    stop(-9, -9, "Five banyans", "Find the banyans by the Godavari", "roots", person="rama", talk="walk_godavari"),
    [stop(x,z,name,"Follow the "+name.lower(),scene,verb="Choose path",fork="Find a path from the water to the cottage",route=name,key="water")
     for x,z,name,scene in [(-34,-47,"Banyan stair","reedbed"),(35,-49,"Shingle","shingle")]],
    stop(32, 22, "Forked branches", "Select timber for the cottage", "polesv", "timber", verb="Gather poles"),
    stop(-8, -11, "A roof for three", "Raise the cottage beside the banyans", task="build", after="homev", verb="Raise frame"),
    stop(0, -53, "Winter morning", "Walk with Rama to the river", "wintry", person="rama"),
)
place("lances", "Fourteen lances", "vatsa", [0, -51, 0], "kaikeyi warden", music="empty-throne",
      houses=[(-8,-16)], marks=[(-8,-16,"Cottage"), (0, -68, "Godavari")])
stops(
    stop(0,-9,"The visitor", "Meet the visitor at the cottage", "stranger", "intercept", person="kaikeyi", after="scars appeal"),
    stop(0,3,"At the cottage", "Hold the open path to the house", "riders", "fourteen", company="", verb="Defend", after="secondappeal"),
)
place("refuge", "The cave", "vatsa", [-8, -11, .2], lead="lakshmana", music="empty-throne", dusk=.28,
      houses=[(-8,-16)], marks=[(-8,-16,"Cottage"), (0, -68,"Godavari"), (34,55,"Cave")])
stops(
    stop(-8,-11,"A rising cloud","Listen to Rama", "cloud", auto=True),
    [stop(x,z,name,"Guide Sita along the "+name.lower(),scene,task="knots" if x<0 else "reeds",company="sita",verb="Take path",fork="Lead Sita by the rocks or by the stream",
          route=name,key="shelter")
     for x,z,name,scene in [(-36,18,"Rock path","highpath"), (32,-43,"Stream path","lowpath")]],
    stop(34,53,"The cave","Bring Sita to the cave", "listenbow",person="sita",company="sita",talk="walk_cave"),
)
place("janasthana", "Janasthana", "rain", [0,31,pi], "warden guha ferryman pilot", music="empty-throne", dusk=.29,
      marks=[(0,19,"Front rank"),(0,-17,"Standards")])
stops(
    stop(0,21,"Fourteen thousand","Break Khara’s encirclement","surround","flank",company="",verb="Stand ground"),
    stop(-4,16,"The Gandharva weapon","Meet the massed attack","gandharva","gandharva",company="",verb="Draw bow"),
    stop(1,12,"Dushana","Stop the commander’s chariot","axe","axle",company="",verb="Take aim"),
    stop(1,9,"The iron bar","Face Dushana on foot","iron","club",company="",verb="Engage"),
    stop(-3,7,"Three commanders","Hold the line against the three","trio","commanders",company="",verb="Engage"),
    stop(1,4,"Five thousand arrows","Find a clear line to the ranks","thousands","storm",company="",verb="Draw bow"),
    stop(0,1,"The captains","Face Khara’s twelve captains","captains","captains",company="",verb="Stand fast"),
)
place("trishira", "Three arrows", "rain", [0, 12,pi], "warden guha", music="empty-throne",dusk=.34)
stops(
    stop(0,7,"Three arrows","Intercept Trishira’s circuit","three","circuit",company="",verb="Challenge"),
    stop(0,2,"On foot","Answer the three arrows","onfoot","triple",company="",verb="Take aim"),
)
place("khara", "The last chariot", "rain", [0, 6, pi], "warden", music="empty-throne", dusk=.4)
stops(
    stop(0, 1,"The last chariot","Hold your ground against Khara","challenge","barrage",company="",verb="Face Khara"),
    stop(-3, -2,"Agastya’s bow","Stand beneath the broken standard","shattered","wheel",company="",verb="Change bows"),
    stop(0, -5,"The mace","Face Khara’s challenge","brokenwheel","mace",company="",verb="Stand ready"),
    stop(0, -8,"The sala tree","Turn towards the broken trunk","sala","tree",company="",verb="Intercept"),
    stop(0, -11,"Indra’s arrow","Take the last shot","indra","last",company="",verb="Nock arrow",after="quiet"),
)
place("homefire", "The evening fire", "vatsa", [26, 63, pi], "potter", dusk=.52, music="river-road",
      houses=[(-8,-16)], marks=[(-8,-16,"Cottage"),(0, -68,"Godavari"),(34,55,"Cave")])
stops(
    stop(26,63,"The quiet","Join Sita and Lakshmana","recovery",auto=True),
    stop(-6, 13,"A count of hands","Find the families at the tree line","rollcall",person="potter",talk="walk_reeds"),
    stop(-8,-11,"The evening fire","Return home together","threshold","seat",verb="Take a seat",after="embersv"),
)
if __name__ == "__main__":
    (OUT / "dandaka-ways.json").write_text(json.dumps({"areas": areas}, indent=1)+"\n", encoding="utf8")
    print(len(areas), "places,", sum(len(page["legs"]) for page in areas.values()), "objectives")
