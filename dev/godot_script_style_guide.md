# Godot script organization and formatting

This document is a reference for AI assistants working on RogueInvader's GDScript. It uses Godot's official conventions as a starting point, with project-specific recommendations identified below. Developers vary in their preferences; this is a consistent baseline, not a claim that every Godot project follows one style.

## Recommended order inside a script

Based on Godot's official code-order guidance. Omit sections that the script does not need.

| Order | Contents |
| --- | --- |
| 1 | Script annotations, such as `@tool` and `@icon` |
| 2 | `class_name`, when needed |
| 3 | `extends` |
| 4 | Class documentation (`##`) |
| 5 | Signals |
| 6 | Enums |
| 7 | Constants |
| 8 | Static variables |
| 9 | Exported variables |
| 10 | Other member variables |
| 11 | `@onready` variables |
| 12 | `_static_init()` and other static methods |
| 13 | Engine callbacks: `_init()`, `_enter_tree()`, `_ready()`, `_process()`, `_physics_process()`, then other callbacks |
| 14 | Overrides of custom methods |
| 15 | Other methods, public before private |
| 16 | Inner classes |

Within variable groups, place public members before private members. Preserve initialization dependencies when moving declarations.

## Formatting and names

- Use tabs, UTF-8 without BOM, LF endings, and a final newline.
- Separate functions with two blank lines; separate logical steps with one.
- Keep code lines below 100 characters where practical.
- Use spaces around operators and after commas.
- Prefer double quotes and `and`, `or`, `not`.
- Use trailing commas in multiline collections.
- Use `snake_case` for scripts, functions, variables, and signals; `PascalCase` for classes and nodes; `CONSTANT_CASE` for constants and enum values.
- Prefix private helpers with `_`; name signals as events, such as `health_changed`.

## Project recommendations

These are choices for RogueInvader, rather than additional official requirements:

- Group exported settings by gameplay concern, such as movement, weapons, and stamina. Use `@export_group` when it improves Inspector navigation, not during a purely cosmetic pass.
- Keep public gameplay operations together, such as `take_damage()` and `heal()`. Place private helpers afterward and signal handlers together near the bottom, before inner classes.
- Prefer types on new function parameters, return values, exported properties, and node references. Use `:=` when the expression makes the type clear. Type changes to existing code require behavioral review.
- Explain intent, units, assumptions, and surprising behavior in comments. Avoid narrating obvious assignments.
- Use a short `##` class description when useful. Add ordinary section comments only when they help navigation; small scripts do not need empty headings or decorative banners.
- Do not add a global `class_name` merely to match an example. Register a type when other scripts need to refer to it by name.

## Example layout

Illustrative script, not a replacement for the existing player. It assumes a `Marker2D` child named `Muzzle`.

```gdscript
extends CharacterBody2D
## Moves a ship and reports health changes.

signal health_changed(current_health: int, maximum_health: int)

const MIN_HEALTH: int = 0

@export var max_speed: float = 450.0
@export var max_health: int = 10

var health: int = 0
var _damage_cooldown: float = 0.0

@onready var _muzzle: Marker2D = $Muzzle


func _ready() -> void:
	health = max_health


func _physics_process(delta: float) -> void:
	_damage_cooldown = maxf(_damage_cooldown - delta, 0.0)
	move_and_slide()


func take_damage(amount: int) -> void:
	if amount <= 0 or _damage_cooldown > 0.0:
		return

	health = maxi(health - amount, MIN_HEALTH)
	health_changed.emit(health, max_health)


func _on_fire_timer_timeout() -> void:
	print(_muzzle.global_position)
```

## Where scripts belong

Godot's project-organization guide recommends keeping related scenes and assets together. RogueInvader already uses this approach:

| Existing location | Responsibility |
| --- | --- |
| `entities/player/` | Player scene and behavior |
| `entities/asteroid/` | Asteroid scene and behavior |
| `entities/projectiles/bullet/` | Bullet scene and behavior |
| `common/ui/` | UI features, each with its own directory |
| `levels/arena/` | Arena scene and orchestration |
| `systems/` | Shared systems, as needed |

Continue the existing layout when adding code. Avoid introducing a parallel top-level `scripts/` directory for the same features. Extract shared behavior when there is a concrete reuse or responsibility boundary; formatting alone is not a reason to split a script or introduce a manager, component, or autoload.

## Instructions for future AI formatting passes

1. Read this document and any applicable `AGENTS.md` before editing.
2. Limit edits to the requested files and scope. Preserve gameplay behavior, tuning values, comments that explain intent, and initialization order dependencies.
3. Keep exported property names, node paths, input actions, signal signatures, and connected callback names intact. Renaming them can break scene data or other scripts.
4. Treat declaration reordering carefully. Initializers and setters may depend on earlier members; moving `@onready` expressions can also change behavior.
5. Do not add or remove `@tool`, change inheritance, or move resources as part of formatting. Do not edit generated files or third-party addons.
6. Review the diff for accidental logic changes. If scripts were edited, run an available Godot parser check and test affected scenes when practical. State any validation that could not be performed.

This reference does not automatically reformat existing code. A future formatting request should specify its target scripts.

## Sources

- [Godot GDScript style guide](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/gdscript_styleguide.html), especially code order, formatting, and naming conventions.
- [Godot project organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html), for scene-adjacent scripts and assets.

Consult the documentation matching the project's Godot version when syntax differs. This project's `project.godot` currently declares Godot 4.7 features; the stable documentation URL can change over time.
