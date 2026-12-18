class_name Character
extends Node3D
## Character — a chunky low-poly person built from primitives and animated
## procedurally (no skeleton, no imported clips). Faces -Z.

const SKINS := [Color("ffdcc2"), Color("f3c19c"), Color("d9a074"), Color("b87a4f"), Color("8d5a36"), Color("5e3a22")]
const HAIR_COLORS := [Color("2b2018"), Color("5a3a22"), Color("a86a32"), Color("e6c15a"), Color("c8472f"), Color("d9d9e0"), Color("ff6fae"), Color("4fb3ff"), Color("8a5a30")]
const HAIR_STYLES := ["Short", "Bun", "Long", "Mohawk", "Bald", "Cap", "Curly", "Thinning", "Jaw length", "Shaved"]
const SHIRTS := [Color("4fb3ff"), Color("ff8c5a"), Color("5ad17a"), Color("b48cff"), Color("ffd166"), Color("ff5d73"), Color("5ad1c8"), Color("8a86a8"), Color("e6ebf4")]
const PANTS := [Color("3a4a78"), Color("2f2f3a"), Color("6b5a44"), Color("4a6b52"), Color("7a3d4f"), Color("c9c4e6"), Color("c9b48a")]

const ACCESSORIES := ["None", "Glasses", "Headphones", "Beanie", "Bow tie", "Sunglasses"]
const BEARDS := ["None", "Thin", "Full", "Stubble"]
const BUILDS := {"Slim": 0.45, "Average": 1.0, "Heavy": 1.5, "Very heavy": 2.0}
const HEIGHTS := {"Short": 0.87, "Average": 1.0, "Tall": 1.12}
const INK := Color("2c4656")       ## tattoos: the blue-green that black ink goes

## Optional keys beyond these: height (0.8..1.2), build (0.4 slim, 1 average,
## 2 very heavy), beard (index into BEARDS), tooth_gap, red_eyes, cig, stache, tie,
## vest (a padded gilet over the shirt), tattoos, and wears: "tee" for somebody
## who is always in a T-shirt with holes in it and boxer shorts, whatever the
## wardrobe says (business on top is then a tie over the T-shirt).
## Oddities: legs (1 = ordinary, 1.25 = all leg), hat ("pilot"), fly, crumbs,
## spare_cigs, chain, peg, shine, sway, stopwatch, pens, sandals, earbuds, lanyard.
const DEFAULT_LOOK := {"name": "Alex", "skin": 1, "hair": 0, "hair_color": 1, "shirt": 0, "pants": 0, "accessory": 0}

var look: Dictionary = DEFAULT_LOOK.duplicate()
var outfit := "casual"
var anim := "idle"
var talking := false
var walk_phase := 0.0
var speed_ratio := 0.0        ## 0..1, set by whoever moves the character

var _rig: Node3D              ## everything hangs off this, so a tall person is just a bigger one
var _body: Node3D
var _head: Node3D
var _mouth: MeshInstance3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _shin_l: Node3D
var _shin_r: Node3D
var _t := 0.0
var _zzz: Label3D
var _blink := 0.0
var _eyes: Array = []
var _lids := 1.0              ## how far the eyes open: red eyes do not open all the way
var _smoke: Node3D            ## what rises off a cigarette, if there is one
var _fly: Node3D              ## something that lives on this person
var _legs := 1.0              ## how much longer than ordinary the legs are
var _hip := 0.56              ## how far off the floor that puts the rest


func _ready() -> void:
	rebuild()


func set_look(l: Dictionary, new_outfit: String = "") -> void:
	look = DEFAULT_LOOK.duplicate()
	for k in l:
		look[k] = l[k]
	if new_outfit != "":
		outfit = new_outfit
	if is_inside_tree():
		rebuild()


func set_outfit(o: String) -> void:
	if o != outfit:
		outfit = o
		if is_inside_tree():
			rebuild()


static func height_of(l: Dictionary) -> float:
	return clampf(float(l.get("height", 1.0)), 0.8, 1.2)


static func stature(l: Dictionary) -> float:
	## How tall this person stands next to an ordinary one: height, and legs.
	var legs := clampf(float(l.get("legs", 1.0)), 0.8, 1.35)
	return height_of(l) * (1.0 + 0.52 * (legs - 1.0) / 1.65)


func top() -> float:
	## Where the top of the head is, in metres, standing.
	return (_hip + 1.1) * height_of(look) + (0.12 if str(look.get("hat", "")) != "" else 0.0)


static func build_of(l: Dictionary) -> float:
	return clampf(float(l.get("build", 1.0)), 0.4, 2.0)


