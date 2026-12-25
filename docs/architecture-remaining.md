# Rogue Invader | Remaining architecture work

Updated December 25, 2026. This checklist reflects the working tree after the first optimization pass. See the [original assessment](architecture-assessment.md) for the baseline and [gameplay architecture](gameplay-architecture.md) for current behavior.

## Priority order

| Rank | Next task | When to tackle it |
|---|---|---|
| 1 | Define how triggered effects interact | Before adding items that trigger other items |
| 2 | Extend and validate item definitions | Before expanding the catalog |
| 3 | Test moving collisions and contact ownership | Before raising speed limits or adding contact triggers |
| 4 | Measure desktop and web performance | Before selecting performance changes |
| 5 | Separate spawning, pause and combat responsibilities | As new enemies, modes and weapons arrive |
| 6 | Optimize measured bottlenecks | Only where profiling shows a benefit |

## 1. Prevent runaway effects and duplicate triggers

`Enemy.hit_resolved` identifies the damage source, health lost and lethal status. It cannot yet distinguish two independent attacks from secondary effects of one attack.

- [ ] Carry the instigator, target, source, chain ID and trigger eligibility through damage resolution. Preserve actual HP lost for run totals.
- [ ] Dispatch only to owned effects subscribed to that event. Queue secondary hits in a stable order and bound chain depth. Define when the same effect can activate again against another target.
- [ ] Decide whether asteroid contact should benefit from player critical chance. Preserve current behavior until that decision is made.
- [ ] Test two effects that trigger each other, simultaneous lethal hits, a lethal hit activating Reaction, and a Plasma pickup while a projectile is in flight.

**Done when** every chain terminates, every kill pays once, and replaying the same seeded attack produces the same event order.

## 2. Prepare the catalog for hundreds of items

`common/items/item_catalog.gd` defines one stat per item. `run_modifiers.gd` caches numerical totals, while `run_items.gd` still handles special behaviors and descriptions.

- [ ] Support multiple contributions per item, with a stable source ID for each. Evaluate typed Godot Resources for authoring and validation. Keep cooldowns and stacks in run state.
- [ ] Give temporary effects one lifecycle for application, refresh, pause, expiry and restart. Removing a numerical source alone leaves handlers and inventory state untouched.
- [ ] Validate stat IDs, stacking rules, asset references, rarity pools and weapon profiles in automated tests. Check that tooltips match effective contributions.
- [ ] Compare 4 and 500 registered definitions with identical inventory. Separately compare 100 stacks of one passive item with 100 distinct triggered effects. The existing 500-source test checks numerical correctness only.
- [ ] Measure icon memory, startup time and pause-menu opening with 100 distinct items. Verify the HUD overflow count and long labels at the smallest supported display.

**Done when** a two-stat item can be authored without editing combat or UI code, unowned definitions add no per-hit callbacks, and removing or refreshing an effect leaves no stale bonuses.

## 3. Close collision test gaps

The fast-shot sweep passed all 160 stationary centerline trials. It checks a physics snapshot, so opposing motion still needs coverage.

- [ ] Test Cree shots against a dashing ship, opposing moving targets, diagonal grazes and shots just below and above the 16-unit sweep threshold. Vary the starting offset within a physics tick.
- [ ] Check the ship slide handler and asteroid contact handler together. Give one path ownership or deduplicate each contact before effects run. Keep the damage protection window independent.
- [ ] Add a shared damage receiver and hitbox contract for enemies with multiple shapes. Preserve center-distance splash and partial-hitbox Reaction behavior.

**Done when** each eligible contact resolves once, piercing respects travel order, and a single crossing cannot spend multiple pierces on one enemy.

## 4. Establish a rendered performance baseline

The previous 620-asteroid result of 1.772 ms per median tick measured separated offscreen bodies in headless mode. It cannot predict rendered FPS.

- [ ] Use the same seed, input sequence, resolution and hardware for each comparison. Record the build, browser, hardware and quality settings. Warm up for 10 seconds and capture three 60-second runs per scenario.
- [ ] Run desktop and web exports at zoom 1.0 and 0.7. Compare low and high particle settings.
- [ ] Capture normal play, crowded asteroid splits, piercing explosions, sustained upgraded shotgun fire, mass poison and repeated inventory opening.
- [ ] Record median, p95 and p99 frame times, physics and script time, GPU time where available, draw calls, collision pairs, active bodies, effects and memory after cleanup.

**Suggested 60 FPS target** is p95 at or below 16.7 ms. Investigate p99 above 33.3 ms. Confirm targets on intended hardware before using them as release criteria.

## 5. Clarify ownership as the game grows

- [ ] Move spawn scheduling and fragment reservations out of `levels/arena/game.gd`. Preserve independent pickup timers, zoom-aware bounds and the five-second despawn grace period.
- [ ] Give one controller ownership of playing, paused, choosing upgrades and finished states. Test queued upgrades, death while the market opening is deferred, and restarting from pause.
- [ ] Extract firing and projectile creation from `entities/player/player.gd`. Keep weapon profiles and capture effective stats once per volley. Define how health and stamina capacity changes interact with debug overrides.
- [ ] Document a worked enemy and audio cue example. As the sound catalog grows, centralize stream, bus, volume and voice limits.
- [ ] Review leveling pace after the XP correction. Confirm the 90% temporary offer chance and 15-second Cree delay before release. Keep test tuning separate from release defaults.

**Done when** adding an enemy or weapon no longer requires changing unrelated menu logic, and only one component changes the scene tree pause state.

## 6. Optimize only where measurements justify it

| If profiling shows | Experiment | Preserve or verify |
|---|---|---|
| Explosion scans dominate | Compare the current group scan with a physics circle query followed by a center-distance filter | Deduplicate shapes and handle query limits without losing hits. Measure Reaction separately because of its 15-second cooldown. |
| Projectile allocation causes spikes | Pool projectiles or impact bursts independently | Reset lifetime, velocity, mask, pierced IDs, sweep exceptions, scale, color, damage, poison and ownership. Check memory after cleanup. |
| Crowded waves overload physics | Compare collision pairs at equal counts in dispersed and packed waves. Throttle natural spawns first. | Preserve blocking, bouncing and rewards. Define fragment policy before imposing a hard cap. |
| Drawing dominates | Isolate moving health bars, the damage overlay and particle bursts | Compare draw calls and GPU time at both zoom limits. Check readability. |
| Enemy decisions dominate | Stagger expensive target selection | Keep steering, aim, retreat, burst cancellation and attack cooldowns on physics ticks. |

Repeat the same scenario after each change. Keep an optimization only if it improves the measured bottleneck and passes the [GUT regression suite](../tests/README.md). Record the results alongside the change.
