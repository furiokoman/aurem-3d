class_name EnemyData
## Gegnerwerte und Wellen. Ausgangspunkt ist data/enemy_data.gd aus dem
## 2D-Spiel (50 px = 1 m). Bisher gibt es nur den Maskenkrieger.

const TYPES := {
	"grunt": {
		"name": "Maskenkrieger",
		"hp": 45.0, "damage": 8.0, "speed": 3.6,
		"attack_range": 1.9,       # ab hier holt er aus
		"hit_range": 2.3, "hit_angle": 50.0,
		"windup": 0.55, "active": 0.14, "recover": 0.65,
		"lunge": 6.5, "knockback": 6.0,
		"weight": 1.0,
		"circle_distance": 4.2,    # Abstand, solange andere angreifen
	},
}

## So viele Gegner greifen höchstens gleichzeitig an, die anderen umkreisen.
const MAX_ATTACKERS := 2

const WAVES := [
	["grunt", "grunt", "grunt"],
	["grunt", "grunt", "grunt", "grunt"],
	["grunt", "grunt", "grunt", "grunt", "grunt", "grunt"],
]
