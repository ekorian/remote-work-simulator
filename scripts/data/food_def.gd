class_name FoodDef
extends DataDef
## Something you can pick up and eat, drink, smoke or snort. The 3D model
## comes from FoodKit (`model`); what it does to you is decided in Home.

@export var display_name := ""
@export var group := "sweet"          ## sweet | frozen | crunchy | hot | drink | smoke | booze | weed | coke
@export var model := ""               ## FoodKit model id
@export var tint := Color.WHITE       ## icing, wrapper, flavour or can colour
@export var bites := 3                ## how many goes it takes to finish
@export var fullness := 15.0          ## how far a whole one fills the Food bar, spread over the bites
@export var energy := 8.0             ## how far it fills the Energy bar: only if it has caffeine (or worse) in it
@export var health := 0.0             ## unused by the rules; kept so old content still loads
@export var caffeine := false         ## coffee, energy drinks: `energy` counts
# --- vices (see Needs): totals, spread over the bites like everything else ---
@export var smoke := 0.0              ## how far it fills the Smoke bar
@export var booze := 0.0              ## units of alcohol
@export var weed := 0.0               ## minutes of high
@export var coke := 0.0               ## minutes of being very sure of yourself
@export var price := 0                ## what a shop asks for it (0 = not for sale)
@export var trash := ""               ## FoodKit model left behind ("" = nothing)
@export var trash_name := ""          ## what the leftover is called
@export_multiline var blurb := ""
