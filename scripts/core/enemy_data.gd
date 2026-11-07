class_name EnemyData
extends RefCounted
## Enemy stat table from enemies.js.

const TYPES := {
	"crawler": {"name": "Crawler", "hp": 30.0, "speed": 25.0, "dmg": 7.0, "r": 6.0, "armor": 0.0, "bounty": 1},
	"runner": {"name": "Skitterer", "hp": 18.0, "speed": 44.0, "dmg": 5.0, "r": 5.0, "armor": 0.0, "bounty": 1},
	"armored": {"name": "Carapace", "hp": 92.0, "speed": 16.0, "dmg": 10.0, "r": 8.0, "armor": 3.0, "bounty": 2},
	"boss": {"name": "The Widow", "hp": 460.0, "speed": 13.0, "dmg": 20.0, "r": 12.0, "armor": 4.0, "bounty": 8},
}
