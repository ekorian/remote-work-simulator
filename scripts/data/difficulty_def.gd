class_name DifficultyDef
extends DataDef
## Balancing for one difficulty level: how fast the bars fall, and how often
## the boss rings.

@export var display_name := ""
@export var tag := ""
@export var color := Color.WHITE
@export_multiline var desc := ""
@export var drain := 1.0               ## multiplier on how fast every bar falls
@export var ramp := 0.12               ## how much faster they fall each day (0.12 = +12% a day)
@export var pay := 1.0                 ## multiplier on what a minute of work pays
@export var calls := 0                 ## boss calls a day, on top of the usual number
@export var window := 1.0              ## multiplier on the time you get to answer one
@export var money := 0                 ## added to what you start with
