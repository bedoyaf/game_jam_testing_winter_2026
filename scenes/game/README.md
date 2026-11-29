# Game

`game.tscn` is the main scene. It connects the other features and contains no gameplay of its own:
town (`scenes/town`), player (`scenes/player`), city life (`scenes/city_life`), headlines (`scenes/headline`) and Photon.

**Use Godot 4.6.1** (the Photon web templates are built on it).

## Flow
Menu -> lobby (room code, host presses start) -> photo phase -> headline, voting and results (`HeadlineRound`) -> lobby.

| File | What it does |
|---|---|
| `game.gd` | The flow above, and passes round messages to `HeadlineRound`. |
| `session.gd` | Connect, list of public rooms, host public/private, join by code, player names. Based on `scenes/network/net_test.gd`. |
| `crowd_sync.gd` | The host simulates the crowd and sends all of it 8 times a second (about 1.5 KB each). |
| `photo_share.gd` | Sends photos as JPEG in 8 KB pieces. |
| `photo_mode.gd` | Phone view, taking photos, album. |
| `car_hits.gd` | Vehicles knock the local player over. Each client checks only its own player. |
| `player_effects.gd` | Dust, dizzy stars and soft shadow of a player. |
| `net_player.tscn` | Inherits `player.tscn`; adds Photon and a name tag. |
| `game_menu`, `game_hud`, `pause_menu` | Placeholder UI. |

## Placeholders for the team to decide
Controls (F, click/Space, 1-3, Shift), sprint, stamina and stun values (`net_player.tscn`, CarHits node), all times and player counts (`@export`s on the Game node and Session), all UI looks and texts, the album (the last 3 photos are kept, the newest is picked), what a missing photo looks like.

## Networking notes
- Shared Authority: each client owns its player; the Photon master client ("host") owns the crowd and starts rounds. If the host leaves, the new host carries on with the crowd.
- Photon doesn't keep RPCs for players who are still joining, so names are repeated and rooms close while a round runs.
- RPC ids depend on the node path: the game must run as `/root/Game` on every client, or messages are dropped ("unknown ID").
- The menu connects to Photon to show the public rooms, so players in the menu count towards the plan's concurrent users. Public rooms show the host's nickname in the list. Rooms that are full or in a round are left out.
- `player_joined` also fires for yourself.
- Every RPC receiver must call `Fusion.unregister_broadcast_receiver(self)` in `_exit_tree()`, or Photon crashes.
