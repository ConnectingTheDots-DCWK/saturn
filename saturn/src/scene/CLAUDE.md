# saturn/scene

Planned scene graph and scene management. Nothing here is implemented or built. Root: [root CLAUDE.md](../../../CLAUDE.md).

See also:

- [ecs](../../include/saturn/ecs/CLAUDE.md) (mandatory): a scene would wrap an entity registry; ECS must never depend on scene.
- [core](../../include/saturn/core/CLAUDE.md) (mandatory): the scene system would be an engine system with the lifecycle defined there.

## What is here

- `saturn/src/scene/builtin_components.hpp`: tracked draft of built-in components. No CMake target builds it, and its design is not current.
- No scene header exists under `saturn/include/saturn/`, and no scene source is compiled.

## Boundary

- **Scene code knows nothing about rendering.** Graphics queries a scene for entities; scene must not include graphics headers. Guard: manual.
- **Entity storage is not here.** ECS owns storage; scene only organises entities that ECS stores. Guard: manual.

## Rules (planned, not enforced yet)

- **Ask before writing scene code.** The API, the component set and the serialization format are undecided. Guard: manual.
- **A scene owns its own entity registry.** Scene-local entities are released when the scene unloads. Guard: none yet.
- **Parent-child links are acyclic.** A cycle would make transform propagation loop. Guard: none yet.
- **Entities never reference entities in another scene.** Unloading one scene would dangle the reference. Guard: none yet.
- **Prefab templates are read-only.** Instances carry their own overrides. Guard: none yet.
- **Scenes can stack.** A main scene and overlay scenes would be active together, each with activate and deactivate callbacks. Guard: none yet.

## Traps (planned)

- **Deep hierarchies.** Transform propagation costs time proportional to depth. Keep hierarchies shallow once the cost is measured. Guard: none yet.
- **Synchronous scene save.** A large save blocks the frame. Move serialization off the main thread when it is implemented. Guard: none yet.

## Not here, and why

- Hierarchy kept outside ECS: the planned design expresses hierarchy as ECS components, and a second storage model would split the data.

## Check

```sh
bash tool/check.sh   # builds the engine; nothing in scene/ is built or tested yet
```
