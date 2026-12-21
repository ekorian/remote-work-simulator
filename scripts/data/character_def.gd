class_name CharacterDef
extends DataDef
## Somebody you can play as: a finished look, a few traits that change the
## numbers, and the habits they have to keep fed (see Needs).

@export var display_name := ""
@export var tagline := ""              ## one line under the name
@export_multiline var blurb := ""      ## who they are, in two sentences
@export var order := 0                 ## position in the picker
@export var look: Dictionary = {}      ## appearance for the 3D character (see Character)
@export var habits: Array = []         ## smoke | drink | weed | coke: extra bars that must not run out
## Multipliers read with Game.factor(key). 1 is ordinary.
##   speed   how fast they walk            hunger  how fast Food falls
##   tired   how fast Energy falls         rest    how much sleep, naps and the sofa give back
##   slack   how fast Job falls when away  work    how fast Job rises at the computer
##   pay     what a minute of work pays    food    how much a bite fills
##   call    how long they get to answer the boss
## `cash` is extra money on Monday.
@export var traits: Dictionary = {}
## Things only they do (see Game.quirk): eats_rubbish, smoke_break, pocket_luck, portfolio, tidy.
@export var quirks: Array = []
@export var answer := ""               ## what they say when they pick up a call from the boss
@export var mutters: Array = []        ## what they say to nobody, now and then
@export var perks: Array = []          ## what is good about them, as shown to the player
@export var flaws: Array = []          ## and what is not
@export var kit: Array = []            ## item ids in their pockets on Monday morning
@export var story: Array = []          ## how they got here: lines for the opening card
@export var voice := ""                ## plays assets/audio/voice_<id>_<n>.wav when they speak
