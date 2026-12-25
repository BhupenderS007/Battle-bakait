# Battle Bakait / Siyasi Dangal
Fictional political-satire 3D arcade fighter. One Godot 4.6.3 project for Windows and Android. Ten fighters, 1 v 1 and 2 v 2.

- Open the folder in Godot 4.6.3 and press F5.
- Gameplay numbers and all text live in `data/*.json`. Rules are in `scripts/core/fight_sim.gd`, which knows nothing about drawing.
- Private-room server: `godot --headless --path . -- --server --port=24680 --data-dir=server_data`
- Owner dashboard: `node server/admin.mjs set-password`, then `node server/admin.mjs` and open http://127.0.0.1:8088
- Tests: `godot --headless --path . -s tests/test_core.gd`, the same with `tests/test_ui.gd`, `tests/test_net.sh`, `node tests/test_admin.mjs`, `python3 tests/test_glyphs.py`

See `docs/` for status, tests, controls, assets and build reports.
