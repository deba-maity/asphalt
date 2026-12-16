"""A place has a target, an optional short scene, then a playable consequence.
Coordinates refer to the real paths, in metres. Branches rejoin at the next entry.
"""
def place(x,z,name,action,scene="",task="",piece="Ring",person=""):
    return dict(x=x,z=z,title=name,action=action,scene=scene,task=task,piece=piece,person=person)
def fork(a,b):
    return {"options":[a,b]}

routes={
    "ford": [
        place(0,68,"A call across the river","Listen at the first arch","ford",piece="Arch"),
        place(-34,58,"The missing musicians","Speak with the drummer","drummer","echo1","Fig","ketu"),
        place(0,46,"The divided river","Look for a crossing","choice",piece="Ring"),
        fork(place(-33,43,"The western ferry","Free the knotted mooring","rope","rope1","Ferry","ketu"),
             place(33,43,"The eastern shallows","Read the stepping stones","stones","stones","Step")),
        place(0,15,"A pipe among the reeds","Answer the far bank","reed","echo2","River","ketu"),
        place(-42,12,"The gardeners’ sluice","Lead the water to the trees","gates","canal1","Dome"),
        place(31,9,"The old causeway","Turn the last water gate","","canal2","Ghat"),
        place(32,-29,"A ribbon in the branches","Untangle the musicians’ ribbons","","rope2","Fig"),
        place(-25,-41,"The far island","Find the piper by the old tree","sister",piece="Mango",person="malini"),
        place(-22,-65,"A familiar tune","Bring the siblings together","reunion","echo3","Flowers","malini"),
        place(0,-76,"Mithila awaits","Lead the musicians to the city","threshold",piece="Arch"),
    ],
    "city": [
        place(0,62,"Under the flower strings","Meet the procession","city",piece="Flowers",person="malini"),
        fork(place(-44,48,"The potters’ lane","Restore the cart ropes","potter","rope3","Pots","ketu"),
             place(44,48,"The weavers’ street","Rejoin the threads","weaver","weave1","Silks","malini")),
        place(0,33,"A drum in a hundred","Pick out the river call","drums","echo4","Ring","ketu"),
        place(22,0,"The thirsty square","Find the old fountain","shade","canal3","Dome","malini"),
        place(-44,0,"The water sellers","Join the fountain to the spring","","canal4","Leaf"),
        place(-22,-24,"The eastern troupe","Answer the cymbals","","echo5","Sweets","ketu"),
        place(44,-24,"Dancers in the street","Repair the festival canopy","","weave2","Silks"),
        place(0,-48,"The first note","Gather the procession","welcome","echo6","Ring","malini"),
        place(-22,-72,"The blue silk","Follow Malini to the palace","palace",piece="River",person="malini"),
    ],
    "court": [
        place(0,65,"The pools of Janaka","Read the entrance inscription","pool",piece="Arch"),
        place(-44,48,"The river banner","Raise the blue standard","blue","weave3","River"),
        place(22,48,"Water and stone","Complete the garden channel","","canal5","Ring"),
        place(44,0,"The sun banner","Free the gold tassels","sun","rope4","Sun"),
        place(-22,0,"A garden after dark","Restore the courtyard lamps","lotus","lamps1","Lotus"),
        place(-44,-48,"The leaf banner","Read the green embroidery","","weave4","Leaf"),
        place(22,-48,"Four garden paths","Arrange the standards in order","","flags","Flowers"),
        place(0,-62,"A question at the gate","Return to the sage","court",piece="Ring",person="vishvamitra"),
        place(0,-77,"The assembly","Enter Janaka’s hall","assembly",piece="Arch"),
    ],
    "vigil": [
        place(-22,-68,"Word from Ayodhya","Hear Sita’s answer","return",piece="River"),
        place(0,-48,"The returning riders","Find Lakshmana at the square","evening","lamps2","Ring"),
        place(44,-24,"Two families","Make a wedding garland","flowers","weave5","Silks","malini"),
        place(-22,-24,"Festival of light","Set the west lanterns alight","","lamps3","Sweets"),
        place(22,24,"Room for the elders","Clear the knotted awnings","","rope5","Pots"),
        place(0,72,"The long road from home","Welcome your father","father",piece="Arch",person="dasharatha"),
        place(-44,48,"A walk together","Show Dasharatha the market","escort",piece="Pots",person="dasharatha"),
        place(-22,0,"A light on the steps","Kindle the way across the square","","lamps4","Ring"),
        place(44,0,"Two households","Bring the fathers together","household",piece="Leaf",person="janaka"),
        place(0,-24,"A thousand flames","Illuminate the bridal path","lamps","lamps5","Flowers","malini"),
        place(-44,-48,"One more call","Play the song for the families","quiet","echo7","Ring","ketu"),
        place(22,-48,"Flowers for the pavilion","Finish the marriage garland","","weave6","Urn"),
        place(0,-74,"The promise at Mithila","Go to Sita","home",piece="Arch",person="malini"),
    ]
}
