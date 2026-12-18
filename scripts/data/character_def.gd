class_name CharacterDef
extends DataDef
## Somebody you can play as: a finished look, a few traits that change the
## numbers, and the habits they have to keep fed (see Needs).

@export var display_name := ""
@export var tagline := ""              ## one line under the name
@export_multiline var blurb := ""      ## who they are, in two sentences
@export var order := 0                 ## position in the picker
@export var look: Dictionary = {}      ## appearance for the 3D character (see Character)
@export var habits: Array = []         ## smoke | drink | weed | coke: bars they must keep up
## Multipliers and flat bonuses read with Game.factor(key): speed, walk_cost,
## stomach, food, leisure, bluff, call_bluff, chat_bluff, energy_cost, work_hp,
## desk_drain, ill_decay, window, absent, meeting_hp, tidy, mess. `cash` is
## extra money on Monday.
@export var traits: Dictionary = {}
## Things only they do (see Game.quirk): eats_rubbish, smoke_cover, pocket_luck, portfolio.
@export var quirks: Array = []
## Their answer to anything, once per meeting: a choice ({t, a, p, ok, ko}) added to every question.
@export var signature: Dictionary = {}
@export var mutters: Array = []        ## what they say to nobody, now and then
@export var perks: Array = []          ## what is good about them, as shown to the player
@export var flaws: Array = []          ## and what is not
@export var kit: Array = []            ## item ids in their pockets on Monday morning
@export var story: Array = []          ## how they got here: lines for the opening cards
@export var voice := ""                ## plays assets/audio/voice_<id>_<n>.wav when they speak on a call