func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_eyes.clear()
	_smoke = null
	_fly = null
	_legs = clampf(float(look.get("legs", 1.0)), 0.8, 1.35)
	_hip = 0.56 + 0.52 * (_legs - 1.0)
	var skin: Color = SKINS[int(look.skin) % SKINS.size()]
	var hair_c: Color = HAIR_COLORS[int(look.hair_color) % HAIR_COLORS.size()]
	var shirt: Color = SHIRTS[int(look.shirt) % SHIRTS.size()]
	var pants: Color = PANTS[int(look.pants) % PANTS.size()]
	var sleeve := shirt
	var tie := bool(look.get("tie", false))
	var tee := wears_tee(look)
	var inked := bool(look.get("tattoos", false))
	if tee:
		# The same T-shirt and boxers whatever the occasion. Dressing up is a tie.
		shirt = shirt.darkened(0.1)
		sleeve = shirt
		tie = tie or outfit == "shirt"
	else:
		match outfit:
			"shirt":
				shirt = Color("f4f6fb")
				sleeve = shirt
				pants = Color("9fb6e8")
				tie = true
			"pajamas":
				shirt = Color("9fb6e8")
				sleeve = shirt
				pants = Color("9fb6e8")
	# Build: how wide the torso is at the hips and at the shoulders, and how
	# far a belly sticks out in front of it.
	var build := build_of(look)
	var slim := clampf(1.0 - build, 0.0, 1.0)
	var heavy := clampf(build - 1.0, 0.0, 1.0)
	var hips := 0.25 - 0.06 * slim + 0.11 * heavy
	var chest := 0.2 - 0.04 * slim + 0.06 * heavy
	var belly := 0.17 * heavy                  # how far it comes out past the hips
	var front := hips + belly - 0.03           # z of things worn on the front
	var limb := 1.0 - 0.16 * slim + 0.3 * heavy
	_lids = 0.5 if bool(look.get("red_eyes", false)) else 1.0

	_rig = Kit.node(self, Vector3.ZERO, "Rig")
	_rig.scale = Vector3.ONE * height_of(look)
	_body = Kit.node(_rig, Vector3(0, _hip, 0), "Body")
	# Torso. A gilet covers it and leaves the sleeves showing.
	var gilet := bool(look.get("vest", false)) and outfit == "casual" and not tee
	if gilet:
		shirt = Color("27314d")
	Kit.cyl(_body, hips, 0.5, Vector3(0, 0.25, 0), shirt, 8, chest)
	if gilet:
		for i in 3:
			Kit.cyl(_body, lerpf(hips, chest, 0.2 + 0.3 * i) + 0.012, 0.022, Vector3(0, 0.1 + 0.15 * i, 0), shirt.lightened(0.14), 8)     # quilting
		Kit.box(_body, Vector3(0.02, 0.46, 0.02), Vector3(0, 0.25, -lerpf(hips, chest, 0.5) - 0.004), Color("c8ccd8"))                   # the zip
		Kit.cyl(_body, chest + 0.02, 0.07, Vector3(0, 0.5, 0), shirt, 8)                                                            # a collar, up
	var gut_at := Vector3(0, 0.17, -belly * 0.75)
	var gut_size := Vector3(hips, hips * 0.86, hips * (1.0 + belly * 1.2))
	if heavy > 0.15:
		var gut := Kit.ball(_body, hips, gut_at, shirt, 10)
		gut.scale = gut_size / hips
		if not tee:
			Kit.cyl(_body, hips * 1.02, 0.05, Vector3(0, 0.02, 0), pants.darkened(0.12), 8)      # a belt, doing its best
		if tee:
			# The T-shirt stopped fitting some time ago: what it no longer covers.
			var under := Kit.ball(_body, hips, gut_at + Vector3(0, -0.07, 0.01), skin.darkened(0.04), 10)
			under.scale = gut_size / hips * 0.96
	if tee:
		# The seat of the shorts, and a waistband that has given up.
		Kit.cyl(_body, hips * 1.03, 0.16, Vector3(0, 0.05, 0), pants, 8, hips * 1.0)
		Kit.cyl(_body, hips * 1.04, 0.03, Vector3(0, 0.125, 0), pants.lightened(0.45), 8)
		# Holes: skin showing through, on the belly, the chest, a shoulder and the back.
		for hole in [[Vector3(-0.5, 0.35, -0.8), 0.036], [Vector3(0.62, -0.1, -0.78), 0.03], [Vector3(0.2, 0.62, -0.76), 0.024], [Vector3(-0.85, 0.3, 0.42), 0.03], [Vector3(0.3, 0.2, 0.93), 0.034]]:
			var dir: Vector3 = (hole[0] as Vector3).normalized()
			var at := Vector3.ZERO
			var out := Vector3.ZERO
			if heavy > 0.15 and dir.z < 0.0:
				at = gut_at + dir * gut_size                       # on the belly
				out = (dir / gut_size).normalized()
			else:
				var y := clampf(0.25 + dir.y * 0.3, 0.08, 0.46)
				var r := lerpf(hips, chest, y / 0.5)
				var flat := Vector2(dir.x, dir.z).normalized()
				at = Vector3(flat.x * r, y, flat.y * r)                # on the back and sides
				out = Vector3(flat.x, 0, flat.y)
			# Flat against the cloth: a frayed edge, and what is under it.
			var lie := Basis(Quaternion(Vector3.UP, out))
			var size := float(hole[1]) * 1.5
			var edge := Kit.cyl(_body, size * 1.3, 0.012, at + out * 0.001, shirt.darkened(0.3), 7)
			edge.basis = lie.scaled(Vector3(1.0, 1.0, 1.35))
			var bare := Kit.cyl(_body, size, 0.016, at + out * 0.002, skin.darkened(0.05), 7)
			bare.basis = lie.scaled(Vector3(1.0, 1.0, 1.35))
	if outfit == "casual" and not gilet and not tee:
		Kit.box(_body, Vector3(0.2, 0.1, 0.05), Vector3(0, 0.16, -front - 0.01), shirt.darkened(0.18))   # hoodie pocket
	if outfit == "pajamas" and not tee:
		for i in 3:
			Kit.ball(_body, 0.025, Vector3(0, 0.12 + 0.13 * i, -front - 0.005 + (0.03 + belly * 0.5) * i), Color("f4f6fb"), 6)
	if tie:
		var drop := -front + 0.01
		if tee and heavy > 0.15:
			drop = gut_at.z - gut_size.z * 0.93               # it lies on the belly
		Kit.box(_body, Vector3(0.07, 0.3, 0.03), Vector3(0, 0.27, drop), Color("d6455b"))
		Kit.box(_body, Vector3(0.1, 0.07, 0.035), Vector3(0, 0.45, -chest + 0.01), Color("d6455b"))
	# Neck + head
	Kit.cyl(_body, 0.08 + 0.03 * heavy, 0.1, Vector3(0, 0.53, 0), skin.darkened(0.08), 8)
	if inked:
		Kit.box(_body, Vector3(0.03, 0.06, 0.07), Vector3(0.082 + 0.03 * heavy, 0.535, 0.0), INK)      # something on the neck
	_head = Kit.node(_body, Vector3(0, 0.56, 0), "Head")
	Kit.ball(_head, 0.29, Vector3(0, 0.24, 0), skin, 12)
	if heavy > 0.5:
		Kit.ball(_head, 0.2, Vector3(0, 0.07, -0.07), skin.darkened(0.03), 10).scale = Vector3(1.15, 0.6, 1.0)   # a second chin
	var beard := int(look.get("beard", 0)) % BEARDS.size()
	var face_z := -0.262 - (0.07 if beard == 2 else (0.024 if beard == 3 else 0.0))        # a beard pushes the mouth out with it
	for sx in [-1.0, 1.0]:
		if bool(look.get("red_eyes", false)):
			Kit.ball(_head, 0.05, Vector3(0.105 * sx, 0.26, -0.25), Color("d9555e"), 8)                # bloodshot
			Kit.box(_head, Vector3(0.11, 0.034, 0.04), Vector3(0.105 * sx, 0.296, -0.262), skin.darkened(0.1))   # a heavy lid
		var eye := Kit.ball(_head, 0.038, Vector3(0.105 * sx, 0.26, -0.262), Color("1b182a"), 8)
		_eyes.append(eye)
		Kit.ball(_head, 0.06, Vector3(0.29 * sx, 0.22, 0.0), skin.darkened(0.06), 8)   # ears
	if beard == 2:
		var bush := Kit.ball(_head, 0.21, Vector3(0, 0.08, -0.13), hair_c, 10)
		bush.scale = Vector3(1.22, 1.0, 1.0)
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.05, 0.2, 0.16), Vector3(0.262 * sx, 0.17, -0.07), hair_c)          # sideburns into beard
		Kit.box(_head, Vector3(0.2, 0.05, 0.04), Vector3(0, 0.185, face_z - 0.004), hair_c.darkened(0.12))
	elif beard == 1:
		# A line along the jaw, a patch on the chin, and the idea of a moustache.
		Kit.box(_head, Vector3(0.36, 0.035, 0.03), Vector3(0, 0.075, -0.225), hair_c)
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.03, 0.13, 0.12), Vector3(0.262 * sx, 0.13, -0.12), hair_c)
		Kit.box(_head, Vector3(0.09, 0.05, 0.03), Vector3(0, 0.085, -0.262), hair_c)
		Kit.box(_head, Vector3(0.15, 0.018, 0.02), Vector3(0, 0.165, -0.276), hair_c)
	elif beard == 3:
		# Two days' growth: a shadow over the jaw and the lip, barely off the skin.
		var shadow := skin.lerp(hair_c, 0.3)
		var jaw := Kit.ball(_head, 0.285, Vector3(0, 0.215, -0.012), shadow, 12)
		jaw.scale = Vector3(1.0, 0.56, 1.0)
		jaw.position.y = 0.105
		Kit.box(_head, Vector3(0.15, 0.024, 0.02), Vector3(0, 0.172, -0.276), shadow)
	_mouth = Kit.box(_head, Vector3(0.1, 0.022, 0.02), Vector3(0, 0.13, face_z - 0.01), Color("7a3d4f"))
	if bool(look.get("tooth_gap", false)):
		# A grin with one tooth not in it.
		Kit.box(_head, Vector3(0.094, 0.024, 0.016), Vector3(0, 0.146, face_z - 0.016), Color("f6f1e4"))
		Kit.box(_head, Vector3(0.02, 0.026, 0.018), Vector3(0.014, 0.146, face_z - 0.017), Color("2b1a22"))
	if bool(look.get("stache", false)):
		Kit.box(_head, Vector3(0.17, 0.045, 0.03), Vector3(0, 0.17, face_z - 0.013), hair_c.darkened(0.1))
	if bool(look.get("cig", false)):
		_build_cig(Vector3(0.042, 0.128, face_z - 0.014))
	var acc := int(look.get("accessory", 1 if bool(look.get("glasses", false)) else 0)) % ACCESSORIES.size()
	if acc == 1:      # glasses
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.12, 0.09, 0.02), Vector3(0.105 * sx, 0.26, -0.285), Color(0.75, 0.9, 1.0, 0.45), 0.2)
			Kit.box(_head, Vector3(0.14, 0.018, 0.022), Vector3(0.105 * sx, 0.31, -0.286), Color("2b2542"))
		Kit.box(_head, Vector3(0.07, 0.016, 0.02), Vector3(0, 0.275, -0.286), Color("2b2542"))
	elif acc == 5:    # sunglasses, indoors
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.135, 0.085, 0.03), Vector3(0.105 * sx, 0.262, -0.283), Color("15131f"), 0.25)
			Kit.box(_head, Vector3(0.03, 0.02, 0.26), Vector3(0.275 * sx, 0.28, -0.15), Color("15131f"))
		Kit.box(_head, Vector3(0.08, 0.02, 0.025), Vector3(0, 0.285, -0.285), Color("15131f"))
	elif acc == 2:    # headphones
		Kit.box(_head, Vector3(0.66, 0.05, 0.08), Vector3(0, 0.54, 0.0), Color("2b2542"))
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.05, 0.3, 0.08), Vector3(0.325 * sx, 0.4, 0.0), Color("2b2542"))
			Kit.cyl(_head, 0.1, 0.07, Vector3(0.32 * sx, 0.23, 0.0), Color("ff5d73"), 10).rotation.z = PI / 2.0
	elif acc == 4:    # bow tie
		for sx in [-1.0, 1.0]:
			Kit.box(_body, Vector3(0.09, 0.08, 0.03), Vector3(0.055 * sx, 0.47, -chest), Color("d6455b"))
		Kit.box(_body, Vector3(0.035, 0.045, 0.035), Vector3(0, 0.47, -chest - 0.005), Color("a8324a"))
	_build_hair(hair_c)
	_build_oddities(skin, hips, chest)
	if acc == 3:      # beanie, over whatever hair there is
		var beanie := Kit.dome(_head, 0.325, Vector3(0, 0.3, 0.01), Color("ff8c5a"), 12)
		beanie.rotation_degrees.x = 6
		Kit.cyl(_head, 0.33, 0.07, Vector3(0, 0.31, 0.01), Color("e0703f"), 12)
		Kit.ball(_head, 0.06, Vector3(0, 0.64, 0.01), Color("fff5d6"), 8)
	# Arms
	var shoulder := chest + 0.07 + 0.03 * heavy
	_arm_l = _limb(_body, Vector3(-shoulder, 0.42, 0), 0.34, 0.075 * limb, sleeve, skin, tee, inked, -1.0)
	_arm_r = _limb(_body, Vector3(shoulder, 0.42, 0), 0.34, 0.075 * limb, sleeve, skin, tee, inked, 1.0)
	# Legs (thigh + shin so the character can sit)
	var stance := 0.115 + 0.05 * heavy - 0.015 * slim
	_leg_l = Kit.node(_rig, Vector3(-stance, _hip, 0), "LegL")
	_leg_r = Kit.node(_rig, Vector3(stance, _hip, 0), "LegR")
	_shin_l = _leg(_leg_l, pants, limb, skin, tee, inked, -1.0)
	_shin_r = _leg(_leg_r, pants, limb, skin, tee, inked, 1.0)

	_zzz = Label3D.new()
	_zzz.text = "z Z z"
	_zzz.font_size = 64
	_zzz.pixel_size = 0.004
	_zzz.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_zzz.no_depth_test = true
	_zzz.modulate = Color(1, 1, 1, 0.9)
	_zzz.outline_size = 12
	_zzz.position = Vector3(0, 1.9, 0)
	_zzz.visible = false
	add_child(_zzz)


