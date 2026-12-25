extends CanvasLayer
# The HUD displays the ship's health and offers a restart after death.

@export var restart_delay: float = 2.0

const DAMAGE_FLASH_DURATION: float = 0.3
const DAMAGE_FLASH_STRENGTH: float = 0.14
const LOW_HEALTH_THRESHOLD: float = 0.1
const LOW_HEALTH_PULSE_PERIOD: float = 3.0
const MENU_BUTTON_STYLE = preload("res://common/ui/menu_button_style.gd")

var _last_weapon := ""
var _last_seconds := -1
var _last_fps := -1
var last_health: int = -1
var flash_time_left: float = 0.0
var low_health: bool = false
var low_health_time: float = 0.0

# Ship is a sibling of the HUD. The label, bar, and button are HUD children.
@onready var ship = $"../Ship"
@onready var health_label: Label = $InfoPanel/HealthLabel
@onready var health_bar: ProgressBar = $InfoPanel/HealthBar
@onready var run_summary: HBoxContainer = $RestartCenter/RunSummary
@onready var restart_button: Button = $RestartCenter/RunSummary/RestartButton
@onready var stats_label: Label = $RestartCenter/RunSummary/StatsPanel/Margin/Stats/Values
@onready var game = get_parent()
@onready var xp_label: Label = $InfoPanel/XPLabel
@onready var xp_bar: ProgressBar = $InfoPanel/XPBar
@onready var stamina_bar: ProgressBar = $InfoPanel/StaminaBar
@onready var timer_label: Label = $TimerLabel
@onready var fps_label: Label = $FPSLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var damage_material: ShaderMaterial = $DamageOverlay.material


# Connect to future health changes and read the current health immediately
# so the display is initialized before the first hit.
func _ready() -> void:
	damage_material.set_shader_parameter("flash_strength", 0.0)
	damage_material.set_shader_parameter("danger_strength", 0.0)
	ship.health_changed.connect(_on_health_changed)
	_on_health_changed(ship.health, ship.max_health)
	MENU_BUTTON_STYLE.apply_button(restart_button, Vector2(240, 70))
	restart_button.pressed.connect(_on_restart_pressed)

	ship.stamina_changed.connect(_on_stamina_changed)
	ship.items.collected.connect(_on_item_collected)
	$PickupTimer.timeout.connect($Pickup.hide)
	stamina_bar.max_value = ship.max_stamina
	_on_stamina_changed(ship.stamina, ship.max_stamina)
	game.xp_changed.connect(_on_xp_changed)
	_on_xp_changed(game.xp, game.xp_to_next_level)
	if not OS.has_feature("web"):
		VideoSettings.settings_applied.connect(_update_fps_visibility)
		_update_fps_visibility()


func _process(delta: float) -> void:
	if flash_time_left > 0.0:
		flash_time_left = maxf(flash_time_left - delta, 0.0)
		damage_material.set_shader_parameter(
				"flash_strength", DAMAGE_FLASH_STRENGTH * flash_time_left / DAMAGE_FLASH_DURATION
		)

	if low_health:
		low_health_time += delta
		var pulse := pow(maxf(sin(low_health_time * TAU / LOW_HEALTH_PULSE_PERIOD), 0.0), 4.0)
		damage_material.set_shader_parameter("danger_strength", 0.08 + 0.17 * pulse)

	timer_label.text = _format_time(game.elapsed_time)
	if (
			is_instance_valid(ship)
			and not ship.is_queued_for_deletion()
			and ship.temporary_weapon != "normal"
	):
		var seconds := ceili(ship.weapon_time_left)
		if seconds != _last_seconds or _last_weapon != ship.temporary_weapon:
			_last_seconds = seconds
			_last_weapon = ship.temporary_weapon
			weapon_label.show()
			weapon_label.text = "%s  %02ds" % [_last_weapon.to_upper(), seconds]
	elif weapon_label.visible:
		weapon_label.hide()
		_last_weapon = ""
	if fps_label.visible and _last_fps != Engine.get_frames_per_second():
		_last_fps = Engine.get_frames_per_second()
		fps_label.text = "FPS: %d" % _last_fps


func _update_fps_visibility() -> void:
	fps_label.visible = VideoSettings.applied["show_fps"]
	if fps_label.visible:
		_last_fps = Engine.get_frames_per_second()
		fps_label.text = "FPS: %d" % _last_fps


func _on_item_collected(id: StringName, stacks: int) -> void:
	var item: Dictionary = ItemCatalog.ITEMS[id]
	var tier: Dictionary = ItemCatalog.TIERS[item.rarity]
	var effect: String = ship.items.effect_text(id)
	$InfoPanel/Items.show_stack(id, stacks, effect)
	$Pickup.text = "%s  /  %s\n%s" % [tier.name, item.name, effect]
	$Pickup.modulate = tier.color
	$Pickup.show()
	$PickupTimer.start()


func _format_time(time_seconds: float) -> String:
	var total_milliseconds := int(time_seconds * 1000.0)
	var minutes := floori(total_milliseconds / 60000.0)
	var seconds := floori(total_milliseconds / 1000.0) % 60
	var milliseconds := total_milliseconds % 1000

	return "%02d:%02d.%03d" % [
		minutes,
		seconds,
		milliseconds,
	]


# Use the same health values for both the bar and the numeric label.
func _on_health_changed(
		current_health: int,
		maximum_health: int
) -> void:
	if last_health >= 0 and current_health < last_health:
		flash_time_left = DAMAGE_FLASH_DURATION
		damage_material.set_shader_parameter("flash_strength", DAMAGE_FLASH_STRENGTH)
	last_health = current_health
	low_health = (
			current_health > 0
			and maximum_health > 0
			and float(current_health) / float(maximum_health) < LOW_HEALTH_THRESHOLD
	)
	if not low_health:
		low_health_time = 0.0
		damage_material.set_shader_parameter("danger_strength", 0.0)

	health_bar.max_value = maximum_health
	health_bar.value = current_health

	health_label.text = "Health: %d / %d" % [
		current_health,
		maximum_health,
	]

	if current_health == 0:
		_show_restart_after_delay()
	else:
		run_summary.hide()


func _show_restart_after_delay() -> void:
	# Freeze the delay along with the explosion when the game is paused.
	await get_tree().create_timer(restart_delay, false).timeout
	stats_label.text = (
			"Gameplay time: %s\n"
			+ "Damage dealt: %d\n"
			+ "XP received: %d\n"
			+ "Enemies killed: %d"
	) % [
		_format_time(game.elapsed_time),
		game.total_damage_dealt,
		game.total_xp_received,
		game.total_enemies_killed,
	]
	run_summary.show()


# Reloading Game creates a fresh ship, HUD, and asteroid spawn loop.
func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()


func _on_stamina_changed(stamina: float, max_stamina: float) -> void:
	stamina_bar.value = stamina
	stamina_bar.max_value = max_stamina


func _on_xp_changed(current: int, target: int) -> void:
	xp_bar.max_value = target
	xp_bar.value = current

	xp_label.text = "Level %d | XP: %d / %d" % [
		game.player_level,
		current,
		target,
	]
