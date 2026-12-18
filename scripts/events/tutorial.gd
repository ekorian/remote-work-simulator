class_name Tutorial
extends GameSystem
## Tutorial — a checklist in the corner, one short list per day, that
## advances when the player actually does the thing. It never pauses the
## game or takes control away. Each day introduces what the week's
## progression calls for: Monday the controls and lying, Tuesday automation,
## Wednesday the ledger, Thursday failures and combinations, Friday the review.

## One step: {id, title, text, at (object id the marker points to), habit (only for characters with one)}.
const DAYS := [
	[
		{"id": "move", "at": "workstation", "title": "Get up", "text": "Look around with the mouse, walk with WASD (Shift to hurry). Follow the yellow marker to your desk."},
		{"id": "desk", "at": "workstation", "title": "Clock in", "text": "Put the dot on the Work Computer and press E. The clock starts when you do."},
		{"id": "reply", "at": "workstation", "title": "Answer {boss}", "text": "His message is on the Today screen with the answers under it. Pick one before the timer runs out. Any tag but RED is safe: RED is real work, and costs Health."},
		{"id": "fake", "at": "workstation", "title": "Look busy", "text": "Still on Today: post a fake progress update on a ticket (the first one lands at 09:11), or send the fake status report. It feeds your Productivity Illusion, and nothing gets done."},
		{"id": "leave", "title": "Walk away", "text": "Press Esc to leave the desk. In a few minutes your status turns Away, and an absence nobody can explain raises Suspicion."},
		{"id": "habit", "habit": true, "title": "Feed the habit", "text": "It is in your pocket. Press 1 to take it out, then left click. Keep the bar under your stats out of the red."},
		{"id": "snack", "at": "fridge", "title": "Eat something terrible", "text": "There is junk food lying about the flat. Put the dot on some and press E to pick it up, then left click to eat. Right click puts it down, Q throws it."},
		{"id": "relax", "at": "sofa", "title": "Now do nothing", "text": "Sofa, TV, console. Leisure restores Health and Energy, and paid slacking is what your grade is made of. E stops early."},
		{"id": "standup", "at": "workstation", "title": "Survive the standup", "text": "A meeting will ring at 09:30. Join it at the computer or on your phone (Tab), or find a way out of it. Meetings drain Health; missing them raises Suspicion."},
		{"id": "excuse", "at": "workstation", "title": "Tell your first lie", "text": "Pick 'Make an excuse...' under a message, or 'Excuse...' on a meeting. Every lie is remembered: don't do anything that contradicts it while it lasts."},
	],
	[
		{"id": "shop", "at": "gaming_pc", "title": "Automate your presence", "text": "MouseMover.exe is on sale today. Use the Gaming PC (the dark desk with the RGB strip, in the home office) and buy it from ShadyDeals.biz."},
		{"id": "enable", "at": "keyboard", "title": "Switch it on", "text": "Use the Keyboard & Mouse on your work desk, or the Gadgets app, to switch it ON. Your status stays green while you roam."},
		{"id": "roam", "at": "sofa", "title": "Slack while it covers", "text": "With MouseMover running, go and do something better. Gadgets wear out: service them before they fail."},
		{"id": "ally", "at": "workstation", "title": "Make an ally", "text": "Colleagues you leave hanging may tell {boss}. Ones who like you cover for you instead. Pick up when one calls, do one a favour, or open their chat for small talk."},
		{"id": "town", "at": "front_door", "title": "Go out", "text": "The front door is in the living room. Shops across the road, a Tabac next door on your right, a park at the far end. Lunch (12:00 to 12:45) is the safe time: nobody minds seeing you out."},
	],
	[
		{"id": "ledger", "at": "workstation", "title": "Read your Alibi Ledger", "text": "{boss} is getting suspicious and now checks your stories. Open Gadgets on the work computer: the ledger lists every claim and what would expose it."},
		{"id": "evidence", "title": "Lie with evidence", "text": "Back a story up before you tell it: unplug the router for an outage, block your calendar for a conflicting meeting, print a doctor's note. Evidence shows as a green tag."},
	],
	[
		{"id": "service", "at": "keyboard", "title": "Service your gadgets", "text": "Worn gadgets fail, and every failure has consequences. Service them at the Keyboard & Mouse or in Gadgets (costs Energy)."},
		{"id": "combo", "at": "workstation", "title": "Run a combination", "text": "Some gadgets work better together, at a higher risk. Run two that combine (Gadgets shows which) and watch your Heat."},
	],
	[
		{"id": "review", "at": "workstation", "title": "Survive the review", "text": "15:30: the weekly performance review. It cannot be avoided, and it is built from everything you did this week."},
	],
]