func _build_cig(at: Vector3) -> void:
	## A cigarette in the corner of the mouth: pointing forwards, down a little, out a little.
	var cig := Kit.node(_head, at, "Cig")
	cig.rotation = Vector3(-PI / 2.0 - 0.3, -0.95, 0)
	Kit.cyl(cig, 0.015, 0.05, Vector3(0, 0.025, 0), Color("d9a05a"), 6)
	Kit.cyl(cig, 0.015, 0.12, Vector3(0, 0.11, 0), Color("f6f1e4"), 6)
	Kit.ball(cig, 0.017, Vector3(0, 0.175, 0), Color("ff7a1a"), 6, 2.2)
	_smoke = Kit.node(cig, Vector3(0, 0.18, 0), "Smoke")
	for i in 3:
		Kit.ball(_smoke, 0.016 + 0.006 * i, Vector3.ZERO, Color(0.9, 0.9, 0.9, 0.4), 6)


func _build_oddities(skin: Color, hips: float, chest: float) -> void:
	## The things about a person that nobody asked for.
	var gold := Color("e0b84a")
	var white := Color("f6f1e4")
	var front := func(y: float) -> float: return -lerpf(hips, chest, clampf(y / 0.5, 0.0, 1.0))
	if str(look.get("hat", "")) == "pilot":
		# A peaked cap that used to belong to an airline.
		var navy := Color("243056")
		Kit.cyl(_head, 0.3, 0.1, Vector3(0, 0.5, 0.01), navy, 12)
		var crown := Kit.cyl(_head, 0.36, 0.06, Vector3(0, 0.575, 0.0), navy, 12, 0.33)
		crown.rotation.x = -0.14
		Kit.box(_head, Vector3(0.34, 0.03, 0.2), Vector3(0, 0.455, -0.33), Color("15131f")).rotation.x = 0.2
		Kit.cyl(_head, 0.302, 0.03, Vector3(0, 0.47, 0.01), gold, 12)
		Kit.box(_head, Vector3(0.09, 0.07, 0.02), Vector3(0, 0.54, -0.31), gold, 0.4, 0.3)
		for sx in [-1.0, 1.0]:
			Kit.box(_head, Vector3(0.07, 0.03, 0.02), Vector3(0.085 * sx, 0.54, -0.305), gold).rotation.z = 0.35 * sx      # wings
	if bool(look.get("shine", false)):
		# A head you could check your hair in.
		var glint := Kit.ball(_head, 0.06, Vector3(-0.1, 0.47, -0.11), Color.WHITE, 6, 1.4)
		glint.scale = Vector3(1.0, 0.5, 0.7)
		Kit.ball(_head, 0.022, Vector3(-0.17, 0.42, -0.14), Color.WHITE, 5, 1.4)
	if bool(look.get("peg", false)):
		# A clothes peg, where a nose would be. It is not helping.
		Kit.ball(_head, 0.042, Vector3(0, 0.2, -0.285), skin.darkened(0.06), 7)
		# Clamped on from the side, red, with its tail sticking out past his cheek.
		var peg := Kit.node(_head, Vector3(0, 0.2, -0.325))
		peg.rotation.z = -0.3
		for sy in [-1.0, 1.0]:
			var jaw := Kit.box(peg, Vector3(0.2, 0.022, 0.034), Vector3(0.075, 0.019 * sy, 0), Color("e23b3b"), 0.7, 0.2)
			jaw.rotation.z = -0.1 * sy
		Kit.box(peg, Vector3(0.022, 0.07, 0.04), Vector3(0.085, 0, 0), Color("c8ccd8"))
	if bool(look.get("spare_cigs", false)):
		# One behind each ear, for later.
		for sx in [-1.0, 1.0]:
			var spare := Kit.cyl(_head, 0.012, 0.13, Vector3(0.3 * sx, 0.3, -0.03), white, 6)
			spare.rotation.x = PI / 2.0 - 0.25
			Kit.cyl(_head, 0.0125, 0.035, Vector3(0.3 * sx, 0.288, 0.02), Color("d9a05a"), 6).rotation.x = PI / 2.0 - 0.25
	if bool(look.get("chain", false)):
		var chain := Kit.torus(_body, 0.12, 0.013, Vector3(0, 0.47, -0.045), gold, 12, 5)
		chain.rotation.x = 0.5
		Kit.box(_body, Vector3(0.045, 0.045, 0.015), Vector3(0, 0.4, front.call(0.4) - 0.012), gold, 0.4, 0.3)
	if bool(look.get("earbuds", false)):
		for sx in [-1.0, 1.0]:
			Kit.ball(_head, 0.026, Vector3(0.3 * sx, 0.22, -0.05), white, 6)
			Kit.cyl(_head, 0.009, 0.075, Vector3(0.305 * sx, 0.175, -0.055), white, 5)
	if bool(look.get("lanyard", false)):
		# Speaker pass. Conference, 2019.
		var strap := Color("4fb3ff")
		for sx in [-1.0, 1.0]:
			var half := Kit.box(_body, Vector3(0.018, 0.27, 0.012), Vector3(0.045 * sx, 0.365, front.call(0.36) - 0.016), strap)
			half.rotation.z = 0.33 * sx
		Kit.box(_body, Vector3(0.09, 0.12, 0.012), Vector3(0, 0.18, front.call(0.18) - 0.024), white)
		Kit.box(_body, Vector3(0.06, 0.02, 0.014), Vector3(0, 0.205, front.call(0.2) - 0.025), strap)
	if bool(look.get("stopwatch", false)):
		for sx in [-1.0, 1.0]:
			var cord := Kit.box(_body, Vector3(0.01, 0.22, 0.01), Vector3(0.04 * sx, 0.38, front.call(0.38) - 0.014), Color("15131f"))
			cord.rotation.z = 0.36 * sx
		var watch := Kit.cyl(_body, 0.048, 0.02, Vector3(0, 0.25, front.call(0.25) - 0.022), Color("c8ccd8"), 10)
		watch.rotation.x = PI / 2.0
		Kit.cyl(_body, 0.036, 0.022, Vector3(0, 0.25, front.call(0.25) - 0.024), white, 10).rotation.x = PI / 2.0
		Kit.box(_body, Vector3(0.016, 0.03, 0.016), Vector3(0, 0.305, front.call(0.3) - 0.022), Color("c8ccd8"))
	if bool(look.get("pens", false)):
		# A shirt pocket, and three pens in it, by height.
		var px := 0.105
		Kit.box(_body, Vector3(0.1, 0.08, 0.012), Vector3(px, 0.37, front.call(0.37) - 0.012), white)
		for i in 3:
			Kit.box(_body, Vector3(0.016, 0.05 + 0.018 * i, 0.016), Vector3(px - 0.028 + 0.028 * i, 0.42 + 0.009 * i, front.call(0.4) - 0.018), [Color("3b5bdb"), Color("15131f"), Color("d6455b")][i])
	if bool(look.get("crumbs", false)):
		# What the beard is saving for later.
		for i in 5:
			var a := float(i) * 1.3 + 0.4
			Kit.box(_head, Vector3(0.022, 0.018, 0.02), Vector3(sin(a) * 0.15, 0.05 + 0.03 * (i % 3), -0.325 - 0.01 * (i % 2)), [Color("ffd24a"), Color("e2a55a"), Color("fff3de")][i % 3])
	if bool(look.get("fly", false)):
		_fly = Kit.node(_head, Vector3(0.4, 0.5, 0), "Fly")
		Kit.ball(_fly, 0.016, Vector3.ZERO, Color("15131f"), 5)
		for sx in [-1.0, 1.0]:
			Kit.box(_fly, Vector3(0.02, 0.002, 0.012), Vector3(0.014 * sx, 0.01, 0), Color(1, 1, 1, 0.6))


