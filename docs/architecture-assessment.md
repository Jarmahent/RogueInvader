# Rogue Invader architecture assessment

25 December 2026 · Godot 4.7.2 · reviewed commit `da8c8fd`

> This is the original assessment. See [implementation status and current architecture](gameplay-architecture.md) for changes made since the review.

## Recommendation

Keep the scene-based game. Fix reward accounting and fast projectiles first, then introduce one modifier system per run before expanding the item catalog. The scaling problem is how many different places must agree on an effect. Four satellite items already use four paths. Adding another hundred definitions should cost some load time and memory, but an unowned item should cost nothing during a shot or hit.

Keep the shared Enemy component, ship-owned inventory, tier-first loot roll, pausable timers, separate world viewport and UI, and the GUT fixtures. There is no evidence here to justify an engine change, an ECS rewrite, or pooling every entity.

| Rank | Work | Reason to prioritize | Completion check |
|---|---|---|---|
| 1 | Correct XP accounting | Confirmed error distorts every normal run | One reward, one credit, one final notification |
| 2 | Sweep fast shots | Confirmed misses get worse with speed upgrades | All centerline cases below hit, pierces resolve in order |
| 3 | Unify modifier evaluation | Each new mechanic otherwise multiplies integration and test work | A new numerical item needs only a definition and tests |
| 4 | Make damage and triggers explicit | Secondary effects can silently inherit the wrong rules | Source, timing, kill credit and recursion are tested |
| 5 | Bound peak work and profile exports | Splits, piercing explosions and particles can coincide | Repeatable desktop and web frame-time traces |
| 6 | Separate orchestration from content and UI | More content currently means more unrelated edits | One documented path to add an item, enemy or sound |

## 1. Correct progression before balancing

In `levels/arena/game.gd:387–420`, normal rewards increment both counters at lines 399–400 and again at 406–407. The first notification happens before the level loop. A reward of 5 from zero reaches level 2 with 5 XP left instead of 0. The level assertion alone still passes. Negative rewards also change counters before the guard.

Validate the reward, credit lifetime XP once, apply the normal threshold loop or the debug level-on-kill rule, then emit one final state and schedule the market once. Keep debug behavior explicit for zero-reward kills. Remove the pending exception in `tests/integration/test_marketplace.gd` and update `tests/README.md`. Test 1, 5 and 16 XP from a fresh run. At 16 expect level 3, 1 remaining, 16 lifetime and two pending choices. Recheck the pace of upgrades after this fix before tuning spawn rates.

## 2. Make speed upgrades reliable

`entities/projectiles/bullet/bullet.gd` moves an Area2D directly and waits for overlap signals. The 6 × 10 projectile can cross a tiny asteroid (radius 15) between samples. At 60 physics ticks per second, 2,450 speed travels 40.8 units per tick, already longer than their combined centerline depth of 40. Grazing shots have less margin. The ship adds its velocity to the shot, so the displayed speed alone understates the risk.

**Measured with actual physics and overlap callbacks.** One frozen tiny asteroid at (0, −200), 10,000 HP, normal upward shots starting at y = −24 minus a fraction of a tick of travel. Sweep 40 evenly spaced fractions from 0 through 39/40. Wait 22 ticks per trial and compare health. Two runs produced the same counts.

| World speed | Travel per tick | Hits out of 40 |
|---:|---:|---:|
| 650 | 10.8 | 40 |
| 2,450 | 40.8 | 39 |
| 3,050 | 50.8 | 32 |
| 4,050 | 67.5 | 24 |

These are controlled centerline trials, not estimated miss rates during play.

Use a swept rectangle matching the scaled projectile along its proposed motion. Check initial overlaps, find the nearest contact, resolve it once, then exclude that body and continue the remaining segment only when piercing allows it. Preserve the existing lifetime, mask and distinct-body rules. Detonate at contact. Route any retained overlap signals through the same deduplication path. Guard zero-distance contacts against infinite loops. Benchmark the added queries under shotgun fire before choosing a speed threshold for a cheaper path.

Add permanent tests for the table, moving targets, glancing hits, two targets crossed in one tick, spawn overlap, and Cree shots against a dashing ship. A sweep against a single snapshot can still miss a moving target. Test relative motion separately.

