extends Node
## Keeps gameplay sounds alive when the entity that triggered them is removed.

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
	explosion.play()


func play_upgrade() -> void:
	upgrade.play()


func play_health_pickup() -> void:
	health_pickup.play()