static func wears_tee(l: Dictionary) -> bool:
	return str(l.get("wears", "")) == "tee"


func _limb(parent: Node3D, pos: Vector3, length: float, radius: float, color: Color, hand: Color, short: bool = false, inked: bool = false, side: float = 1.0) -> Node3D:
	## An arm. `short`: a T-shirt sleeve, and the rest of it bare (where tattoos show).
	var pivot := Kit.node(parent, pos)
	if not short:
		Kit.cyl(pivot, radius, length, Vector3(0, -length / 2.0, 0), color, 6)
	else:
		Kit.cyl(pivot, radius, length, Vector3(0, -length / 2.0, 0), hand, 6)
		Kit.cyl(pivot, radius * 1.14, 0.12, Vector3(0, -0.06, 0), color, 6)
		if inked:
			# A sleeve of it on one arm, a couple of bands and an anchor on the other.
			var r := radius * 1.04
			if side < 0.0:
				Kit.cyl(pivot, r, 0.13, Vector3(0, -0.2, 0), INK, 6)
				Kit.cyl(pivot, r, 0.018, Vector3(0, -0.29, 0), INK, 6)
				Kit.cyl(pivot, r * 1.01, 0.022, Vector3(0, -0.17, 0), hand, 6)
				Kit.cyl(pivot, r * 1.01, 0.022, Vector3(0, -0.225, 0), hand, 6)
			else:
				Kit.cyl(pivot, r, 0.022, Vector3(0, -0.16, 0), INK, 6)
				Kit.cyl(pivot, r, 0.022, Vector3(0, -0.2, 0), INK, 6)
				Kit.box(pivot, Vector3(0.02, 0.085, 0.05), Vector3(radius * side, -0.265, 0), INK)
				Kit.box(pivot, Vector3(0.02, 0.022, 0.09), Vector3(radius * side, -0.295, 0), INK)
	Kit.ball(pivot, radius * 1.15, Vector3(0, -length - 0.02, 0), hand, 8)
	return pivot


