extends Node
## Bus — global signal hub. Systems publish here; UI and world subscribe.
## Keeps the simulation core free of any reference to scenes or controls.

@warning_ignore_start("unused_signal")

# Feedback
signal toast(text: String, kind: String)            # kind: info | good | bad | warn | money | tip
signal sfx(name: String)

# Activities and things
signal activity_started(act: Dictionary)
signal activity_ended(act: Dictionary, completed: bool)
signal items_changed()                                  ## loose items were added, eaten, moved or binned
signal item_bitten(item: Dictionary, left: int)         ## a bite was taken (views animate it)
signal thing_changed(thing_id: String)                  ## the fridge is one snack lighter, ...

# The boss
signal call_changed()                                   ## a call started ringing, was answered or was missed

# Lifecycle
signal state_loaded()
