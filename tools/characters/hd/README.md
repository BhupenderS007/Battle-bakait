# HD fighters
Human anatomy base (MakeHuman, CC0) fitted to our own character sheets.
- `head.py <0-9>`: photo-fitted head, hair, beard, glasses and the four face textures. `body.py <0-9>`: body, clothes and shoes measured from the turnaround sheet, then the GLB. Run head first.
- `step1` to `step5` built CHAR_04 (Rahul Gandhi) on its own.
- Needs: MakeHuman checkout, face_landmarker.task, isnet.onnx and the masks from `extract_masks.py`. Working folders (`/tmp/h`, `WK` at the top of the scripts) are still fixed paths: change them for your machine.
- Colours and clothes come straight from the sheet. Backs of heads, the underside of clothes and hidden sides are filled in, because no sheet shows them.
- Check with `tools/film.gd` (`mask=1`) and `tools/contrast.py`.
