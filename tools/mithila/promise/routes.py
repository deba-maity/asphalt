"""Only story beats and archery. Keep historic checkpoint numbers for save migration."""
def place(step, x, z, name, action, scene="", task="", piece="Ring", person=""):
    return dict(step=step, x=x, z=z, title=name, action=action, scene=scene, task=task,
                piece=piece, person=person)


routes = {
    "ford": [
        place(0, 0, 78, "The bow of Kosala", "Draw your bow", task="practice"),
        dict(step=3, options=[
            place(3, -33, 41, "Pontoon bridge", "Cross on the lashed boats", task="bridge", piece="Ferry"),
            place(3, 33, 41, "Stepping stones", "Cross the eastern shallows", task="stones", piece="Step"),
        ]),
        place(6, 31, 9, "The flooded causeway", "Shoot the sluice release", "gates", "sluice"),
        place(10, 0, -76, "Mithila awaits", "Meet Vishvamitra at the gate", "threshold", piece="Arch"),
    ],
    "city": [
        place(0, 0, 62, "Under the flower strings", "Ask the way to the palace", "city", person="malini"),
        place(8, -22, -72, "The blue silk", "Reach the garden gate", "palace", piece="River", person="malini"),
    ],
    "court": [
        place(0, 0, 65, "The pools of Janaka", "Look into the pools", "pool", piece="Arch"),
        place(1, -44, 48, "The river banner", "Find the blue pennant", "blue", piece="River"),
        place(8, 0, -77, "The assembly", "Enter Janaka’s hall", "assembly", piece="Arch"),
    ],
    "vigil": [
        place(0, -22, -68, "Word from Ayodhya", "Hear Sita’s answer", "return", piece="River"),
        place(1, 0, -48, "The returning riders", "Look for the riders", "evening"),
        place(5, 0, 72, "The long road from home", "Welcome your father", "father", person="dasharatha"),
        place(6, -44, 48, "A walk together", "Show Dasharatha the market", "escort", person="dasharatha"),
        place(8, 44, 0, "Two households", "Bring the fathers together", "household", person="janaka"),
        place(12, 0, -74, "The promise at Mithila", "Go to Sita", piece="Arch"),
    ],
}
