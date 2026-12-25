extends RefCounted
## Damage scales after run bonuses. Spacing is in degrees, intervals in seconds.

const PROFILES := {
	"normal": {
		"damage": 1.0, "pellets": 1, "spacing": 0.0, "scale": 1.0, "color": Color.WHITE,
	},
	"explosive": {
		"title": "EXPLOSIVE ROUNDS",
		"damage": 1.5, "pellets": 1, "spacing": 0.0, "interval": 0.42,
		"scale": 1.8, "color": Color(1.0, 0.5, 0.12),
	},
	# "poison": {
		# "title": "POISON ROUNDS",
		# "damage": 0.3, "pellets": 1, "spacing": 0.0, "interval": 0.8,
		# "scale": 1.2, "color": Color(0.32, 0.95, 0.18), "poison_factor": 0.2,
	# },
	"shotgun": {
		"title": "SHOTGUN",
		"damage": 0.35, "pellets": 6, "spacing": 9.0, "interval": 0.14,
		"scale": 1.0, "color": Color.WHITE,
	},
}
