# Rogue Invader | Sector progression proposal

**Status** · Brainstorming draft. The sector names, bosses, rewards and balance values below are proposals for playtesting.

**Recommended direction** · Let players finish a sector by surviving and fighting near their starting point. Give them reasons to fly farther by placing valuable, optional encounters throughout open space. Once the jump drive is charged, the player decides when to challenge the boss.

## 1. Core gameplay loop

The ship is crossing increasingly hostile regions of space to reach the source of an invasion. Each sector has its own environment, enemies, hazards, encounters and boss. Preserve the continuous arena and momentum-based movement within each sector.

```mermaid
flowchart TD
    A[Start run] --> B[Enter sector]
    B --> C[Explore, fight and upgrade]
    C --> D{Drive charged?}
    D -->|No| C
    D -->|Yes| E{Initiate jump?}
    E -->|Keep exploring| C
    E -->|Jump| F[Boss intercepts ship]
    F -->|Boss defeated| G{Final sector?}
    G -->|No| H[Choose core and destination]
    H --> B
    G -->|Yes| I[Victory]
    C -->|Ship destroyed| J[Run summary]
    F -->|Ship destroyed| J
```

The central decision is whether another encounter is worth risking the health the player needs for the boss.

## 2. Design influences

| Game | Idea to borrow | Space adaptation |
|---|---|---|
| Deep Rock Galactic Survivor | Objectives under escalating pressure | Charge the jump drive while surviving increasingly dangerous waves |
| Enter the Gungeon | Discovery and hidden rewards | Find wreckage, abandoned stations and anomalies in open space |
| Risk of Rain 2 | Player-controlled boss activation | Initiate a jump when ready to fight |
| Hades | Meaningful route selection and a skill-based path to victory | Preview destination risks and rewards. Allow a skilled player to win on the first run |

## 3. Sector progression and route selection

Start with a target of **five sectors in 25–40 minutes** for a successful run. Each sector introduces a mechanic that its boss later tests.

| Example route | Environment | New challenge | Boss |
|---|---|---|---|
| 1. The Debris Belt | Asteroids and wreckage | Positioning, combat and dashing | The Devourer |
| 2. Crimson Nebula | Red gas clouds | Limited visibility and ambushes | The Specter |
| 3. The Graveyard | Destroyed capital ships | Automated defenses and destructible systems | The Dreadnought |
| 4. Event Horizon | Black holes and gravitational anomalies | Gravity changes movement and projectile paths | The Singularity |
| 5. The Invasion | Alien-controlled space | Coordinated enemy fleets | The Overmind |

After each nonfinal boss, present two or three destinations with enough information to make a decision. For example, a damaged ship might need the colony, while a strong build could risk the nebula for rare loot.

| Destination | Danger | Opportunity | Hazard |
|---|---|---|---|
| Crimson Nebula | High | Increased rare item chance | Reduced visibility |
| The Graveyard | Moderate | More satellites | Hostile defense turrets |
| Abandoned Colony | Low | More health pickups | Large asteroid fields |

A later version could draw five stops from 15–20 sectors. Keep the first prototype small enough to test whether route choices actually change how players fly and build their ships.

## 4. Jump drive charge

Combat and optional objectives supply energy. At 100 charge, the jump becomes available. Initiating it attracts a boss that blocks escape until defeated.

| Action | Proposed charge |
|---|---:|
| Destroy a naturally spawned asteroid | +1 |
| Destroy a Halon | +3 |
| Destroy a Cree | +5 |
| Destroy an elite | +15 |
| Complete a random encounter | +25 |
| Destroy an enemy station | +40 |

Award asteroid charge once per naturally spawned family. The simplest rule gives the parent one point and its fragments zero. An alternative is to divide a fixed reward across descendants. Test that splitting cannot accelerate charge disproportionately.

Skilled players can progress quickly through combat. Exploration provides another route to a full charge, while players who want more upgrades can delay the jump.

## 5. Threat and farming

Keep two independent difficulty values. **Sector difficulty** rises with each jump. **Local threat** grows with time spent in the current sector and resets on arrival in the next one. The reset gives players a brief recovery period after the boss.

