# Principal studies, 28 December

Continue only in exports/Cast-Refinement-28. Nothing in this folder is an approved campaign replacement. Do not overwrite the SS3 references or earlier character studies. Use a single worker and the hidden viewer. The evening selection requires an explicit art review at full size, at least 9 in each shot, and sign-off in the review log. Compare against the requested quality bar even if a version is technically valid.

Use the variables and directory in Workflow.md. Build the four names Rama, Sita, Lakshmana and Ravana with the dedicated program. Other costumes take build.py. After shader edits copy nested files too. All commands run from the ramayana repository root.

```powershell
$names = @("Ravana")
& $py -B "$source/Principals/make.py" @names
foreach ($sub in @("", "/mithila/space", "/mithila/space/promise", "/mithila/space/kosala")) {
    Copy-Item -Path "$source/Stage$sub/*.gd*" -Destination "$cache/Stage$sub" -Force
}
& $py -B "$source/views.py"
$env:RETAKE = "1"
$env:WIDTH = "2048"
& $py -B "$source/capture.py" $godot @names
node "$source/validate.cjs" @names
& $py -B "$source/review.py"
```

Run the viewer with silent.py via capture.py. It uses an isolated Windows desktop. Never start Godot visibly. Extra angular studies can be sent to a temporary directory via the OUTPUT variable, then silent.py with the Godot executable and model names. VIEWS selects which slots to render, ANGLE is a JSON object with camera overrides such as yaw, time, dist and fov.

- Source/Principals.json contains the camera settings, time and eye offsets. The source facial rigs and motion curves are under Principals/Origin and Principals/Movement. Keep the rigs paired with their own painted charts and expressions.
- The portrait mesh includes sparse control data, matching shader charts in primitive extras and native glTF appearance. Stage/load_actor.gd selects the studio channels. The iris, brow and powder treatment is in Stage/mithila/space/promise/portrait.gdshader. Stage/lens.gdshader includes contact and grazing light. A blunter neck edge on the brothers was caused by compressed topology just above the clavicles. Correct it in clavicle.py, not by disabling all contact effects.
- The shoulder and elbow controls use myology.olecranon and the matching rotations in action.py. The quiver moves on the existing TravelReed joints in pinaka.py. keyura.py uses sections.py to fit jewellery to actual cross-sections. fabric.py controls the folds and clasp. The temple marks are material changes. Lakshmana and Rama need separate expression and hair assessments.
- Ravana's crown and trident are in Principals/lanka.py. The cheek and moustache hair is in locks.py, with jaw depths measured from the expression surface. armour.py builds the raised collar, belt, chains and greaves. makara.py shapes three overlapping plates on each shoulder, with horns and relief faces. kavacha.py follows the spine. ashva.py fits the shoes in the standing foot plane. Check side views, staff grip, shoulder clearance and lower hem.

## Brothers

The current Rama study passes the three preview angles. Check the silhouette before changing the full-height camera. The drawn bow needs vertical clearance for its tip. Keep archery and sentinel in Principals/action.py paired with dhanush.py and steel.py. The small fittings in torque.py bind as rigid objects to averaged skin weights. A full cord remains flexible, a single bead does not. The quiver straps use the new welt and stitched edge. Maintain that split on each rebuild.

Wedding and coronation motion is in appearances.py (namaste and abhaya). Wreath.py generates the flower loops and enamel collar. RamaKing uses coronation.py and flattens the knot under the crown. Road cloth picks up ceremony or forest dye in Stage/load_actor.gd. The forest prince uses the second bow variant and an independent head track. Camera and timing for all costumes are in wardrobe_views.py. Lakshmana still needs a more natural wrist with the sword drawn and less inflated deltoids. Revisit the fingers behind the groom's thumb, prominence of the king's crown, and the dark diagonal shadow at the abdomen during the ceremony. The alternate costumes are scored separately.
