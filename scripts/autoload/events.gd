extends Node
## Cross-cutting signals. The renderer reads state directly, but these make it
## easy to attach future UI/audio/analytics without touching the game loop.

signal phase_changed(phase: String)
signal toast_shown(text: String, color: Color)
signal banner_shown(title: String, sub: String)
signal night_cleared(day: int)
