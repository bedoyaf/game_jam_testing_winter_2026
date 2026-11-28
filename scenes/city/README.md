# City map

`city_map.tscn` is the whole playable map: one New York–style city block surrounded by streets, with the facing blocks across the streets as the map boundary. Style: low poly, bright saturated colours, low detail.

All pieces are reusable prefabs in [`prefabs/`](prefabs/README.md). The map only places them.

## Using it

- Open `city_map.tscn` and press **F6** (Run Current Scene) to look around. The map has no camera or player yet.
- To use it in the game, instance `city_map.tscn` into the game scene and spawn the player at the `PlayerSpawn` marker. **PLACEHOLDER:** the spawn position (east sidewalk) is not a team decision yet.
- The map has its own `WorldEnvironment` and `Sun`. If the game scene brings its own, delete these two nodes from the map.
- The project's main scene is not set. That's a shared `project.godot` change for the team to make.

## Layout (top view, 1 unit = 1 m, +X right, +Z down)

```
             avenue x=-29                     avenue x=+29
                  ║    closure z=-70   closure z=-70  ║
   NW corner bldg ║       North outer row             ║ NE corner bldg
 ═════════════════╬═══════════════════════════════════╬═════════════════ street z=-49
 closure x=-50    ║   ┌──────── CENTRAL BLOCK ──────┐ ║    closure x=+50
                  ║   │ lots x -20..20, z -40..40   │ ║
  West outer row  ║   │ 14 buildings + pocket park  │ ║  East outer row
  (fronts x=-38)  ║   │ (park on the west side)     │ ║  (fronts x=+38)
                  ║   └─────────────────────────────┘ ║
 closure x=-50    ║                                   ║    closure x=+50
 ═════════════════╬═══════════════════════════════════╬═════════════════ street z=+49
   SW corner bldg ║       South outer row             ║ SE corner bldg
                  ║    closure z=+70   closure z=+70  ║
```

| Element | Size / position |
|---|---|
| Central block lots | x −20…20, z −40…40 (building fronts on this line) |
| Sidewalks | 4 m wide, top at **y = 0.15** (15 cm curb) |
| Streets and avenues | 10 m wide, road surface at **y = 0** |
| Outer building fronts | x = ±38, z = ±58 |
| Playable area | about 100 × 140 m, closed on all sides |

Every street that leaves the map ends in a `street_closure` (green construction hoarding with a 10 m tall collider). Buildings form a continuous wall, so the player can't leave the map or get into the block interior.

## Scene tree

```
CityMap (Node3D)
├── WorldEnvironment        sky, flat ambient colour, linear tonemap
├── Sun                     DirectionalLight3D, 2-split shadows, 80 m max distance
├── PlayerSpawn             Marker3D (PLACEHOLDER)
└── NavigationRegion3D      everything static is under here (navmesh not baked yet)
    ├── Ground              StaticBody3D: asphalt, 9 sidewalk slabs, centre lines (MultiMesh)
    ├── Buildings           North/South/East/West rows, Outer* rows, Corner* buildings
    ├── StreetFurniture     lamps, traffic lights, signs, hydrants, trash cans, crosswalks
    ├── Trees
    ├── Vehicles            5 parked taxis (static)
    └── Boundary            8 street closures
```

Node names say where things are, e.g. `East03_Walkup` is the 3rd building of the central block's east row.

## Performance

The target is a WebGL build with many NPCs, so the map is kept cheap:

- **No textures, no imported models.** Everything is Godot primitive meshes (boxes, low-segment cylinders, faceted spheres) with flat-colour materials.
- **Windows cost no geometry.** One shader (`res://assets/shaders/building_windows.gdshader`) paints windows on plain boxes, so a building is 2–7 draw calls.
- **Repeated small parts are MultiMeshes:** crosswalk stripes, road centre lines, fire escapes and closure barriers are one draw call each.
- **Small props disappear at a distance** (`visibility_range_end` of 60–120 m) and most don't cast shadows.
- Materials have specular off and Lambert diffuse, which is the cheapest lit shading.

Measured in the Compatibility renderer (GTX 1650 Ti, 1280×720), shadows on:

| View | Draw calls | Triangles |
|---|---|---|
| Street level, typical | 380–540 | 9k–14k |
| Facing a street closure | ~110 | ~3k |
| Aerial overview | ~240 | ~7k |

Shadows are the biggest cost. Turning off `Sun → Shadow` cuts draw calls by about 35–45%, so that's the first thing to try if the web build is slow. These numbers are from a native run, so check the WebGL build on a mid-range laptop as well.

## Ready for NPCs

- **Collision:** all static geometry is on **collision layer 1**. Buildings, ground, poles, trees, hydrants, benches, trash cans, taxis and closures all have simple box or cylinder shapes.
- **Navigation:** `NavigationRegion3D` already holds a `NavigationMesh` set up for human-sized agents (radius 0.5, height 1.75, max climb 0.25 so agents can step up the curb). It parses static colliders and is limited to the playable area. **It isn't baked yet.** When NPCs are added, select the node and click **Bake NavigationMesh**, then bake again after any map change. A test bake took about 90 ms, gave about 870 polygons, and found paths around the whole block.
- Which areas NPCs may walk on (sidewalks only, or roads too) is a team decision. It can be done later with navigation layers or by splitting the region.

## Known limitations / to check

- **Curbs are 15 cm.** A `CharacterBody3D` player with a capsule usually slides up them, but test with the real player controller. If it gets stuck, lower the curb (the Ground slab height) or add step handling.
- Taxis are static obstacles, not vehicles.
- Street lamps don't emit light (no light nodes, for performance). The lamp heads are only emissive.
- Not tested in a browser yet.