func _leg(pivot: Node3D, color: Color, thick: float = 1.0, skin: Color = Color.WHITE, boxers: bool = false, inked: bool = false, side: float = 1.0) -> Node3D:
	## A leg. `boxers`: underwear to mid-thigh, bare below it, and nothing on the feet.
	var thigh := 0.28 * _legs
	var shin := 0.24 * _legs
	var knee := Kit.node(pivot, Vector3(0, -thigh, 0))
	if not boxers:
		Kit.cyl(pivot, 0.095 * thick, thigh, Vector3(0, -thigh / 2.0, 0), color, 6)
		Kit.cyl(knee, 0.085 * thick, shin, Vector3(0, -shin / 2.0, 0), color, 6)
		if bool(look.get("sandals", false)):
			# White socks, pulled up, in sandals. He will not be taking questions.
			Kit.cyl(knee, 0.088 * thick, 0.09, Vector3(0, -shin + 0.03, 0), Color("f6f1e4"), 6)
			Kit.box(knee, Vector3(0.13 * thick, 0.07, 0.23), Vector3(0, -shin - 0.005, -0.04), Color("f6f1e4"))
			Kit.box(knee, Vector3(0.16 * thick, 0.03, 0.27), Vector3(0, -shin - 0.045, -0.04), Color("4a3020"))
			for z in [-0.12, -0.03]:
				Kit.box(knee, Vector3(0.155 * thick, 0.082, 0.045), Vector3(0, -shin - 0.002, float(z)), Color("4a3020"))
			return knee
		var shoe := Color("f4f6fb") if outfit != "pajamas" else Color("ff9ecb")
		Kit.box(knee, Vector3(0.14 * thick, 0.08, 0.24), Vector3(0, -shin, -0.04), shoe)
		return knee
	Kit.cyl(pivot, 0.092 * thick, thigh, Vector3(0, -thigh / 2.0, 0), skin, 6)
	Kit.cyl(pivot, 0.118 * thick, 0.17, Vector3(0, -0.085, 0), color, 6, 0.104 * thick)       # the leg of the shorts, flared
	for i in 3:
		var a := TAU * (float(i) + 0.25) / 3.0
		Kit.box(pivot, Vector3(0.02, 0.16, 0.02), Vector3(cos(a) * 0.112 * thick, -0.088, sin(a) * 0.112 * thick), color.lightened(0.55))   # stripes
	Kit.cyl(knee, 0.082 * thick, shin, Vector3(0, -shin / 2.0, 0), skin, 6)
	if inked and side > 0.0:
		Kit.cyl(knee, 0.086 * thick, 0.06, Vector3(0, -0.1, 0), INK, 6)                      # a band round one calf
		Kit.cyl(knee, 0.087 * thick, 0.014, Vector3(0, -0.1, 0), skin, 6)
	Kit.box(knee, Vector3(0.13 * thick, 0.06, 0.23), Vector3(0, -shin - 0.01, -0.04), skin.darkened(0.05))     # bare feet
	return knee