## 3. Centralize rules and keep per-shot work small

Today `common/items/item_catalog.gd` owns satellite metadata. `run_items.gd` computes Plasma on collection, Booster on dash, Penetration on projectile creation and Reaction on damage. Market offers live in `common/ui/market/market.gd`, upgrades mutate the ship in `game.gd:442`, and `entities/player/player.gd:194` branches again for weapon behavior. Pause stats read fields directly. A fire-rate modifier applied only to the base interval would silently skip all three temporary weapons.

### Proposed ownership

| Owner | Responsibility | Work frequency |
|---|---|---|
| ItemDefinition and WeaponDefinition resources | Stable ID, tags, tier, icon, description, stat rules or behavior reference, weapon pattern and coefficients | Validate and index on load |
| RunItems | Owned counts, acquisition order, source IDs and temporary effect expiry | Collection, removal, expiry |
| RunModifiers | Cached effective values by scope and stat, lists of active handlers by event | Rebuild affected entries on change |
| Weapon controller | Read effective stats, apply weapon profile, capture one shot snapshot per volley | Once per trigger, then create pellets |
| Combat resolver | Validate hits, apply damage, publish outcomes and queue reactions | Once per eligible hit |
| UI and audio | Read final values and respond to outcomes | On relevant changes |

Use typed Godot Resources for definitions. Treat them as immutable. Keep cooldowns, stacks and counters in run-owned state so a restart cannot inherit them. Preserve separate satellite and market reward pools. Both should submit changes through the same API. Have debug overrides use a removable source instead of saving and restoring parallel copies of upgraded stats.

Expose small, typed entry points such as `value(scope, stat_id)`, `apply_source(id, stacks)`, `remove_source(id)` and `dispatch(event, context)`. Use explicit scopes for player, weapon, enemy archetype, spawning and rewards. Cache shared enemy values once per archetype when possible. A world modifier should declare whether it affects existing enemies or only future spawns. Consumers own their mechanics. A spawn director reads an effective interval, and a dash reads a bonus at takeoff.

**Proposed arithmetic contract.** Sum flat changes with base, apply summed percentage bonuses, then independent multipliers, clamp, and round once at the consuming boundary. Define exceptions such as Plasma's diminishing returns by named stacking rules. Clamp the Booster contribution to 50 while retaining all collected stacks. Keep current HP and stamina outside the cache. Define how capacity changes heal or refill separately.

**Example migration.** Move Booster first. Its definition contributes +2 per stack to dash bonus, capped at 50. At 26 stacks the UI should show 26 owned and +50 effective. Then migrate speed and damage. With base damage 10 and a +4 upgrade, poison should still deal 4 on impact and 2.8 per second for five seconds. Apply weapon coefficients after the shared upgrade. Keep temporary replacement and expiry independent of inventory. Generate tooltip values from the same resolved contributions.

Pre-index loot by tier and validate unique IDs, supported stats, weights, nonempty weighted pools and asset references. Current rolls scan the catalog only at satellite creation, roughly every ten seconds. This is a lower priority than combat. Measure startup and texture memory before changing icon preloading.

**Scale test.** Compare 4 versus 500 registered definitions with identical owned items, then 100 passive stacks versus 100 distinct active triggers. Count cache rebuilds and handler calls. Unowned definitions and extra passive stacks should add zero handler calls per projectile. Only effects subscribed to the event should run. Avoid a processing Node per stack.

## 4. Preserve combat semantics as effects combine

`entities/enemy/enemy.gd:68` asks the player's inventory to modify every damage amount. No source is passed. Poison, shockwaves and asteroid self-damage on ship contact all reach that function. The existing tests deliberately cover critical poison and shockwaves. Whether collision damage should benefit from player crit is a separate design decision.

| Current behavior | Migration rule |
|---|---|
| Speed, impact damage and poison strength captured at fire time, crit checked at damage time | Test collecting Plasma while a bullet is in flight |
| Poison damage accumulates in render updates, crit rolls on each integer payout | Use a fixed simulation cadence if crit variance should be independent of frame rate. Preserve the fractional remainder and test refresh and expiry |
| Projectile and splash kills can split rocks, poison ticks and Reaction bypass the projectile method | Encode split eligibility explicitly and test each lethal source |
| Explosion uses center distance, Reaction includes partial hitbox overlap | Preserve the difference until a design change is approved. Test both just inside and outside the boundary |
| Ship slide and asteroid contact both request ship damage | Give one path ownership or deduplicate a contact before triggers. Keep invulnerability as a gameplay rule |

