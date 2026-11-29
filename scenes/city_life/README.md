# City life (owner: rolloj)

People, animals, vehicles and the incidents between them.

**Try it:** run `test/city_life_test.tscn` with F6. Each button starts an incident and moves the camera to it. Other incidents keep starting on their own.

## How it fits together
- `CityLife` runs the agents. `IncidentDirector` (its child) picks which incident starts and when. `Props` holds splats and litter on the ground.
- `content/city_catalog.tres` lists the population and the incidents. Incidents are in `content/incidents/`, agent types in `content/agents/`. Edit them in the inspector.
- **Stimulus:** something agents notice nearby. An agent's `reactions` decide what it does, and a reaction can emit another stimulus, so one incident can set off others.
- **Incident:** roles (recruited from the city or spawned) that play phases in order.
- **Figure:** the visible body, built from simple shapes. Poses are in `figures/figure.gd` (the `action_name` values), props and worn extras in `figures/prop_library.gd`.

Numbers marked `PLACEHOLDER` in the scripts, and the numbers in `content/`, are not team decisions yet.

## City and environment
The game uses the town: see `scenes/town/README.md`, also for how agents follow the terrain.

`CityMapLayout.build()` describes the older `scenes/city/city_map.tscn`: sidewalk and crosswalk paths, two car loops and event spots. **If streets, sidewalks or curb props move in the map, update `city_map_layout.gd` too.** Agents follow these paths and have no collision of their own.

Event spot tags: `plaza` (the eight dead ends), `road`, `park`, `wall`.

## Using it in the game
Instance `city_life.tscn` at the city's origin, set `catalog` to `content/city_catalog.tres`, and call `start(TownLayout.build(), seed)`.

## Multiplayer
Used by `scenes/game/crowd_sync.gd`:
- The host calls `start()` and sends `take_snapshot()`, which holds the complete visible state of all agents.
- Everyone else calls `start_remote()` and `apply_snapshot()`, which creates, moves and removes agents to match.
- `take_over()` turns a displayed city into a simulated one when the host leaves.
- `Props.dropped(kind, at)` reports splats; other clients repeat `Props.drop(kind, at)`.
- New poses and props must be added to `Figure.POSES` / `PropLibrary.KINDS`, or other clients won't see them.

## Other features
Call `CityLife.emit_stimulus(kind, position, radius)` to make agents notice something a player does.
