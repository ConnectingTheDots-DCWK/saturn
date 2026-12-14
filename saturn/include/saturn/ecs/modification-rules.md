# saturn/ecs modification rules

Shard of `saturn/include/saturn/ecs/CLAUDE.md`. Read before editing files under `saturn/include/saturn/ecs/`.

## Safe to change

- Add query methods (for example `viewExcluding<Ts...>()`).
- Change the TypelessSparseSet allocation strategy, keeping O(1) insert, remove and get.
- Add EntityView filtering predicates.
- Extend ComponentMeta with extra fields.

Guard for all of these: `ECSTest*` and `TypelessSparseSetMixedTest*` pass, and `saturn/bench/ecs_bench.cpp` shows no regression.

## Requires coordination

- **Component concept:** changing it affects every user component. Recompile and check all component types.
- **Archetype row layout:** breaks existing forEach iteration. Re-run `ECSTest*` and `saturn/bench/ecs_bench.cpp`.
- **ComponentSignature (`pieces::BitSet`):** changing the type invalidates archetype keying. Coordinate with `pieces/CLAUDE.md`.
- **EntityMeta structure:** affects any future serialization and the row layout.

## Almost never change

- **Component concept (trivially copyable and destructible):** removing it breaks the type-erasure model.
- **Row layout `[EntityMeta | Components...]`:** the order is load-bearing.
- **Swap-and-pop removal:** stable deletion makes remove O(n).
- **EntityID = uint32_t, EntityGen = uint32_t:** changing sizes changes ABI.
- **O(1) insert and remove:** switching away from the sparse set breaks the performance contract.

## Conservative approach

- Changing semantics of swap-and-pop can break user code that assumes destruction during iteration works.
- Removing type-unawareness breaks runtime component registration, which plugins and scripting rely on.