func _build_hair(c: Color) -> void:
	var top := Vector3(0, 0.27, 0.015)
	match int(look.hair) % HAIR_STYLES.size():
		0:  # short
			var d := Kit.dome(_head, 0.305, top, c, 12)
			d.rotation_degrees.x = 12
		1:  # bun
			var d := Kit.dome(_head, 0.305, top, c, 12)
			d.rotation_degrees.x = 12
			Kit.ball(_head, 0.13, Vector3(0, 0.6, 0.06), c, 8)
		2:  # long
			var d := Kit.dome(_head, 0.31, top, c, 12)
			d.rotation_degrees.x = 10
			Kit.box(_head, Vector3(0.56, 0.5, 0.16), Vector3(0, 0.06, 0.2), c)
			Kit.box(_head, Vector3(0.08, 0.42, 0.3), Vector3(-0.28, 0.08, 0.06), c)
			Kit.box(_head, Vector3(0.08, 0.42, 0.3), Vector3(0.28, 0.08, 0.06), c)
		3:  # mohawk
			Kit.box(_head, Vector3(0.09, 0.2, 0.5), Vector3(0, 0.56, 0.02), c)
		4:  # bald, with a little fringe round the back
			Kit.box(_head, Vector3(0.6, 0.12, 0.2), Vector3(0, 0.22, 0.2), c)
		5:  # cap
			var d := Kit.dome(_head, 0.31, top, c, 12)
			d.rotation_degrees.x = 4
			Kit.box(_head, Vector3(0.36, 0.035, 0.24), Vector3(0, 0.33, -0.36), c.darkened(0.15))
		6:  # curly
			for p in [Vector3(0, 0.5, 0.0), Vector3(-0.17, 0.44, 0.02), Vector3(0.17, 0.44, 0.02), Vector3(0, 0.42, 0.18), Vector3(-0.14, 0.4, -0.12), Vector3(0.14, 0.4, -0.12), Vector3(0, 0.46, -0.12)]:
				Kit.ball(_head, 0.15, p, c, 8)
		7:  # thinning: what is left, combed back off a high forehead
			var d := Kit.dome(_head, 0.298, Vector3(0, 0.3, 0.05), c, 12)
			d.rotation_degrees.x = 30
			d.scale = Vector3(1.0, 0.72, 1.0)
			Kit.box(_head, Vector3(0.58, 0.1, 0.16), Vector3(0, 0.2, 0.2), c)
		8:  # jaw length
			var d := Kit.dome(_head, 0.312, top, c, 12)
			d.rotation_degrees.x = 9
			Kit.box(_head, Vector3(0.56, 0.3, 0.16), Vector3(0, 0.14, 0.2), c)
			for sx in [-1.0, 1.0]:
				Kit.box(_head, Vector3(0.08, 0.3, 0.32), Vector3(0.285 * sx, 0.14, 0.05), c)
				Kit.box(_head, Vector3(0.07, 0.16, 0.08), Vector3(0.24 * sx, 0.36, -0.2), c)        # a curtain either side of the face
		9:  # shaved: nothing at all
			pass


