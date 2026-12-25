# Engine libraries: what is used and why

| Library | Status | Reason |
|---|---|---|
| Jolt Physics | **Used** (built into Godot 4.6, switched on in `project.godot`) | Knock-out falls (`scripts/view/ragdoll.gd`), floor debris (`fx.gd crack`). Looks only; match rules never read it, so online play is unaffected. |
| FastNoiseLite | **Used** (built in) | Irregular shapes of the broken floor pieces. |
| meshoptimizer | **Used** (built in) | Automatic lighter versions of the fighter models on import. |
| Material Maker | Tried (v1.6), not used | Three sample materials exported; flatter than the scanned textures already in the arenas. |
| Effekseer | Not added | The prebuilt plugin could not be downloaded in the build environment (403); a source build needs Windows and Android toolchains. |
| Recast Navigation | Not used (Godot includes it) | Fighters move in a small open ring; there are no paths to find. |
| Terrain3D, Voxel Tools | Not used | For large landscapes and diggable worlds. |
| ozz-animation, raylib | Not used | They replace parts of an engine; Godot already does this work. |
