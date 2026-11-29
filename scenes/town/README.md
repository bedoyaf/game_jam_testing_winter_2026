# Town (owner: rolloj)

The bigger city used by the game: a harbour town on a slope, 6 blocks instead of 1, about 200 × 150 m and 10 m of height difference. It replaces `scenes/city/city_map.tscn`, which is unchanged. To go back, put `city_map.tscn` into `game.tscn` and use `CityMapLayout` in `crowd_sync.gd` (and change the spawn in `game.gd`).

Everything is built by code when the game starts (about 0.3 s on a desktop PC), from fixed seeds, so it is the same on every client. Open `town.tscn` in the editor and you only see sun, sky and spawn. Run `scenes/city_life/test/city_life_test.tscn` to look around.

| File | What it does |
|---|---|
| `town_plan.gd` | Street and block positions and the **shape of the land** (`height()`). Start here. |
| `town.gd` | Puts everything together: ground, houses, square, park, yards, promenade, trees, collision. |
| `town_houses.gd` | House styles, colours and the town hall. |
| `town_props.gd` | Trees, lamps, stalls, benches, boats and other repeated things. |
| `town_mesh.gd` | Merges shapes into one mesh, so a row of houses is one draw call. |
| `town_layout.gd` | Walking paths, car lanes and event spots for city life. |
| `foliage.gdshader`, `water.gdshader` | Leaves in the wind, the sea. |

## Terrain and city life
People, cars and incidents move on a **flat** plane (0 = road, 0.15 = sidewalk). `CityLayout.ground_height` is only added when they are drawn, so incidents didn't need changes. Use `layout.on_land()` / `layout.flattened()` to convert between the two.

## Good to know
- If you move something in `town.gd`, check that it isn't on a path in `town_layout.gd`. Agents have no collision.
- Houses cast shadows with a simplified second mesh.
- Layout, colours, sizes and event spots are PLACEHOLDER until the team agrees.
