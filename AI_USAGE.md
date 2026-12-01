# AI usage log

What AI tools helped with during the jam, and which assets (if any) are AI-generated.
Used for the AI disclosure on the submission page.

Each dev's Claude adds entries **only under its own dev's heading**, one short line each.

## Jaromir Prochazka
- Project setup: Compatibility renderer, folder structure, .gitignore, TODO/AI_USAGE/CREDITS templates (Claude Code)
- City map + prefabs (buildings, street props, trees, taxi), window shader, READMEs in scenes/city/ (Claude Code)
- Player character: third-person movement/camera script, potato model, test scene, README in scenes/player/ (Claude Code)

## Martin Mikestik
- Headline/ranking/results round (`scenes/headline/`): round logic, scoring, newspaper + phone UI styles, offline playtest with bots (Claude Code)
- Test-photo generator script `tools/gen_test_photos.py` (Claude Code)

## rolloj
- City life groundwork: agents, stimuli and reactions, incident director, placeholder test scene (Claude Code)
- 26 city incidents: ideas suggested by Claude on request and chosen by rolloj; scripts, data, figures and poses (Claude Code)
- Main game scene (`scenes/game/`): connects city, player, city life, headlines and Photon; crowd sync, photo taking and sharing, placeholder UI (Claude Code)

## bedoyaf-admin (networking)
- Photon Fusion setup: web export preset with Photon's templates, network test scene (Host/Join, room code, synced square) (Claude Code)
- Multiplayer round fixes in `scenes/game/`: host-driven phase changes on network time (writing/voting desync), "I'm done" to end the photo phase early, 2-minute photo timer (Claude Code)
- Smooth remote player movement: buffered interpolation in `net_player.gd` (Claude Code)
- 5 city incidents requested by bedoyaf-admin (granny under roots, bird bomber, "Stop protests!" protester, smoking horse, costume mascot dance): props, poses, agent and incident data (Claude Code)
- Main menu layout/usability polish: sections, bigger controls, room code entry, player count, focus/Enter handling (Claude Code)
- Player model and animation polish (with Jaromir's OK): code-built potato reporter model, per-player accent colours, walk/idle animation; NPC pose blending and softer walk (Claude Code)
- Game name "Clickbait Battle" in project/menu; curb collision fix (player rolls over 15 cm curbs at any speed/angle); incidents 32 alien toilet break and 33 mayor kidnapping (Claude Code)
- Build pipeline: GitHub Actions workflow `.github/workflows/release.yml` (Godot headless web export, GitHub Releases, itch.io via butler) (Claude Code)

## AI-generated assets
*(List any here, with the tool used, if the jam rules allow them.)*
- `assets/sprites/test_photos/*.jpg`: **placeholder test images only**, drawn by a Python script Claude wrote (`tools/gen_test_photos.py`). Replace with real photos from the photo phase; don't ship them as content.
- Bot headlines/names in `scenes/headline/headline_playtest.gd` and UI texts in `scenes/headline/*_skin.gd` (masthead "The Daily Mosquito", app name "skeetr", screen captions) were written by Claude: team to review/replace.
- City 3D models and map layout (`scenes/city/`, `assets/shaders/building_windows.gdshader`): designed and built by Claude Code from primitive meshes, on request by Jaromir Prochazka. Art direction (NYC-inspired, low poly, bright saturated colours) given by Jaromir.
- Player character 3D model (`scenes/player/player.tscn`): built by Claude Code from primitive meshes, following Jaromir's character description (white potato, black top hat, stick limbs, phone).
- City life figures, animals, vehicles, props and poses (`scenes/city_life/`): built by Claude Code from primitive meshes, on request by rolloj.
- New city life props, figures and poses for incidents 27–31 (tree with roots, protest sign, horse cigarette and smoke, costume mascot, bird splat): built by Claude Code from primitive meshes, on request by bedoyaf-admin. The mascot is an original placeholder design, not any brand's mascot.
- Player character model rebuild (`scenes/player/player_model.gd`): built by Claude Code from primitive meshes on request by bedoyaf-admin, keeping Jaromir's design (white potato, top hat, stick limbs, phone) and adding a PRESS card, a tie and per-player accent colours (PLACEHOLDER colours).
- Props and figures for incidents 32–33 (UFO, tractor beam, alien head, kidnapper balaclava, mayor's chain of office, getaway van colours): built by Claude Code from primitive meshes on request by bedoyaf-admin (PLACEHOLDER designs).