func _process(delta: float) -> void:
	if _body == null:
		return
	_t += delta
	var k := minf(1.0, delta * 12.0)
	# Targets (radians). Positive X rotation swings a limb backwards.
	var body_y := 0.56
	var lean := 0.0
	var head_x := 0.0
	var al := 0.0
	var ar := 0.0
	var ll := 0.0
	var lr := 0.0
	var sl := 0.0
	var sr := 0.0
	var arm_spread := 0.06
	var sleeping := false
	var s := sin(_t * 2.0)
	match anim:
		"walk":
			var sw := sin(walk_phase) * 0.75 * clampf(speed_ratio, 0.3, 1.0)
			ll = sw
			lr = -sw
			sl = maxf(0.0, -sw) * 0.9
			sr = maxf(0.0, sw) * 0.9
			al = -sw * 0.8
			ar = sw * 0.8
			body_y += absf(cos(walk_phase)) * 0.035
			lean = -0.06
		"sit":
			body_y = 0.5
			ll = -1.5
			lr = -1.5
			sl = 1.5
			sr = 1.5
			al = -0.25
			ar = -0.25
		"type":
			body_y = 0.5
			ll = -1.5
			lr = -1.5
			sl = 1.5
			sr = 1.5
			al = -1.15 + sin(_t * 17.0) * 0.07
			ar = -1.15 + sin(_t * 19.0 + 1.3) * 0.07
			lean = -0.1
			head_x = -0.08 + sin(_t * 0.9) * 0.03
		"sit_sleep":
			body_y = 0.5
			ll = -1.5
			lr = -1.5
			sl = 1.5
			sr = 1.5
			lean = 0.12
			head_x = 0.5 + s * 0.04
			sleeping = true
		"lounge":
			body_y = 0.48
			ll = -1.35
			lr = -1.25
			sl = 0.5
			sr = 0.35
			lean = 0.38
			al = 0.25
			ar = 0.2
			head_x = -0.15
			arm_spread = 0.35
		"game":
			body_y = 0.5
			ll = -1.5
			lr = -1.5
			sl = 1.5
			sr = 1.5
			lean = -0.2 + sin(_t * 3.1) * 0.04
			al = -0.95 + sin(_t * 9.0) * 0.06
			ar = -0.95 + sin(_t * 11.0) * 0.06
			arm_spread = -0.16
		"sit_eat":
			body_y = 0.5
			ll = -1.5
			lr = -1.5
			sl = 1.5
			sr = 1.5
			al = -0.6
			ar = -1.5 - maxf(0.0, sin(_t * 3.4)) * 0.9
			head_x = -0.1
		"eat", "drink":
			ar = -1.3 - maxf(0.0, sin(_t * 3.4)) * 1.0
			al = -0.1
		"read":
			al = -1.2
			ar = -1.2
			head_x = 0.32 + sin(_t * 0.7) * 0.03
			arm_spread = -0.2
		"use":
			al = -1.0 + sin(_t * 6.0) * 0.18
			ar = -1.0 + sin(_t * 7.0 + 1.0) * 0.18
			lean = -0.12
			head_x = 0.12
		"workout":
			body_y = 0.62
			var cy := _t * 9.0
			ll = -1.0 + sin(cy) * 0.5
			lr = -1.0 - sin(cy) * 0.5
			sl = 1.1 + cos(cy) * 0.4
			sr = 1.1 - cos(cy) * 0.4
			al = -1.2
			ar = -1.2
			lean = -0.38 + sin(cy * 2.0) * 0.02
		"sleep":
			sleeping = true
			al = 0.0
			ar = 0.0
			arm_spread = 0.2
		"wave":
			ar = -2.6 + sin(_t * 9.0) * 0.3
			arm_spread = 0.3
		_:  # idle
			body_y += s * 0.008
			al = s * 0.04
			ar = -s * 0.04
			head_x = sin(_t * 0.6) * 0.03
	if talking:
		head_x += sin(_t * 7.0) * 0.035
	if not anim in ["sit", "type", "sit_sleep", "lounge", "game", "sit_eat", "workout", "sleep"]:
		body_y += _hip - 0.56                 # long legs stand taller; sitting, they fold
	_body.position.y = lerpf(_body.position.y, body_y, k)
	if _fly != null:
		_fly.position = Vector3(cos(_t * 3.1) * 0.42, 0.42 + sin(_t * 5.3) * 0.14, sin(_t * 3.1) * 0.42 * cos(_t * 0.7))
	if bool(look.get("sway", false)) and anim in ["idle", "wave", "walk"]:
		_rig.rotation.z = sin(_t * 0.8) * 0.055          # not quite level
	elif _rig.rotation.z != 0.0:
		_rig.rotation.z = 0.0
	_leg_l.position.y = _body.position.y
	_leg_r.position.y = _body.position.y
	_body.rotation.x = lerp_angle(_body.rotation.x, lean, k)
	_head.rotation.x = lerp_angle(_head.rotation.x, head_x, k)
	_arm_l.rotation.x = lerp_angle(_arm_l.rotation.x, al, k)
	_arm_r.rotation.x = lerp_angle(_arm_r.rotation.x, ar, k)
	_arm_l.rotation.z = lerp_angle(_arm_l.rotation.z, -arm_spread, k)
	_arm_r.rotation.z = lerp_angle(_arm_r.rotation.z, arm_spread, k)
	_leg_l.rotation.x = lerp_angle(_leg_l.rotation.x, ll, k)
	_leg_r.rotation.x = lerp_angle(_leg_r.rotation.x, lr, k)
	_shin_l.rotation.x = lerp_angle(_shin_l.rotation.x, sl, k)
	_shin_r.rotation.x = lerp_angle(_shin_r.rotation.x, sr, k)
	# Mouth and eyes
	var open := 0.022
	if talking:
		open = 0.03 + absf(sin(_t * 13.0)) * 0.07
	_mouth.scale.y = lerpf(_mouth.scale.y, open / 0.022, minf(1.0, delta * 25.0))
	_blink -= delta
	var closed := sleeping or _blink < 0.12
	if _blink < 0.0:
		_blink = randf_range(2.0, 5.0)
	for e in _eyes:
		e.scale.y = lerpf(e.scale.y, 0.15 if closed else _lids, minf(1.0, delta * 30.0))
	if _smoke != null:
		for i in _smoke.get_child_count():
			var puff: Node3D = _smoke.get_child(i)
			var f := fmod(_t * 0.35 + float(i) / 3.0, 1.0)
			puff.position = Vector3(sin(_t * 1.7 + i) * 0.02 * f, 0.02 + f * 0.2, 0.0)
			puff.scale = Vector3.ONE * (0.4 + f * 1.4) * (1.0 - f * 0.55)
		_smoke.global_rotation = Vector3.ZERO           # smoke goes up, whichever way the cigarette points
	_zzz.visible = sleeping
	if sleeping:
		_zzz.position.y = 1.75 + fmod(_t * 0.35, 0.5)
		_zzz.modulate.a = 1.0 - fmod(_t * 0.35, 0.5) * 1.6