## What the job is, told once before Monday starts. The character's own
## story (CharacterDef.story) comes first.
const BRIEF := [
	"You work from home for SynerCorp. Nobody there is sure what you do. Keep it that way.",
	"Get to Friday 17:00 still employed, without doing any actual work.",
]
const RULES := [
	"SUSPICION reaches 100: you are fired.",
	"HEALTH reaches 0: you burn out. Real work and meetings eat it; slacking brings it back.",
	"Looking busy (PRODUCTIVITY ILLUSION) keeps Suspicion down. Lies explain your absences, and cost ENERGY.",
]

const HINTS := {
	"away": "Your status is Away. Suspicion climbs until you look busy, or have an accepted excuse.",
	"low_energy": "Low Energy: you can't lie convincingly when exhausted. Eat, drink coffee, or nap.",
	"low_health": "Low Health. Console, TV, the sofa and food restore it. Meetings and desk time drain it.",
	"phone": "Press Tab for your phone: answer chats and calls from anywhere, while it has battery. Hold Alt to click things on screen.",
	"evening": "Work is over. Shop at the Gaming PC, recover, then sleep in the bed to start the next day.",
	"gadget_broke": "A gadget broke. Service your gadgets at the Keyboard & Mouse (it costs Energy).",
	"heat": "Running gadgets generate Heat. SynerWatch scans can catch you: switch things off before a scan.",
	"claim": "Your story is now in the Alibi Ledger. While it is active, some actions would contradict it: the desktop warns you.",
	"contradiction": "You were caught contradicting yourself. Whoever heard the story will want an explanation: answer them.",
	"favor": "Someone owes you a favour. Spend it on a colleague in SynerTeams: a ticket taken off your hands, a meeting skipped, a good word.",
	"fast": "Time fast-forwards during activities. Press E to stop early if something comes up.",
	"outside": "You are out. At home your status says Away unless a gadget or a story covers for you, and colleagues about town may recognise you during work hours. Lunch (12:00 to 12:45) and evenings are safe.",
	"spotted": "A colleague saw you in town during work hours and told your manager. Friends look the other way; lunch (12:00 to 12:45) and evenings are always safe.",
	"pockets": "That went in a pocket. 1 to 8 or the mouse wheel takes things out again; R puts away what you are holding.",
	"stuffed": "You are stuffed: you cannot eat any more for a while, and you walk slower until it settles.",
	"rubbish": "That leaves rubbish. Carry it to the Kitchen Bin, or throw it (Q) at one. A flat full of rubbish costs Health every morning.",
	"upgrade": "Gadgets can be upgraded at the Gaming PC: more reliable, less Heat, new abilities.",
	"colleague": "Colleagues remember who answers. Leave one hanging and they may tell your manager; be good to them and they become friends who cover for you.",
	"snitch": "A colleague you ignored just told your manager. In SynerTeams, each colleague's page shows how likely they are to do that.",
	"friend": "You made a friend. Open their chat in SynerTeams: friends never tell on you, and you can ask them for favours.",
	"casual_call": "A colleague is calling. These calls cost no Health and count as time off: pick up to make friends. Rejecting is safer than letting it ring out.",
	"habit": "A habit is running low: see the bar under your stats. What you need may be in a pocket (press its number, then left click); the What now line says where to get more.",
}

