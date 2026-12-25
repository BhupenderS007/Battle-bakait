# Test report
Machine: 4-core Linux container, no GPU (software rendering).

| Suite | Result | Covers |
|---|---|---|
| `tests/test_core.gd` | 759 checks, 0 failures | Roster, 20 powers, blocking, combo cap, round rules, snapshots, 60 full matches |
| `tests/test_ui.gd` | 68 checks, 0 failures | Real buttons on every screen, key changes, touch, pause, victory scene, rematch, fit at 16:9, 20:9 and 4:3 |
| `tests/test_net.sh` | 33 checks, 0 failures | Real server and five separate client processes: full 2 v 2 match, wrong code, full room, full team, reconnect, host leaving, malformed messages |
| `tests/test_admin.mjs` | 35 checks, 0 failures | Sign-in, sessions, CSRF, validation, rate limit, audit log |
| `tests/test_glyphs.py` | 4,820 characters, 0 missing | All text is covered by the bundled fonts |

Balance, 360 computer matches: win rates 43 to 56 percent, left side 181 and right side 179, average match 66 seconds.

Load in a 2 v 2 match: about 140 draw calls, 320,000 triangles and 134 MB video memory at 720p in the rally arena. The new arenas are heavier than the old ones, so phones need checking; the light graphics setting halves the crowd and turns shadows off.

Found by testing and fixed: a player who left kept the seat for 45 seconds; symbols missing from the fonts showed as boxes in the Windows build; one power could pass through a held block.

Not tested: real Windows PC, any Android device, GTX 1660 Super frame rate, physical controller, play over the internet, DTLS, listening to the audio mix.