Pass a compact damage context containing instigator, target, source kind, amount, eligibility flags and chain ID. Resolve once, return actual HP lost and lethal status, then emit hit, death and reward events. Keep overkill out of totals. Queue secondary effects in stable priority and ID order, prevent an effect from retriggering itself in the same chain by default, and bound chain depth. Test two mutually triggering items, simultaneous lethal hits, pause, restart and a lethal hit that activates Reaction.


## 5. Budget the busiest moments

`levels/arena/game.gd:120` increases the natural asteroid threshold and spawn rate every 30 seconds after the first 30. At 10 minutes the threshold is 220 and rate is 8.22×. At 30 minutes they are 620 and 23.42×. These are admission thresholds, not predicted live counts. Offscreen cleanup removes bodies after five seconds. Deferred splits at line 271 can exceed the threshold. A large asteroid can become eight tiny descendants if all three generations split.

### Measured simulation baseline

Temporary GUT probe, headless fixed 60 Hz, 1280 × 720 fixture, natural spawns suppressed. Add tiny asteroids on a 40-unit grid starting at x = 1,000, all drifting right at 50, with offscreen expiry extended to 60 seconds. Warm up 12 ticks after each increase. Measure wall time between consecutive physics-frame signals for 120 ticks per row. This includes engine and fixture work. It excludes visible rendering and intentionally avoids contact-heavy clusters.

| Live asteroids | Median ms | 95th percentile ms |
|---:|---:|---:|
| 0 | 0.035 | 0.043 |
| 30 | 0.115 | 0.129 |
| 220 | 0.798 | 0.875 |
| 620 | 1.990 | 2.130 |

The isolated cost rose roughly with body count on this machine. This does not establish an FPS ceiling or a safe shipping cap. The current simulation suite checks cleanup and object counts. It cannot detect a GPU slowdown or a frame hitch during a chain explosion.

### Next measurements and changes, in order

1. **Stress overlapping effects.** In `bullet.gd:76` every detonation obtains the full enemy group and checks every center. Piercing repeats that work. At 620 enemies, 20 detonations mean up to 12,400 candidate checks. Compare squared-distance filtering with a physics circle query filtered to enemies, then retain the center-distance rule. Handle multiple shapes and result limits explicitly. Test dense clusters so a query cannot silently skip targets. Reaction runs at most once per 15 gameplay seconds. Its scan is lower priority.
2. **Control burst allocation.** Every bullet scene includes a dormant 100-particle CPU emitter, including shotgun pellets and Cree shots. Dormant emitters still add nodes. Move the burst into a separate effect scene spawned only on detonation. Preserve particle quality and the current visual radius, which is 1.5× damage radius. Remove the redundant Cree shape allocation after verifying the shared 6 × 10 scene shape. Pool only if allocation spikes remain. Reset pierced IDs, lifetime, velocity, team mask, damage, kind, scale and poison on reuse.
3. **Measure collision density before changing masks.** Enemies use layer 2 and mask 3, allowing enemy contacts. Asteroids also monitor up to eight contacts. Compare dispersed and crowded waves with the same count. Track physics pairs and contact behavior. Name layers and centralize masks. Preserve asteroid bouncing and enemy blocking unless deliberately changing gameplay. Reserve fragment capacity when scheduling splits and throttle ordinary spawns first. If a hard limit becomes necessary, define the fragment and reward policy before imposing it.
4. **Trim repeated entity work.** `levels/arena/drift.gd` inverts the canvas transform for every offscreen check. Cache one world rectangle per viewport per physics tick, retaining each body's margin. Retest zoom, resize and five-second grace. Disable Enemy poison processing while inactive. Profile per-frame health bar positioning on asteroids and Cree, then compare simple drawn bars or hiding full-health bars if the visual change is acceptable.
5. **Keep AI simple for now.** Eight Halons and three Cree are the default maxima. They follow one target using direct steering and range checks. Keep movement, aim validation and attack timing on physics ticks. If future swarms make decisions expensive, stagger target selection first. Verify retreat, burst cancellation and attack cooldowns under load.
6. **Separate rendering from simulation.** Keep the 540-high world viewport and full-resolution HUD. Compare GPU time and draw calls at zoom 1.0 and 0.7, with high and low particles. Inspect the full-screen damage overlay separately. The starfield generates points in `_draw()`, so avoid assuming it regenerates every frame. Emit stamina changes only when values change and update whole-second weapon text only when its displayed value changes.