var on := false
var done := true
var ticked: Array = []           ## ids of the steps completed so far
var _moved := 0.0


func _ready() -> void:
	Bus.desktop_opened.connect(func(): tick("desk"))
	Bus.desktop_closed.connect(func(): tick("leave"))
	Bus.prompt_resolved.connect(func(_p, o): if not bool(o.get("expired", false)) and not bool(o.get("auto", false)): tick("reply"))
	Bus.action_performed.connect(_on_action)
	Bus.gadget_changed.connect(_on_gadget)
	Bus.prompt_added.connect(func(p): if Game.social.is_colleague(str(p.from)): hint("colleague"))
	Bus.activity_started.connect(_on_activity)
	Bus.meeting_changed.connect(_on_meeting)
	Game.time.minute_passed.connect(_on_minute)
	Game.day_started.connect(func(_d): Bus.tutorial_changed.emit())
	Game.presence.changed.connect(func(st): if st == "away" and Game.time.in_work_hours(): hint("away"))
	Game.time.phase_changed.connect(func(ph): if ph == "evening": hint("evening"))
	Game.economy.favors_changed.connect(func(v): if v > 0: hint("favor"))
	Game.deception.claim_added.connect(_on_claim)
	Game.deception.contradiction.connect(func(_c, _f): hint("contradiction"))


func setup_run() -> void:
	begin(false)


func begin(enabled: bool) -> void:
	on = enabled
	done = not enabled
	ticked = []
	_moved = 0.0


func save_state() -> Dictionary:
	return {"on": on, "done": done, "ticked": ticked}


func load_state(d: Dictionary) -> void:
	on = bool(d.get("on", false))
	done = bool(d.get("done", true))
	ticked = d.get("ticked", [])


# --- State -------------------------------------------------------------------

func steps_today() -> Array:
	## Today's list. Steps about a habit are only for characters who have one.
	var out: Array = []
	for st in DAYS[clampi(Game.time.day, 0, DAYS.size() - 1)]:
		if bool(st.get("habit", false)) and Game.needs.levels.is_empty():
			continue
		out.append(st)
	return out


func story() -> Array:
	## The opening cards: [{title, lines}]. Who you are, then what the job is.
	var who := Game.character()
	var cards: Array = []
	var own: Array = who.get("story", [])
	if not own.is_empty():
		cards.append({"title": Game.player_name(), "lines": own})
	cards.append({"title": "The job", "lines": BRIEF})
	var rules: Array = RULES.duplicate()
	var bars: Array = []
	for h in Game.needs.levels:
		bars.append(str(Needs.HABITS[h].name).to_upper())
	if bars.size() == 1:
		rules.append("%s: your habit. Keep the bar up, or everything gets harder." % str(bars[0]))
	elif bars.size() > 1:
		rules.append("%s: your habits. Keep the bars up, or everything gets harder." % ", ".join(bars))
	cards.append({"title": "How it ends", "lines": rules})
	return cards


# --- What now? -----------------------------------------------------------------

