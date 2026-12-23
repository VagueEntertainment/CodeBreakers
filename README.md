# CodeBreakers

Crack the croma locks. Each lock hides a code of coloured pieces, one per column. Every try shows which pieces are in
the right column (on gold) and how many times each piece's colour is in the code. RB1, the locks' guardian, has
opinions.

This is the Godot 4.6 version, built on the [Thicket SDK](https://github.com/RhemaGames/thicket_sdk)
(`addons/thicket_sdk`, a submodule). It looks and plays like the older Qt version, released for Android and as an
Ubuntu snap, which is in [`legacy-qt/`](legacy-qt/) for reference.

## Playing

- **Standard**: 16 locks, more colours and columns as you go.
- **Time attack**: 10 locks, 45 seconds each. Running out costs 400 points and a lock.
- **Random**: locks of any size, for as long as you like.

Give every column a colour, then execute. Columns you get right stay for the next try; the others empty.

| | Keyboard | Controller | Mouse |
|---|---|---|---|
| Column | left/right | d-pad or left stick | click a piece |
| Colour | up/down | d-pad or left stick | left click: the one before, right click: the next |
| Execute, or skip the robot | Enter | A | **execute**, or click the board |

Each column found right scores 10. Opening a lock in fewer tries than it has columns adds 100 for each try to spare, of
twice the columns.

**Single player** goes straight to a challenge. To keep your score, log in on the end screen: **save**, or the pencil
by your name.

**Multiplayer** is for up to four players on one screen, each on their own board with their own robot, racing on the
same locks. A player joins by pressing **A** (or **Start**) on their controller, or **Enter** on the keyboard; **B** or
**Escape** leaves. Each plays as a guest, or logs in with their own Thicket account (username and password) so their
scores and achievements are theirs. Player 1 uses the SDK's `Service`; players 2-4 are added players on the same
connection (`Service.add_player()`), when the server takes several players per connection.

## Thicket features

| Feature | Where |
|---|---|
| Log in and sign up, per player | `components/player_slot.gd`, `components/login_box.gd` |
| Couch co-op: four local players, each with their own account and controller | `main.gd`, `game/pads.gd` |
| High scores (per mode) | `main.gd` (`submit_score`, `request_scores`) |
| Achievements | `main.gd` (`unlock_achievement`, `request_my_achievements`) |
| Shared config: palette and difficulty, set per location from the Manager | `main.gd` (`request_app_settings`), the **Thicket Config** tab |

### Publishing, from Godot

Everything is in the editor's **Thicket SDK** screen, at the top next to 2D and Script:

1. **Network**: check the server and trust it, log in, choose the company, and register the project as a new app
   (`com.vagueentertainment.codebreakers`).
2. **Achievements**: add the ones below, once.
3. **Update Thicket**, in the top bar: exports the game (the *Thicket Arcade* preset), uploads it, and updates the
   store page and settings. It shows what will change first. Press it again after each change.

Rhema Games reviews each build before it's sold or reaches arcades. **Builds** shows how that's going, and its **Try it
on your arcades** puts a build on the company's own arcades without a review.

### Achievements

The keys must match exactly, since the game unlocks each achievement by its key. Adding them takes the company's apps
right.

| Key | Title | Description | Points |
|---|---|---|---|
| `first_lock` | Crack your first croma lock | Open your first croma lock. | 10 |
| `quick_crack` | Crack a lock in two tries or fewer | Open a lock in two tries or fewer. | 25 |
| `story_complete` | Open all 16 croma locks | Open all 16 croma locks in standard mode. | 50 |
| `time_attack_complete` | Beat time attack | Beat every lock in time attack. | 50 |
| `random_ten` | Crack 10 locks in one random game | Open 10 locks in one random game. | 30 |
| `full_crew` | Crack a lock with four players at the screen | Open a lock with four players at the screen. | 20 |

### Shared config

`palette` (seven `#rrggbb` colours) and `difficulty` (`easy`, `normal` or `hard`). Change them on the **Thicket Config**
tab, which keeps them in `thicket_config.dat` with the game's identity and store text.

The default palette is the Qt version's. Set another where some of its colours are hard to tell apart.

## Art

`tools/make_art.py` (Python, Pillow) makes `assets/` from `legacy-qt/`. The look is in `Themes/`.

## Tests

    GODOT=/path/to/godot tests/run.sh
    GODOT=/path/to/godot tests/screens.sh [OUT]    # every screen as a PNG

## Credits

Created by Vague Entertainment, originally in association with System76. Font: Robotica. Sounds from freesound.org:
gameaudio (220166, 220181) and mickleness (269184, CC0).
