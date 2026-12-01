const dares = {
  hana: {
    prompt: "Next bend. Hold a thirty-metre drift through the apex.",
    goal: "Drift 30 m through the apex", target: 30, unit: "m",
    made: "Thirty metres sideways, and now you’re shy? Come in.",
    missed: "You let go too soon. Here, take my hand instead.",
  },
  mira: {
    prompt: "Two seconds of nitro. Hold it down for me.",
    goal: "Hold nitro", target: 2, unit: "s", seconds: 18,
    made: "That rush? I felt it all the way up here.",
    missed: "Saving the fireworks for upstairs, were you?",
  },
  vega: {
    prompt: "Three gates. Keep your thumb off the nitro.",
    goal: "Pass gates without nitro", target: 3, unit: "gates",
    made: "A full bottle and a room key. Good night already.",
    missed: "Tomorrow I’m moving that boost button.",
  },
  sable: {
    prompt: "Two separate slides. Ten metres each. Make them count.",
    goal: "Land two 10 m drifts", target: 2, unit: "slides", seconds: 32,
    made: "Two clean slides. You can lead the next dance.",
    missed: "We owe each other a second dance.",
  },
  jules: {
    prompt: "A hundred and twenty metres. Bring me through without a scratch.",
    goal: "Drive 120 m without contact", target: 120, unit: "m",
    made: "No scratches. Breakfast is on me.",
    missed: "I felt that bump. You’re buying breakfast.",
  },
  noor: {
    prompt: "One-twenty for three seconds. Let me hear it.",
    goal: "Hold 120 km/h", target: 3, unit: "s", seconds: 22,
    made: "That engine’s quiet now. My heart isn’t.",
    missed: "You eased off. Walk me in nice and slow.",
  },
};

export function createCrewDare(id, mode) {
  if ((mode !== "sprint" && mode !== "race") || !Object.hasOwn(dares, id)) return null;
  return new CrewDare(id);
}

class CrewDare {
  constructor(id) {
    this.id = id;
    this.script = dares[id];
    this.state = "waiting";
    this.value = 0;
    this.run = 0;
    this.remaining = this.script.seconds;
    this.notice = 0;
    this.grace = id === "vega" || id === "jules" ? 3 : 0;
  }
  settle(state) {
    if (this.state === "active") {
      this.state = state;
      this.notice = 4;
    }
  }
  bump() {
    if (this.id === "jules" && this.grace <= 0) this.settle("missed");
  }
  gate() {
    if (this.state === "active" && this.id === "vega" && this.grace <= 0) this.value++;
  }
  update(p, world, laps, dt) {
    if (this.state === "waiting") {
      const gates = world.route.length;
      const lapProgress = ((p.next || gates) - 1) / gates;
      if (p.lap + lapProgress < laps * .4 || p.pit) return;
      if (this.id === "hana") {
        if (p.cut || p.roadBranch || !Number.isFinite(p.courseDistance)) return;
        // Call the first actual turn ahead, with room to hear the instruction.
        // A turn already underneath the car belongs to the previous approach.
        const length = world.courseLength;
        let nearest = Infinity;
        for (const bend of world.corners) {
          const ahead = (bend.distance - p.courseDistance + length) % length;
          if (ahead < nearest) { nearest = ahead; this.bend = bend; }
        }
        if (nearest < 75 || nearest > 220) return;
      }
      this.state = "active";
      return;
    }
    if (this.state !== "active") { this.notice = Math.max(0, this.notice - dt); return; }
    if (p.pit) return;
    if (this.grace > 0) { this.grace = Math.max(0, this.grace - dt); return; }
    const slide = p.dareDriftStep || 0;
    switch (this.id) {
      case "hana": {
        const length = world.courseLength;
        const offset = (p.courseDistance - this.bend.distance + 1.5 * length) % length - length / 2;
        if (offset > 45) { this.settle("missed"); return; }
        if (Math.abs(offset) <= 45 && !p.roadBranch && !p.cut && p.speed > 0 && slide > 0) {
          this.value += slide;
          if (offset < 0) this.enteredSliding = true;
          if (offset >= 0 && this.enteredSliding && this.value >= this.script.target) this.settle("made");
        } else { this.value = 0; this.enteredSliding = false; }
        return;
      }
      case "mira":
        this.value = p.boosting ? this.value + dt : 0;
        break;
      case "vega":
        if (p.boosting) this.settle("missed");
        break;
      case "sable": {
        const previous = this.run;
        this.run = slide > 0 ? previous + slide : 0;
        if (previous < 10 && this.run >= 10) this.value++;
        break;
      }
      case "jules":
        if (p.onRoad && p.speed > 0) this.value += p.dareTravelStep || 0;
        break;
      case "noor":
        this.value = p.speed * 5.7 >= 120 ? this.value + dt : 0;
        break;
    }
    if (this.value + 1e-6 >= this.script.target) this.settle("made");
    if (this.remaining != null) {
      this.remaining -= dt;
      if (this.remaining <= 0) this.settle("missed");
    }
  }
  result() {
    this.settle("missed");
    if (this.state === "waiting") return null;
    return { id: this.id, state: this.state, goal: this.script.goal, line: this.script[this.state] };
  }
  progressLabel() {
    const {goal, target, unit} = this.script;
    if (this.state !== "active") return goal;
    if (this.grace > 0) return goal + " · ready in " + Math.ceil(this.grace);
    const progress = Math.min(target, this.value);
    const count = unit === "s" ? progress.toFixed(1) : Math.floor(progress);
    const turn = this.bend ? " · " + this.bend.label.toLowerCase() : "";
    const clock = this.remaining == null ? "" : " · " + Math.ceil(this.remaining) + "s left";
    return goal + turn + " · " + count + "/" + target + " " + unit + clock;
  }
}
