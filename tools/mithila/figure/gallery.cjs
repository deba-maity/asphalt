// Package game captures and fixed-pose Godot renders. No network dependencies.
"use strict"
const fs=require("node:fs")
const path=require("node:path")
const assert=require("node:assert/strict")
const root=path.resolve(__dirname,"../../..")
const records=path.join(root,"exports/ramayana-evidence")
const studio=path.join(root,"tools/cache/mithila-portraits")
const dest=path.join(root,"exports/Mithila-Character-Review.html")
const rows=[]
const finalCapture="figure-last-pass"
const gameSets=["figure-baseline",finalCapture]
function json(...parts){return JSON.parse(fs.readFileSync(path.join(records,...parts),"utf8"))}
function frame(file,render,format="jpeg"){
  const bytes=fs.readFileSync(file)
  assert.ok(bytes.length>2000,file)
  return {render,src:"data:image/"+format+";base64,"+bytes.toString("base64")}
}
function addPair(group,key,title,note,files,pose){
  assert.ok(files[0].src!==files[1].src,key)
  rows.push({group,key,title,note,pose,files})
}
function pose(group,model,id,title,note){
  const files=["original","final"].map(label=>{
    const file=path.join(studio,"fig-"+model+"-"+label,id+".png")
    const image=fs.readFileSync(file)
    const w=image.readUInt32BE(16),h=image.readUInt32BE(20)
    assert.equal(w,1024)
    assert.equal(h,944)
    return frame(file,w+" × "+h,"png")
  })
  addPair(group,model+"/"+id,title,note,files,true)
}
const locations=["figure-scene-original",finalCapture]
const garden=["figure-garden-original",finalCapture]
for(const folder of [...locations,...garden])assert.deepEqual(json(folder,"errors.json"),[])
function game(group,id,title,note,folders=gameSets){
  const files=folders.map(folder=>{
    const item=json(folder,"photos.json").find(r=>r[0]===id)
    assert.ok(item,id)
    return frame(path.join(records,folder,id+".jpg"),item[5].join(" × "))
  })
  addPair(group,id,title,note,files,false)
}
for(const folder of gameSets)assert.deepEqual(json(folder,"errors.json"),[])
pose("Rama","r","front","The archer’s build","Follow the line from the neck over the deltoids and down to the forearms. The armlets, beads and leather strap have been fitted to the new shape.")
pose("Rama","r","close","Cheek and jaw","Compare the transition from the cheek to the chin below the curl of hair.")
pose("Rama","r","profile","In profile","The lower face narrows toward the chin. The neck now widens into the shoulders.")
pose("Rama","r","full","Head to heel","Compare the balance of the chest, waist, thighs and calves.")
pose("Rama","r","back","The quiver","The shoulder blade, quiver and crossed straps are visible from the playing angle.")
game("Rama","road-0","At the edge of the forest","Rama turns to listen while Lakshmana speaks. Both brothers wear the journey costume.")
game("Rama","road-2","The travellers’ story","Rama asks the sage about the bow. The camera holds on his face and right shoulder.")
game("Rama","road-2-walk-2310","A moment of thought","The new focus separates Rama from the distant city.")
game("Rama","ford-0-scene-5220","Listening across the river","The necklace and leather strap move with the chest as he answers.")
game("Rama","ford-1-scene-6500","The beat","The archer turns toward the musician with Lakshmana behind him.")
game("Rama","janaka-2","Before the bow","Compare the stance with the outline of his arms in the opening scene.")
pose("Rama","rama-wedding","front","The wedding drape","The groom has a different sash and garland. Both follow the broader figure.")
game("Rama","wedding-3","A promise to Sita","The sleeve, beads and garland frame the gesture across the heart.")
game("Rama","wedding-7","By firelight","The angle of Rama’s head exposes the edge of his jaw and cheek.")
pose("Lakshmana","l","front","The younger brother","The chest and arms have more volume while the waist and shoulders keep a distinct silhouette.")
pose("Lakshmana","l","close","The younger face","Look at the cheek, the jaw under the earring and the curve around the mouth.")
pose("Lakshmana","l","profile","The profile","The neck supports the skull more fully beneath the shorter hair.")
pose("Lakshmana","l","full","Standing posture","The lower legs now carry the weight of the torso.")
pose("Lakshmana","lakshmana-wedding","front","Witness at the wedding","Lakshmana’s ceremonial clothing fits over the same athletic frame.")
game("Lakshmana","road-0-walk-3480","The first question","The red sash crosses the chest as the focus moves to Lakshmana.")
game("Lakshmana","ford-0-scene-1450","At the water’s edge","The brothers face each other on the riverbank.")
game("Lakshmana","ford-0","Down to the ford","A view from behind shows how the two shoulder lines differ in play.")
game("Lakshmana","ford-5-scene-1850","The gardeners’ sluice","The new reverse angle brings Lakshmana and the wheel into view as he explains the channels.",locations)
game("Lakshmana","court-7","The palace walkway","Lakshmana keeps pace with Rama among the guests.")
game("Lakshmana","vigil-1-scene-4400","The riders return","Watch the response to news of his father in the dusk lighting.",locations)
pose("Sita","s","front","Standing in court","The sleeves sit over fuller upper arms. The wrists and bangles have been refitted at the same time.")
pose("Sita","s","close","Cheeks and chin","Look from the temples to the cheeks and along the lower jaw.")
pose("Sita","s","profile","The braided hair","The profile shows the brow, the chin and the change in the line of the neck.")
pose("Sita","s","full","At rest","The stance and the fall of the embroidered cloth can be compared at full length.")
game("Sita","court-1-scene-1100","A memory of the palace","Father and daughter recall the courtyard.")
game("Sita","janaka-1","Facing the court","Sita reaches toward Rama as she speaks to her father.")
game("Sita","janaka-1-walk-3560","A closer look","Her expression changes as the camera holds on her face.")
pose("Sita","b","front","Bridal dress","The veil, necklaces, garlands and bangles move with the revised figure.")
game("Sita","wedding-2","A vow before both families","The full veil and the drape over the shoulder are visible beside the fire.")
game("Sita","wedding-6","A quiet reply","Compare her lowered gaze with the court portrait.")
for(const [model,title,note] of [
  ["vishvamitra-road","Vishvamitra","The former warrior keeps a leaner build, with more support through his forearms and shoulders."],
  ["janaka-janaka","Janaka","His rounded torso and strong arms distinguish him from the archers."],
  ["dasharatha-wedding","Dasharatha","The king’s chest and upper arms retain the breadth of an older warrior."],
  ["ketu-janaka","Ketu","The drum strap rests across the musician’s chest."],
  ["malini-janaka","Malini","The green silk sleeves and cuffs now fit the fuller arms."]])pose("The court",model,"front",title,note)
