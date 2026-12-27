# Pine Forest

Poly Haven released [Pine Forest](https://polyhaven.com/collections/pine_forest) under [CC0](https://polyhaven.com/license). The original pine_forest.zip is available from the collection page. The converted assets here are sufficient to run the game.

The default scene is scenes/map/park.tscn. It starts at Camera1 in the Blender scene, converted to Godot coordinates. Use WASD, mouse, Shift and Space or drag on the left and right halves of a touch screen. The previous campaign remains in scenes/main.tscn.

The terrain uses the evaluated terrain_main geometry at its original elevation. UV channels carry path and river masks. The water and four Montaigle sections are simplified from the original scene. The water uses a static Godot material. placements.txt contains category, X, Y, Z, height in metres for trees or scale for cover, and yaw in radians. Runtime meshes use optimized Poly Haven assets. Small debris and moss scatter, Blender volumetrics and high resolution render models are omitted.