### Proposed release benchmark

Use the same seed, recorded inputs, quality, resolution and hardware per comparison. Run desktop and web exports separately. Warm up 10 seconds, capture 60 seconds three times per scenario. Include normal play, crowded split chains with piercing explosives, sustained penetrating shotgun, mass poison, and opening a 100-item inventory. Capture median, p95 and p99 frame times, physics and script time, GPU time where available, draw calls, live bodies, projectiles, active effects, and memory after cleanup. Log worst-frame event counts.

For a proposed 60 FPS target, start with p95 at or below 16.7 ms and flag p99 above 33.3 ms. Set final budgets on intended hardware. Compare one change at a time. Keep timing thresholds out of ordinary shared-runner GUT tests and assert deterministic counts there instead.

## 6. Keep content understandable

- **Arena.** Keep `game.gd` as the scene wiring point. Extract progression first, then a spawn director and a run-state controller responsible for playing, paused, choosing upgrades and finished. Currently the market and pause menu both affect tree pause. Test queued upgrades and death during a deferred market opening.
- **Ship.** Keep movement and dash integration together. Extract weapon configuration and firing before adding more weapon branches. Move debug overrides to the same modifier interface. Replace implicit child-name assumptions such as fetching an Enemy and a specific CollisionShape2D from every target with an explicit damage receiver and hitbox contract.
- **Inventory.** The HUD caches one slot per ID but can grow beyond the play area. The pause panel rebuilds every slot on opening. Limit the live HUD to a recent subset with an overflow count, keep the complete scrollable pause list and refresh changed slots only. Verify long labels and 100 distinct items at the smallest supported display.
- **Audio.** Keep arena-owned playback and the existing polyphony limits. Replace one method and node per additional cue with a validated cue table containing stream, bus, volume and voice limit when the list grows. Coalesce simultaneous explosion sounds independently of hit resolution.
- **Documentation.** Keep the script style guide. Update the README checklist, which still lists the market, stamina, menu and power-ups as future work. Document scene ownership, collision layers, damage order and a worked item example alongside the relevant tests. Remove stale comments about wrapping and unused stage signals after checking consumers. Move the 90% temporary-offer chance and 15-second Cree delay into an explicit tuning profile so test settings are visible before export.

### Definition of done for a new effect

The definition has a stable ID, owner, scope, stacking rule, cap, timing, trigger eligibility, tooltip and asset references. Tests cover zero, one, many and capped stacks, interaction with another modifier, pause, expiry or removal where applicable, and restart. A new behavior declares the event it listens to and whether secondary hits can trigger it. A new numeric bonus requires no edits to projectile, enemy, HUD or market scripts.

## Suggested implementation sequence

1. Ship the XP fix and strict tests separately. Add the speed regression fixture and fix collision traversal in its own change.
2. Record the export baseline. Migrate Booster, then permanent damage and speed, with the current public methods acting as adapters. Remove old writes once the new path has parity.
3. Migrate weapon profiles, damage sources, Plasma, Penetration and Reaction one at a time. Compare the existing integration suite after each change.
4. Profile dense waves, apply the highest measured improvement, and repeat. Extract spawn and UI responsibilities as their dependencies become explicit.

## Verification and limits

Ran the repository's 14 GUT scripts headlessly at fixed 60 Hz. **83 of 84 passed, one pending, no failures.** The pending test observed duplicate XP. The additional speed and density probes were temporary and removed after measurement. No gameplay scripts or permanent tests were changed. No rendered desktop or browser benchmark was performed. The local sandbox reported a Godot log-write error during probe setup. Subsequent probes used a temporary log path.
