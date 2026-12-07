# CodeBreakers

Crack the croma locks. Each lock hides a code of coloured pieces, one per column. Every try shows which pieces are in
the right column (framed gold) and how many times each piece's colour is in the code. RB1, the locks' guardian, has
opinions.

This is the Godot 4.6 version, built on the [Thicket SDK](https://github.com/RhemaGames/thicket_sdk)
(`addons/thicket_sdk`, a submodule). The older Qt version, released for Android and as an Ubuntu snap, is in
[`legacy-qt/`](legacy-qt/) for reference.

## Playing

- **Story**: 16 locks, more colours and columns as you go.
- **Time attack**: 10 locks, 45 seconds each. Running out costs 400 points and a lock.
- **Random**: locks of any size, for as long as you like.

Up to four players share the screen, each on their own board, racing on the same locks. A player joins by pressing
**A** (or **Start**) on their controller, or **Enter** on the keyboard; **B** or **Escape** leaves. Move between columns
with left/right, change a piece's colour with up/down, and try the code with A or Enter. The mouse works too: click a
piece to change it, then **Try**.

Each player plays as a guest, or logs in with their own Thicket account (username and password) so their scores and
achievements are theirs. Player 1 uses the SDK's `Service`; players 2-4 are added players on the same connection
(`Service.add_player()`), when the server takes several players per connection.

## Thicket features

| Feature | Where |
|---|---|
| Log in and sign up, per player | `components/player_slot.gd` |
| Couch co-op: four local players, each with their own account and controller | `main.gd`, `game/pads.gd` |
| High scores (per mode) | `main.gd` (`submit_score`, `request_scores`) |
| Achievements | `main.gd` (`unlock_achievement`, `request_my_achievements`) |
| Shared config: palette and difficulty, set per location from the Manager | `main.gd` (`request_app_settings`), `tools/make_config.gd` |

### Achievements

Declare these for the game (the Dashboard's developer pages, or `Service.set_achievement`) with these keys:

| Key | Title |
|---|---|
| `first_lock` | Crack your first croma lock |
| `quick_crack` | Crack a lock in two tries or fewer |
| `story_complete` | Open all 16 croma locks |
| `time_attack_complete` | Beat time attack |
| `random_ten` | Crack 10 locks in one random game |
| `full_crew` | Crack a lock with four players at the screen |

### Shared config

`palette` (seven `#rrggbb` colours) and `difficulty` (`easy`, `normal` or `hard`). `tools/make_config.gd` writes them,
with the game's identity, into `thicket_config.dat`:

    godot --headless --path . -s tools/make_config.gd

## Tests

    GODOT=/path/to/godot tests/run.sh

## Credits

Created by Vague Entertainment, originally in association with System76. Font: Robotica. Sounds from freesound.org
(gameaudio).