func advice() -> Dictionary:
	## The single most useful thing to do right now: {text, at, urgent}.
	## `at` is an object id for the marker ("" if there is nowhere to point).
	if not Game.active or Game.time.phase == "over":
		return {}
	var boss := Game.npcs.boss_name()
	if Game.time.phase == "evening":
		return _say("The day is over. Shop at the Gaming PC if you like, then sleep in the bed.", "bed")
	var ring := Game.comms.ringing()
	if not ring.is_empty() and not Game.comms.in_call():
		return _say("%s is ringing. Answer at the computer, or press Tab for your phone." % str(ring.title), "workstation", true)
	var need := Game.needs.lowest()
	if need != "" and Game.needs.out(need):
		return _need_advice(need, true)
	if Game.stats.get_value("health") < 30.0:
		return _say("You are burning out. Get away from the desk: sofa, TV, console, food.", "sofa", true)
	var waiting := Game.comms.pending()
	if not waiting.is_empty():
		var p: Dictionary = waiting[0]
		var left := int(p.due) - Game.time.now()
		var who := Game.npcs.first_name(str(p.from))
		if left <= 8:
			return _say("%s wants an answer: %d min left. Computer, or Tab for your phone." % [who, maxi(0, left)], "workstation", true)
	if Game.stats.get_value("energy") < 20.0:
		return _say("You are exhausted, and tired people lie badly. Eat something or brew a coffee.", "coffee")
	if need != "":
		return _need_advice(need, false)
	if not waiting.is_empty():
		return _say("%s is waiting for an answer. Computer, or Tab for your phone." % Game.npcs.first_name(str(waiting[0].from)), "workstation")
	if Game.time.in_work_hours() and Game.presence.absent():
		return _say("You show as Away and nobody knows why: Suspicion is climbing. Wiggle the mouse, or tell %s a story." % boss, "keyboard")
	if Game.time.in_work_hours() and Game.stats.get_value("ill") < 30.0:
		return _say("Nobody can tell what you do all day. Post a fake update at the computer.", "workstation")
	var next := Game.comms.next_meeting()
	if not next.is_empty() and int(next.start) - int(Game.time.minute) <= 12:
		return _say("%s at %s. Be near the computer, or keep your phone on you." % [str(next.title), Cfg.fmt_time(float(next.start))], "workstation")
	for t in Game.work.open_tasks():
		if int(t.due) - Game.time.now() <= 90 and not Game.work.task_looks_done(t) and str(t.by) == "" and str(t.blocked) == "":
			return _say("%s is due %s and looks untouched. Fake an update, or tell %s it is blocked." % [str(t.key), Game.work.due_text(int(t.due)), boss], "workstation")
	if Game.presence.at_desk:
		return _say("Nothing needs you. Press Esc and go and do nothing: that is what your grade is made of.", "")
	return _say("All quiet. Slack off: sofa, TV, console, town. Watch the corner of the screen for messages.", "")


func _say(text: String, at: String, urgent: bool = false) -> Dictionary:
	return {"text": text, "at": at, "urgent": urgent}


func _need_advice(habit: String, urgent: bool) -> Dictionary:
	var fix := str(Needs.HABITS[habit].fix)
	var slot := 0
	for it in Game.home.carried():
		if habit in Game.needs.feeds(Game.home.food(it)) and not bool(it.get("trash", false)):
			if str(it.id) == Game.home.held:
				return _say("You %s %s. It is in your hand: left click." % ["NEED" if urgent else "want", fix], "", urgent)
			return _say("You %s %s. There is one in your pocket: press %d, then left click." % ["NEED" if urgent else "want", fix, slot + (0 if Game.home.held != "" else 1)], "", urgent)
		slot += 1
	if habit == "drink" and int(Game.home.things.get("beers", 0)) > 0:
		return _say("You %s %s. There is beer in the fridge." % ["NEED" if urgent else "want", fix], "fridge", urgent)
	var from := Game.home.supplier(habit)
	if not from.is_empty():
		return _say("You %s %s and you have none. %s" % ["NEED" if urgent else "want", fix, str(Home.DIRECTIONS[str(from.shop)])], str(from.shop), urgent)
	return _say("You %s %s, and nowhere that sells it is open. This is going to be a long night." % ["NEED" if urgent else "want", fix], "", urgent)


func target() -> String:
	## Where the marker should point: the checklist's step if there is one, else the advice.
	var st := step()
	if not st.is_empty():
		return str(st.get("at", ""))
	if not bool(Prefs.get_v("hints")):
		return ""
	return str(advice().get("at", ""))


func step() -> Dictionary:
	## The first step of today's list that has not been ticked off yet.
	if not on or done or not Game.active:
		return {}
	for st in steps_today():
		if not str(st.id) in ticked:
			return st
	return {}


func active() -> bool:
	return not step().is_empty()