| Local time | Threat | Proposed change |
|---|---|---|
| 0–2 minutes | Low | Standard enemies |
| 2–4 minutes | Moderate | Increased density |
| 4–6 minutes | High | Elite enemies appear |
| 6–8 minutes | Severe | Formations and environmental hazards |
| 8+ minutes | Critical | Stronger reinforcements |

Give each sector a finite satellite supply, with occasional extra rewards from encounters. Preview remaining opportunities so the player can judge whether staying is worthwhile. Playtest how this interacts with repeatable XP rewards and the existing time-based spawn curve. Avoid applying two separate density increases to the same wave unintentionally.

## 6. Optional encounters

| Encounter | Player decision | Reward or consequence |
|---|---|---|
| Abandoned station | Dock and choose a service | Repair 30% of maximum health, reroll an item, purchase an upgrade or trade three common items for a rare one |
| Distress signal | Protect a friendly ship for 30 seconds or fly past | Guaranteed rare item on success |
| Alien artifact | Accept a permanent tradeoff or decline it | A powerful change to the current build |
| Derelict capital ship | Destroy defenses and breach cargo compartments | Salvage from a miniature dungeon inside the arena |
| Gravitational anomaly | Navigate distorted movement and projectile paths | An item at the center |
| Bounty target | Follow a directional signal to hunt a modified enemy | Optional reward and jump charge |

### Example artifact offers

| Benefit | Permanent cost for this run |
|---|---|
| +100% projectile damage | −40% maximum health |
| +2 projectiles per shot | −30% damage per projectile |
| Unlimited stamina | −50% maximum speed |
| Double satellite rewards | Increased enemy spawn rate |

### Persistent locations

Ordinary drifting entities can despawn after five seconds offscreen. A discovered station needs to remain available when the player returns. Store each location's position, remaining rewards and completion state for the sector. Load its scene when nearby and restore that state on re-entry. Test that revisiting a completed encounter cannot duplicate its reward.

## 7. Boss encounters

### The Devourer · Positioning and dash timing

A giant living asteroid consumes smaller rocks to repair itself. It charges the ship, launches fragments, emits a shockwave and pulls nearby asteroids inward. Players must decide when to attack the boss and when to destroy its food supply. Telegraph the charge and shockwave clearly.

### The Specter · Reaction and awareness

A stealth ship vanishes into nebula clouds, teleports short distances and deploys decoys. Briefly reveal its true location before each concentrated burst so attentive players can evade or counterattack.

### The Dreadnought · Target prioritization

A battleship has independently destructible systems. Let the player dismantle the threats most dangerous to their build.

| Destroyed component | Consequence |
|---|---|
| Left turret | Left-side barrage stops |
| Right turret | Right-side barrage stops |
| Shield generator | Hull becomes vulnerable |
| Engines | Movement slows |
| Hangar | Fighter launches stop |

### The Singularity · Momentum control

Alternate attraction and repulsion, bend projectile paths and create orbiting debris. Give players time to read the direction of the next gravity shift and use their existing momentum to escape.

### The Overmind · Final encounter

Combine mechanics introduced in earlier sectors across several phases. If routes branch, ensure each required mechanic has a readable introduction even for players who skipped its original sector.

## 8. Boss rewards and Ship Cores

Offer one of three Ship Cores after each nonfinal boss. A core changes how the ship plays and interacts with ordinary satellite items.

| Core | Proposed effect |
|---|---|
| Fusion | Every fifth projectile explodes |
| Replication | Each projectile has a chance to duplicate |
| Gravity | Projectiles attract nearby enemies |
| Overclocked | Fire rate increases as health falls |
| Phase | Dashing passes through enemies |
| Salvage | Enemies can drop additional loot |
| Temporal | Dashing briefly slows nearby enemies |
| Reactive | Taking damage releases a circular projectile barrage |

Before combining trigger-based cores, settle whether shotgun pellets count individually, whether duplicates can replicate again and whether secondary explosions activate other effects. Use the [remaining architecture checklist](architecture-remaining.md) to plan bounded effect chains.

## 9. Godot scene architecture

Keep a persistent run scene. The player and inventory survive sector transitions. Replace the current sector subtree inside the world viewport, leaving the HUD and menus outside the low-resolution world.

