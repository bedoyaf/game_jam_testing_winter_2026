# Player

The playable character: a white potato journalist with a black top hat, stick arms and legs, holding a phone up ready to take a photo. Third-person camera, low poly, built from primitive meshes to match the city.

| File | What it is |
|---|---|
| `player.tscn` | The player prefab: model, collision, camera rig. |
| `player.gd` | Movement, camera and walk animation (`class_name Player`). |
| `player_test.tscn` | Test scene: the city map plus the player. Open it and press **F6** to run around. |

`player.tscn` depends only on `player.gd`. It doesn't depend on the city, so you can drop it into any scene that has floor collision on layer 1.

## Controls (PLACEHOLDER, controls are a team decision)

| Input | Action |
|---|---|
| W A S D / arrow keys | Move (relative to the camera) |
| Mouse | Look around (after clicking into the game) |
| Click | Capture the mouse (browsers only allow this after a click) |
| Esc | Release the mouse |

`player.gd` registers the move actions (`move_forward`, `move_back`, `move_left`, `move_right`) at startup **only if they don't already exist**. When the team adds them to **Project Settings → Input Map**, those bindings win and the defaults in the script are ignored.

## Scene tree

```
Player (CharacterBody3D, player.gd)      capsule r 0.3, h 1.5, about 1.5 m tall with hat
├── CollisionShape3D
├── Model (Node3D)                       rotated to face the movement direction; faces -Z
│   ├── LegLeft / LegRight (Node3D)      hip pivots, swung by the script; Leg + Shoe meshes
│   └── UpperBody (Node3D)               bobs while walking
│       ├── Body                         lumpy flat-shaded potato (baked ArrayMesh)
│       ├── EyeLeft / EyeRight
│       ├── HatBrim / HatCrown
│       ├── ArmLeft / ArmRight, HandLeft / HandRight
│       └── Phone (Node3D)               Case, Screen (faces the player), Lens (faces forward)
└── CameraPivot (Node3D)                 yaw; doesn't rotate with the model
    └── SpringArm3D                      pitch; 3.5 m, pulls in when a wall is behind
        └── Camera3D
```

- **Forward is −Z** (Godot's convention for characters and cameras). City prefabs use +Z as their "front facade"; that's a separate convention for static placement.
- The `Phone` node is where photo features can attach, e.g. the photo camera's viewpoint.
- Walking is animated in code from the actual velocity (legs swing, body bobs), so there are no animation files.

## Script settings (`@export`, all PLACEHOLDER tuning)

| Setting | Default | Meaning |
|---|---|---|
| `is_local_player` | true | Reads input and uses its own camera. Set to false for other players' copies. |
| `move_speed` | 5.0 m/s | |
| `acceleration` | 30.0 | How fast the player reaches full speed and stops |
| `turn_speed` | 12.0 | How fast the model turns to the movement direction |
| `max_step_height` | 0.3 m | Ledges the player walks up automatically (city curbs are 0.15 m) |
| `mouse_sensitivity` | 0.003 | |
| `min_pitch_degrees` / `max_pitch_degrees` | −60 / 25 | Camera up/down limits |
| `step_frequency`, `leg_swing_degrees`, `body_bob_height` | 2.2 / 40 / 0.04 | Walk animation |

There's no jump or sprint. They weren't requested, and controls haven't been decided.

## Multiplayer notes

No networking is implemented. The networking owner sets up Photon Fusion, and the authority model is a team decision. The prefab is prepared for it:

- One prefab works for both the local player and remote players: set `is_local_player = false` on remote copies, so they don't read input and don't take the camera.
- The walk animation uses `velocity`, so a remote copy animates correctly if its velocity is synced (or set from its position change).

## Performance

16 small meshes (16 draw calls), under 500 triangles, materials with specular off. The character casts a shadow. Movement uses one `move_and_slide` per physics frame, plus three `test_move` calls only when the player is against a wall.

## Tested

- In `player_test.tscn` with the Compatibility renderer (native, not in a browser): the player walks, turns, steps up and down the 15 cm curb, and stops at walls.
- **Not tested:** in a web build, mouse capture in a browser, and two or more players.