game("The court","road-1","The sage’s staff","Vishvamitra carries his staff as he speaks to the brothers.")
game("The court","road-3","The sage’s reply","Compare the brow, temples and cheeks in close view.")
game("The court","ford-1-scene-3550","Ketu at the ford","The musician’s shoulder carries the weight of his drum.")
game("The court","city-7-scene","The first note","Ketu raises his hand before the procession.")
game("The court","ford-8-scene-1930","Malini at the crossing","The curve of the forearm and the wrist remain visible during her gesture.")
game("The court","city-1-1-scene-1600","The dyers’ street","Malini shows the brothers the path through the market.")
game("The court","court-1-scene-6170","A father’s reply","Janaka recalls the steps in the palace gardens.")
game("The court","thunder-2-walk-1100","Send for the family","The king raises his arm as Sita stands beside him.")
game("The court","vigil-5-scene-2310","Dasharatha arrives","Compare the king’s face and chest beneath the evening lamps.")
game("The court","wedding-1","Janaka’s blessing","Watch the hand and the outline of the shoulder in his ceremonial gesture.")
game("Mithila","ford-2-walk-1.4","A choice of crossings","Look past the brothers to the bank, water and trees.")
game("Mithila","ford-3-1-walk--3.6-181-18","The eastern shallows","The stepping stones and the new banks sit below the branches of the riverside trees.",locations)
game("Mithila","city-0-walk-7-180-7","The processional arch","The lines of flowers and leaves lead through an arcade of market stalls.",locations)
game("Mithila","city-1-1-walk-1.8-90-14","The weavers’ stall","Folded bolts of fabric catch the light beneath a striped awning.",locations)
game("Mithila","city-1-walk-1.8-270-14","The potters’ stall","Compare the vessels, handles and painted bowls under the canopy.",locations)
game("Mithila","city-3","The old fountain","The market opens onto the square and its central fountain.")
game("Mithila","court-0","The garden entrance","The paving and greenery frame the approach to the courtyard.")
game("Mithila","court-2-walk--6.81-225-19","The lotus pool","Water lilies and floating leaves surround the central fountain in the palace gardens.",garden)
game("Mithila","janaka-0","The king’s assembly","This wide shot puts the family and the onlookers on the same scale.")
game("Mithila","vigil-3","Evening preparations","Compare the stalls and the light along the wedding road.")
game("Mithila","vigil-9-walk-7-180-5","The bridal path","Flower strings and light from the lamps guide the brothers toward the ceremony.",locations)
game("Mithila","wedding-0","Two families","The wrapped columns, flowers, lamps and the stepped altar surround the couple.")
game("Mithila","wedding-4","The open palm","The fire burns between the two figures as Sita offers her hand.")
game("Mithila","wedding-5","The first step","The couple begin the walk with both families watching.")
game("Mithila","wedding-5-walk-4950","Around the fire","The turning couple pass behind the carved altar as the petals fall.")
game("Mithila","wedding-8","The joined hands","The fingers rest together and the bangles follow the wrists.")
game("Mithila","wedding-9","The final shot","At the edge of the inlay the lamp shadows now follow the floor levels.")
const keys=rows.map(r=>r.key)
assert.equal(new Set(keys).size,rows.length)
const games=rows.filter(r=>!r.pose)
const baseline=json(gameSets[0],"photos.json").map(r=>r[0])
assert.equal(games.length,baseline.length+8)
for(const key of baseline)assert.ok(keys.includes(key),key)
const captured=json(finalCapture,"photos.json").map(row=>row[0])
assert.deepEqual(captured.sort(),games.map(pair=>pair.key).sort())
const template=fs.readFileSync(path.join(__dirname,"gallery.html"),"utf8")
fs.writeFileSync(dest,template.replace("[[PAIRS]]",()=>JSON.stringify(rows)))
console.log("Studio pairs",rows.length-games.length,"Game pairs",games.length,"Bytes",fs.statSync(dest).size)