```mermaid
flowchart TD
    R[Run] --> S[Run state]
    R --> M[Sector manager]
    R --> H[HUD and menus]
    R --> V[World viewport]
    V --> P[Player]
    P --> I[Inventory and modifiers]
    V --> C[Current sector]
    C --> D[Spawn director]
    C --> E[Environment]
    C --> A[Encounters]
    C --> B[Boss manager]
```

### Suggested project layout

These are proposed destinations for new or extracted responsibilities. The [current architecture](gameplay-architecture.md) describes the existing files.

| Proposed path | Purpose |
|---|---|
| `levels/run/run.tscn` and `run.gd` | Persistent scene and transition coordination |
| `levels/run/run_state.gd` and `progression.gd` | Run totals, player progression and route history |
| `levels/sectors/sector.gd` | Shared sector lifecycle |
| `levels/sectors/sector_definition.gd` | Data for hazards, enemy pools, rewards and boss selection |
| `levels/sectors/sector_manager.gd` | Destination choices, loading and unloading |
| `levels/sectors/debris_belt/` and `levels/sectors/crimson_nebula/` | One scene and tuning resource per sector |
| `entities/bosses/boss.gd` | Shared boss health, phases and defeat signals |
| `entities/bosses/devourer/` and `entities/bosses/specter/` | Individual boss scenes and attack scripts |
| `systems/spawn_director.gd`, `threat_manager.gd` and `encounter_manager.gd` | Spawn schedules, pressure and optional encounters |

### Transition contract

| Preserve between sectors | Reset or remove on departure |
|---|---|
| Current and maximum health | Local threat and sector clock |
| Inventory, weapon upgrades and Ship Cores | Enemies, boss and active projectiles |
| Level and XP | Jump charge and sector objectives |
| Total gameplay time and run statistics | Uncollected pickups and sector locations |

The current inventory belongs to the ship. Replacing the entire scene with `change_scene_to_file()` would require restoring that state. Instead, stop outgoing spawns, clear transient combat objects, unload the sector and attach the next one. Check where bullets and effects are parented so objects attached beside the persistent ship cannot follow it through a jump.

## 10. Progression alternatives

| Model | Strength | Tradeoff |
|---|---|---|
| Timed survival | Straightforward pacing | Players may spend time waiting |
| Kill-based | Rewards aggression | Repetitive objectives |
| Objective-based | Varied goals | More encounter content to build |
| Room-based | Controlled encounter balance | Constrains open-space movement |
| Exploration-based | Discovery and navigation | Requires a richer world |
| Hybrid sectors | Freedom, varied routes and replayability | More interacting systems to maintain |

**Main open decision:** How much travel should the game require? Test a survival-first route where threats come to the player alongside an exploration-first route where the player seeks rewards. The hybrid succeeds if both can reach the boss and exploring produces enough value to justify the risk.

## 11. First playable prototype

### Phase 1 · Prove the progression loop

- [ ] Separate persistent run state from the current arena.
- [ ] Load a second sector without losing inventory, health or upgrades.
- [ ] Implement jump charge, local threat and manual jump activation.
- [ ] Verify that old projectiles, spawn timers and pickups disappear on transition.

### Phase 2 · Build one complete boss fight

- [ ] Create the shared boss component and The Devourer.
- [ ] Add a boss health bar and readable attack telegraphs.
- [ ] Handle victory, defeat and a single reward selection.

### Phase 3 · Test replayability

- [ ] Give the second sector a distinct mechanic and environment.
- [ ] Build three optional encounters and three Ship Cores.
- [ ] Add a victory screen for the two-sector prototype.
- [ ] Compare players who jump immediately, explore actively or stay to farm. Record charge time, health entering the boss fight, items earned and total run time.

### Decisions to make during playtesting

- Can a player who stays near the starting point reliably reach full charge?
- Does extra farming offer a meaningful risk, or is waiting always optimal?
- Should ordinary spawns stop, slow down or continue during the boss fight?
- Should temporary weapons expire on jump or carry their remaining duration forward?
- Does each destination preview give enough information to choose a route based on the current build?
