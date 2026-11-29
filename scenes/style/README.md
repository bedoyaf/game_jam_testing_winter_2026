# Art style (owner: rolloj)

Flat illustrated look: muted colours, two-tone light, no shine, pale sky and soft haze.

- **`art_style.gd`**: put an `ArtStyle` node in a scene and it restyles that scene when the game starts: sky, sun, haze and every material. Models and scenes from other areas are picked up automatically, and their files aren't changed. The look is only visible in the running game, not in the editor. **To turn it off, delete the `ArtStyle` node** (city life figures stay muted).
- **`building_flat.gdshader`**: what `assets/shaders/building_windows.gdshader` is swapped for. It has the same parameters. If that shader changes, change this one too.
- **`ui_theme.gd`**: paper and ink theme for the menu, HUD and pause screen. The headline screens have their own skins.

## Good to know
- Pick normal colours for new models; `ArtStyle.soften()` mutes them. City life meshes are muted in `MeshBuilder`.
- After giving a mesh a new material while the game runs, call `ArtStyle.restyle(node)`.
- `sun_energy` is low on purpose: the Compatibility renderer adds sunlight after converting to screen colours, so it counts for much more than you'd expect.
- All look values are PLACEHOLDER until the team agrees on the art style.
