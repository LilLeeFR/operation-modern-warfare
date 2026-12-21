# Battlefield Map Generation

## Current map catalog

The server selects `workspace:GetAttribute("OMW_SelectedMap")` when it matches a configured map ID; otherwise it loads `UrbanFront`.

| Map ID | Theme | Environment identity |
|---|---|---|
| `UrbanFront` | Urban | Concrete city blocks, roads, multi-storey structures and glass |
| `RedDunes` | Desert | Sand terrain, dunes, watchtower and desert palette |
| `PineRidge` | Forest | Grass terrain, pine tree clusters and field bunkers |
| `Frostline` | Mountain | Rock and snow terrain, elevated outpost and alpine palette |
| `Breakwater` | Coastal | Shoreline water, pier and coastal structures |
| `Ironworks` | Industrial | Storage tanks, pipework, factory stack and metal structures |

## Runtime flow

1. `Bootstrap.server.lua` initializes remotes.
2. `MapService.Initialize()` resolves the configured selection.
3. `TerrainService.Prepare()` clears and prepares Workspace terrain for the theme.
4. `MapBuilder.Build()` creates the active map under `Workspace.OMW_ActiveMap`.
5. The map contains spawn locations, cover, buildings, themed landmarks and friendly/enemy base models.

## Generated building and base structure

Buildings are built from separate wall, floor and roof parts rather than a single solid block. They include an entrance opening, an interior divider, glass panels and destructibility attributes. The current door part is a static destructible object; an interactive door controller is not yet implemented.

Each generated map includes a friendly and an enemy base model with a command building, hangar/garage structure, apron, flag and helipad marker. These are environmental foundations; vehicle spawning and base interactions belong to later roadmap stages.

## Performance and limitations

- Map generation is deterministic for each configured seed.
- Cosmetic tree canopies are non-colliding.
- Generated instances are grouped under one active map folder.
- The builder records a generated descendant count for diagnostics.
- The configured map is generated once during server startup.
- This is procedural blockout geometry, not final art assets. Meshes, detailed interiors, AI navigation validation, and performance profiling in Studio remain future work.
- Studio Play testing is required to confirm the terrain and map render as expected on the user's machine.
