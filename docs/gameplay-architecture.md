# Rogue Invader gameplay architecture

## What changed after the assessment

The original assessment describes commit da8c8fd. The working tree now credits XP once, checks fast projectiles along their path, shares item and market modifiers, separates progression from arena scheduling, and allocates explosion particles on impact. Existing weapon coefficients, tier odds, stack limits and enemy counts are unchanged. Expect level-ups to come less frequently because rewards were previously doubled.

| Owner | Responsibilities |
|---|---|
| levels/arena/game.gd | Scene wiring, timers, natural spawn admission, deferred splits, market transitions and run totals |
| levels/arena/progression.gd | XP, fractional carry, thresholds, queued levels and debug level-on-kill |
| common/items/item_catalog.gd | Satellite definitions, supported stat IDs, precomputed rarity pools |
| common/items/run_items.gd | Inventory, pickup order, stack rules, tooltips and Reaction |
| common/items/run_modifiers.gd | Per-ship numerical contributions and cached totals |
| common/items/market_catalog.gd | Offer generation, upgrade counts, permanent changes and weapon activation |
| entities/player/weapon_profiles.gd | Pellet count, spacing, damage factor, interval, visuals and temporary weapon title |
| entities/enemy/enemy.gd | Health, critical damage, poison, hit outcomes, death and XP signals |

## Add a numerical satellite item

Choose a stable StringName and add a definition to ItemCatalog.ITEMS. For example, a hypothetical +10% projectile speed upgrade would look like this once its icon exists.

~~~gdscript
&"accelerator": {
    "name": "Accelerator",
    "rarity": Rarity.COMMON,
    "icon": preload("res://common/items/icons/accelerator.png"),
    "stat": &"projectile_speed",
    "percent": 0.10,
    "label": "projectile speed",
},
~~~

The catalog rolls a tier before selecting an item, so adding a common item redistributes common drops only. A definition contributes to one stat. Use a distinct source ID per contribution to the same stat. Keep run state out of shared definitions.

1. RunItems computes the contribution from the total count. Flat stacks use initial + flat × stacks, optionally capped. Diminishing stacks use the Plasma curve. Counts keep growing past the contribution cap.
2. Percent stacks add. A multiplier compounds once per stack. RunModifiers rebuilds only the changed stat, iterating its active sources on mutation. Reads use (base + flat total) × (1 + percent total) × product of multipliers. Consumers own rounding and bounds.
3. The generic tooltip uses the contributed values and label. Special descriptions live in RunItems.effect_text. Add tests for first pickup, multiple stacks, caps, additive and multiplicative interactions, display and restart.

Temporary numerical buffs can call the following methods using the same source ID on refresh and expiry. The caller owns the pausable timer. Removing a numerical source does not remove inventory stacks or disconnect an event handler.

~~~gdscript
ship.items.modifiers.set_source(&"fire_interval", &"overdrive", 0, 0.0, 0.75)
ship.items.modifiers.remove_source(&"fire_interval", &"overdrive")
~~~

| Stat IDs | When values are read |
|---|---|
| projectile_speed, projectile_damage, pierce | On firing. Existing shots keep their values. Ship speed and damage fields expose effective values, so use sources for upgrades instead of incrementing those fields. |
| fire_interval | When scheduling the next shot, using the active weapon interval. Lower values fire faster. |
| crit, reaction_damage | On damage or an eligible Reaction. The first Reaction stack connects one listener. All stacks share a pausable 15-second cooldown. |
| dash_distance, max_speed, stamina_regen | At takeoff, during ordinary movement, and while regenerating respectively |
| healing, incoming_damage | Before health changes, rounded to whole points |
| xp_gain, enemy_spawn_interval | On a positive reward and when scheduling the next repeating enemy timer. Existing timers and initial delays stay unchanged. |

For a new stat, add its ID to SUPPORTED_STATS and a consumer at the decision point. For new behavior, connect a signal once on first acquisition and read the current count in the handler. Avoid a callback per stack. There is no general chain scheduler yet. Guard recursive effects explicitly before adding them.

## Combat and performance contracts

- Layer 1 is the ship, 2 is enemies and 3 is projectiles. Player shots monitor 2, Cree shots monitor 1. Pickups monitor the ship. Keep body masks in sync with the named project layers.
- Register enemies through game._register_enemy. Each body exposes an Enemy component as enemy, a CollisionShape2D for Reaction and a HealthBar. Enemy.hit_resolved reports source, actual health lost and whether this hit killed. Only projectile and splash deaths can split asteroids. Critical hits still apply to contact, poison and Reaction. Poison processes on physics ticks only while active.
- Shots traveling at least 16 world units in a tick use a shape sweep with spawn-overlap handling and per-body exclusions. Slower shots use area contacts. Both paths share pierce accounting. The sweep checks the current physics snapshot. Extremely fast opposing motion still warrants testing.
- Splash uses center distance. Reaction checks shape overlap. Both currently scan the enemy group. Offscreen checks share camera bounds for a physics tick. Deferred fragments reserve room against natural spawns, but splitting can exceed the natural threshold.
- The live HUD shows the eight latest distinct stacks by default. Pause retains the complete inventory and reuses slots. Simultaneous explosion sounds play once per rendered frame. The visual effect is still created for each impact.
- Tune temporary offer probability in the Market Inspector and the initial Cree delay in Game. The existing 90% and 15-second settings remain in place.

## Verification

The [GUT suite](../tests/README.md) passed 101 of 101 tests. The original headless probe was also repeated with the same conditions described in the [assessment](architecture-assessment.md).

| Probe | Before | After |
|---|---:|---:|
| Centerline shots at four speeds | 135 / 160 | 160 / 160 |
| 30 asteroids, median tick | 0.115 ms | 0.102 ms |
| 220 asteroids, median tick | 0.798 ms | 0.715 ms |
| 620 asteroids, median tick | 1.990 ms | 1.772 ms |
| 620 asteroids, p95 tick | 2.130 ms | 1.954 ms |

These timings are single headless samples of separated, offscreen bodies. They do not measure GPU rendering, crowded contacts or upgraded shotgun volleys. Profile desktop and browser exports before setting hard caps, replacing group scans, or adding projectile pools. Separate spawn scheduling and pause ownership remain future refactors.
