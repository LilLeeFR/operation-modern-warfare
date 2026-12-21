# Maps and environments

The map pipeline is server-generated through `MapService` and `MapBuilder`.
Set the Workspace attribute `OMW_SelectedMap` to one of the MapConfig keys before
the server initializes to select a map. The default is `UrbanFront`.

Available map themes: UrbanFront, RedDunes, PineRidge, Frostline, Breakwater,
and Ironworks. The initial environment generator provides a shared battlefield
layout, terrain palette, roads, cover, landmark structures, and theme-specific
features. Buildings are currently blockout-quality structures with window and
doorway details; fully traversable room interiors, authored meshes, terrain
sculpting, and destruction behavior are future work and must not be considered
complete from these generated blockouts.

The generator deliberately uses anchored, low-part-count geometry and deterministic
seeds. Studio visual inspection and profiling are required before production use.
