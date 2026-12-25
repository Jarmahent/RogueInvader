extends Node
## Keeps gameplay sounds alive when the entity that triggered them is removed.

var _last_explosion_frame := -1

@onready var dash: AudioStreamPlayer = $Dash
@onready var player_shot: AudioStreamPlayer = $PlayerShot
@onready var enemy_shot: AudioStreamPlayer = $EnemyShot
@onready var player_hit: AudioStreamPlayer = $PlayerHit
@onready var explosion: AudioStreamPlayer = $Explosion
@onready var upgrade: AudioStreamPlayer = $Upgrade
@onready var health_pickup: AudioStreamPlayer = $HealthPickup


func play_dash() -> void:
	dash.play()


func play_player_shot() -> void:
	player_shot.play()


func play_enemy_shot() -> void:
	enemy_shot.play()


func play_player_hit() -> void:
	player_hit.play()


func play_explosion() -> void:
	# Multiple kills in one frame would start identical, phase-aligned samples.
	var frame := Engine.get_process_frames()
	if frame == _last_explosion_frame:
		return
	_last_explosion_frame = frame
	explosion.play()


func play_upgrade() -> void:
	upgrade.play()


func play_health_pickup() -> void:
	health_pickup.play()
