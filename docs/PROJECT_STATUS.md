# Project status
Implemented = code exists. Tested = an automated test or a recorded run passed. Verified = checked in the exported build.

| Area | Status |
|---|---|
| Roster of 10, exact IDs and names | Tested |
| Rigged 3D models (17 bones, 4 expressions each) | Verified in Windows build |
| Combat, 20 superpowers, computer opponents | Tested |
| 1 v 1 and 2 v 2, two per team at most | Tested in menus, match rules, server and admin |
| Local two players on one keyboard or controllers | Implemented. Keyboard input tested, physical controller not |
| Menus, settings, key changes, pause, rematch | Tested |
| Victory scene (walk, chair, petals, chant, result) | Tested |
| Seven arenas with animated crowd | Tested by rendering |
| Motion: 104 clips per fighter, own stance and strikes each, body recoil on hits | Tested by rendering. Faces are fixed to the head bone and cannot stretch |
| Private rooms, reconnect, host leaving | Tested with separate processes on one machine. Not tested over the internet |
| Encrypted (DTLS) server connection | Implemented, not tested. Needs a real certificate |
| Owner dashboard | Tested as a local prototype. Not a hosted production service |
| Windows EXE | Exported. Ran under Wine with one workaround. Not tested on real Windows |
| Android APK | Exported, signature and manifest checked. Not tested on a device |
| 1080p60 and 30 to 60 FPS targets | Not measured. No GPU was available |
| Voices | Placeholder: generic computer voices, not the real people |
| iOS | Not started. Shared project keeps it possible |

## Known limits
- Models are generated from the design sheets. Motion aims at the feel of Tekken 3 and 5; it is not studio motion capture made for these bodies, so hands and feet can still pass through clothes. Hands are simple fists, and long clothes bend with the legs and have no cloth simulation.
- Each admin change reaches online players. Offline matches use the numbers shipped with the game.
- In the admin server, one owner account exists. Room codes and rate limits lower the risk of abuse. They do not make it impossible.

## Realistic cast and contrast pass (25 Dec 2026)
- DONE: all ten fighters now use the realistic pipeline (sheet-fitted heads, sheet clothes, relief textures). Rahul Gandhi keeps the leather-jacket design instead of the sheet's white shirt.
- DONE: fighters have their own lights; scenery is darker and greyer; white cloth keeps its folds; knock-out camera turns side-on; fists stay outside broad bodies.
- TESTED here: core 759, UI 68, admin 35, network, glyphs, 360-match balance. Desktop (Vulkan) and mobile (OpenGL) renderers were both viewed on a software renderer.
- NOT TESTED: frame rate on a real graphics card, any phone. The APK and EXE in the release folder were not rebuilt and still hold the old look.
- KNOWN: saris repeat their border along the sides; dark blue suits are the weakest contrast (rooftop); arena thumbnails show the older, brighter arenas; likeness is photo-fitted, not sculpted by an artist.