func is_done(id: String) -> bool:
	return id in ticked


func progress() -> Vector2i:
	var n := 0
	for st in steps_today():
		if str(st.id) in ticked:
			n += 1
	return Vector2i(n, steps_today().size())


func skip() -> void:
	if Game.active:
		done = true
		Game.time.hold = false
		Bus.tutorial_changed.emit()


func tick(id: String) -> void:
	## Mark a step complete. Steps of other days are ignored.
	if not on or done or not Game.active or id in ticked:
		return
	var today := false
	for st in steps_today():
		if str(st.id) == id:
			today = true
	if not today:
		return
	ticked.append(id)
	if id == "desk":
		Game.time.hold = false          # the clock starts when you first log in
		tick("move")
	Bus.sfx.emit("good")
	if Game.time.day == 0 and progress().x >= progress().y:
		Bus.toast.emit("That's the job. Survive until Friday 17:00. Don't work. Don't get caught.", "tip")
	Bus.tutorial_changed.emit()


func walked(metres: float) -> void:
	if on and not done and not is_done("move"):
		_moved += metres
		if _moved > 2.5:
			tick("move")


func opened_ledger() -> void:
	tick("ledger")


# --- Signals -----------------------------------------------------------------

func _on_action(id: String, _cls: int, _ctx: Dictionary) -> void:
	if Game.active and Game.time.hold:
		Game.time.hold = false          # the clock starts with your first action
		Bus.tutorial_changed.emit()
	match id:
		"fake_update", "fake_report":
			tick("fake")
		"excuse":
			tick("excuse")
		"maintain":
			tick("service")
		"small_talk", "gift", "ask_favor", "do_favor":
			tick("ally")
		"eat":
			tick("snack")
		"vice":
			tick("habit")


func _on_claim(c: Claim) -> void:
	if c.status == Claim.ACTIVE:
		hint("claim")
		if not c.evidence.is_empty():
			tick("evidence")


func _on_gadget(id: String) -> void:
	if not Game.active:
		return
	var auto := Game.automation
	for gid in auto.gadgets:
		if auto.owns(gid) and "presence" in auto.abilities(gid):
			tick("shop")
	if auto.can("presence"):
		tick("enable")
	if not auto.combos_active().is_empty():
		tick("combo")
	if id != "" and auto.owns(id):
		if bool(auto.g(id).broken):
			hint("gadget_broke")
		elif auto.can_upgrade(id):
			hint("upgrade")
	if auto.heat() >= 25.0:
		hint("heat")


func _on_activity(a: Dictionary) -> void:
	if a.has("stat"):
		tick("relax")
		if Game.automation.can("presence"):
			tick("roam")
	hint("fast")


func _on_meeting(m: Dictionary) -> void:
	if bool(m.get("casual", false)):
		if str(m.state) == "ringing" and Game.social.is_colleague(str(m.who)):
			hint("casual_call")
		elif str(m.state) == "done" and Game.social.is_colleague(str(m.who)):
			tick("ally")
		return                      # not a meeting: it does not count for the checklist
	if str(m.kind) == "block" or not str(m.state) in ["done", "excused", "declined", "looped", "missed"]:
		return
	tick("standup")
	if str(m.script) == "review":
		tick("review")


func _on_minute() -> void:
	if not Game.time.running():
		return
	if Game.stats.get_value("energy") < 22.0:
		hint("low_energy")
	if Game.stats.get_value("health") < 40.0:
		hint("low_health")
	if not Game.comms.prompts.is_empty() and not Game.presence.at_desk and Game.home.phone_usable():
		hint("phone")


func hint(id: String) -> void:
	## One-off contextual tip, shown the first time a situation comes up.
	if not Game.active or not bool(Prefs.get_v("hints")) or not HINTS.has(id):
		return
	var key := "hint_" + id
	if Game.flag(key):
		return
	Game.set_flag(key)
	Bus.toast.emit(str(HINTS[id]), "tip")
