# City prefabs

Self-contained `.tscn` prefabs for building the city. Each prefab has its own meshes, materials and collision embedded, so you can copy, edit or delete one without breaking the others.

**Dependencies (the only ones):**
- Every building uses `res://assets/shaders/building_windows.gdshader`.
- `nature/pocket_park.tscn` instances `nature/tree.tscn` and `street/bench.tscn`.

## Conventions

| Rule | Why |
|---|---|
| **1 unit = 1 m.** | |
| **Origin at the bottom centre.** For buildings it's the bottom centre of the **front facade**. | Place a building by its street-facing edge. |
| **Front faces local +Z.** Buildings extend toward −Z (depth); width is along X. | Rotate Y by 0 / 90 / 180 / −90 to face +Z / +X / −Z / −X. |
| **Buildings sit at y = 0** (road level, sinking 15 cm into the sidewalk). **Props sit at y = 0.15** (sidewalk top). Crosswalks and taxis sit at y = 0. | |
| **Root is a `StaticBody3D`** with simple box or cylinder collision on layer 1. The exception is the crosswalk (a `Node3D`, flat, no collision). | Player and NPCs collide; a navmesh can be baked from it. |
| **Building widths and depths are odd multiples of 2 m** (6, 10, 14, 18, 22). **Heights are 4 + 3·n m.** | Keeps whole windows at corners and full top floors (see the window shader below). |
| Don't scale building nodes; change the `BoxMesh` size instead. | The window shader works in unscaled mesh space. |
| Materials: Lambert diffuse, specular off, roughness 1. | Cheapest lit shading, flat low-poly look. |

## Buildings (`buildings/`)

Every building's main volume is one box with a `ShaderMaterial` using the window shader. Its colours and window size are in that material's shader parameters.

| Prefab | W × D × H (m) | Look | Extras | Draw calls |
|---|---|---|---|---|
| `building_brownstone` | 10 × 14 × 13 | terracotta, cream windows from 1 m up | stoop + door, white cornice | 4 |
| `building_walkup` | 10 × 14 × 16 | pink, shop windows | front fire escape (1 MultiMesh) | 3 |
| `building_slim_tower` | 10 × 18 × 31 | purple | roof box | 3 |
| `building_corner_shop` | 10 × 14 × 10 | yellow, shop windows | green awning, red sign board (blank) | 4 |
| `building_narrow` | 6 × 14 × 19 | lime green | – | 2 |
| `building_apartment` | 14 × 18 × 22 | teal | rooftop water tower | 5 |
| `building_loft` | 14 × 14 × 16 | orange, big industrial windows | dark cornice | 2 |
| `building_office_tower` | 18 × 18 × 43 | blue, mostly glass | roof box, red antenna (to ~54 m) | 3 |
| `building_art_deco_tower` | 22 × 22 base, setbacks 14² and 6², 58 m + spire to 66 m | cream with gold bands | stepped tiers, gold spire | 6 |

### Window shader (`res://assets/shaders/building_windows.gdshader`)

The shader paints windows on any `BoxMesh` with no extra geometry: the side faces get windows and the top face gets `roof_color`. Main parameters:

| Parameter | Default | Meaning |
|---|---|---|
| `wall_color`, `window_color`, `roof_color` | | Colours |
| `window_spacing` | 2.0 | Distance between window centres (m) |
| `floor_height` | 3.0 | Distance between floors (m) |
| `window_size` | 1.0 × 1.6 | Window width × height (m) |
| `ground_floor_height` | 4.0 | No regular windows below this world height |
| `storefront` | false | Large shop windows on the ground floor |
| `window_variation` | 0.15 | Random brightness per window |

Columns are centred on the box's centre, which is why widths must be odd multiples of `window_spacing`. Floors are counted from world y = 0, so stacked boxes (as in the art-deco tower) line up.

## Street (`street/`)

| Prefab | Size | Notes |
|---|---|---|
| `street_lamp` | 6 m pole | Arm points +Z (toward the road). Emissive head, no real light. |
| `traffic_light` | 5.5 m pole, 4 m arm | Arm over the road toward +Z; lamps face +X. Static red and green lamps. |
| `street_sign` | 3.3 m | Two crossed green blades with no text. |
| `fire_hydrant` | 0.8 m | |
| `trash_can` | 0.9 m | |
| `bench` | 1.8 m wide | The sitter faces +Z. |
| `crosswalk` | 10 × 3 m | Stripes across a 10 m road along X. 1 draw call (MultiMesh), no collision. |
| `street_closure` | 18 m wide | Map boundary for a street end: 3.5 m green hoarding, orange barriers, warning sign, **10 m tall collider**. Front faces +Z (toward the playable area). |

## Nature (`nature/`)

| Prefab | Size | Notes |
|---|---|---|
| `tree` | ~5.5 m tall | Tree pit, trunk, 2 faceted crowns (flat-shaded `ArrayMesh`). Collision on the trunk only. |
| `pocket_park` | 14 × 14 lot | Grass, back wall, front fence with a 4 m entrance, bushes, 2 trees, 2 benches. Place at y = 0.15 like a building lot. |

## Vehicles (`vehicles/`)

| Prefab | Size | Notes |
|---|---|---|
| `taxi` | 1.9 × 4.4 m | Static parked car, length along Z. Box collision. |

## Adding a new prefab

1. Duplicate the closest existing prefab and edit it in the editor.
2. Follow the conventions above (origin, facing, sizes, `StaticBody3D` with simple collision).
3. Prefer a few large boxes over many small parts. Repeated small parts go in one `MultiMeshInstance3D`.
4. Small props: set **Visibility Range End** (60–120 m) and turn off **Cast Shadow**.
5. Add a row to the tables above.

## How these were made

The prefabs and the map were generated once by a throwaway Godot script (not in the repo) using Godot's own API, so the scene files and UIDs are Godot-generated. From now on, edit them normally in the editor.
