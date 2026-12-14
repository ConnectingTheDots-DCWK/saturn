# saturn/ecs

Archetype-based, type-erased, header-only ECS under `saturn/include/saturn/ecs/`; the package has no source directory. Root: `../../../../CLAUDE.md`.

See also:
- `../../../../pieces/CLAUDE.md` (mandatory for BitSet changes): `ComponentSignature` is `pieces::BitSet`.
- `../../../src/scene/CLAUDE.md` (optional): scene/ may depend on ECS; ECS must not depend on scene/.
- `../exec/CLAUDE.md` (optional): callers parallelize `forEach` with exec's thread pool.
- `modification-rules.md` (mandatory before editing): safe, coordinated and frozen changes.
- `component-construction.md` (optional): constructor-argument examples.

## What is here

- `entity_registry.hpp`: `EntityRegistry`, the facade for create, destroy, add and remove components (archetype migration), `viewSubset`, `getComponentsForEntity`, `isEntityValid`.
- `entity_view.hpp`: `EntityView<Ts...>`, a non-owning list of archetypes with `forEach`.
- `entity.hpp`: `EntityID`, `EntityGen` (both `uint32_t`), `EntityMeta {id, gen}`.
- `entity_allocation_helper.hpp`: ID and generation allocation. The generation increments when an ID is freed.
- `component.hpp`: `Component` concept, `ComponentID` (`size_t`), `ComponentSignature` (`pieces::BitSet`), `ComponentMeta`.
- `component_registry.hpp`: `ComponentRegistry::registerComponent<T>()`.
- `component_utils.hpp`: helpers that compute row layout from registered component metadata.
- `archetype.hpp`: `Archetype`, one row table per signature, with `remove` and `removeBulk`.
- `typeless_sparse_set.hpp`: `TypelessSparseSet`, an ECS-local paged sparse set that stores component bytes by stride. It does not wrap `pieces::SparseSet`.
- `typeless_vector.hpp`: `TypelessVector`, a dense type-erased vector.

Tests: `saturn/tests/unit/ecs_test.cpp` (suite `ECSTest`), `typeless_sparse_set_test.cpp` (suite `TypelessSparseSetMixedTest`), `typeless_vector_test.cpp` (suite `TypelessVectorTest`). Bench: `saturn/bench/ecs_bench.cpp`.

## Boundary

- **ECS knows nothing about core, exec or scene.** It is the lowest saturn layer. Guard: manual.
- **ECS does not define components or systems.** Components are user POD types; systems are user code or scene/. Guard: manual.
- **ECS has no serialization and no threading.** Callers serialize access and parallelize iteration. Guard: manual.
- **ECS depends only on pieces and the STL.** Guard: manual.

## Rules

- **Components satisfy the `Component` concept.** They must be trivially copyable and destructible, standard layout, and not pointer, reference, const or volatile. Storage copies bytes with memcpy and never runs constructors or destructors. Guard: concept at `saturn/include/saturn/ecs/component.hpp:24`.
- **Archetype rows are `[EntityMeta | C1 | ... | Cn]`, with EntityMeta at offset 0.** Migration copies metadata first (archetype.hpp:131-132). Guard: `ECSTest.MigrationPreservesEntityIDAndGeneration`.
- **Each component signature maps to exactly one archetype.** The registry keys archetypes by signature (entity_registry.hpp:39). Guard: `ECSTest.DifferentArchetypesForDifferentSignatures`.
- **Freeing an ID increments its generation, so a {id, gen} pair is never reused.** Guard: manual.
- **EntityRegistry is not templated on component types.** Runtime registration lets plugins and scripts add components. Guard: manual.
- **Component IDs are stable for the registry lifetime.** Guard: manual.
- **Insert, remove and get are O(1) through the sparse set.** Guard: manual; measure with `saturn/bench/ecs_bench.cpp`.
- **remove() swaps the last entity into the hole, so iteration order changes.** Guard: manual.
- **Registration and archetype mutation are not thread-safe.** Register components during initialization. Guard: manual.
- **EntityID and EntityGen are `uint32_t`.** Changing either changes the row layout and ABI. Guard: manual.
- **Constructor arguments are one `std::tuple` per component type.** The tuple count must match the type list, enforced by a `requires` clause. Guard: `ECSTest.CreateEntityWithConstructorArgs`.

## Traps

- **Structural change during forEach.** Symptom: skipped or duplicated entities, or a crash. Cause: destroy, add or remove triggers swap-and-pop or migration mid-iteration, which the contract makes undefined. Fix: collect EntityIDs and mutate after the loop. Guard: manual.
- **EntityView after a structural change.** Symptom: dangling use. Cause: EntityView holds `Archetype*` pointers. Fix: call `viewSubset` again after any add, remove or destroy. Guard: manual.
- **Stale EntityMeta.** Symptom: an operation on a destroyed entity. Cause: {id, gen} no longer matches the allocator. Fix: call `isEntityValid()` before use. Guard: `ECSTest.DestroyInvalidEntityDoesNotCrash`.
- **Raw pointers as components.** Symptom: dangling pointers after migration. Cause: components are memcpy'd on every archetype move. Fix: store EntityIDs. Guard: manual.
- **Frequent add or remove.** Symptom: frame-time spikes. Cause: each change migrates all components of the entity. Fix: batch with bulk operations. Guard: manual; `saturn/bench/ecs_bench.cpp`.
- **viewSubset with many types.** Cost: a search over all archetypes per call. Fix: query once per frame, not per entity. Guard: manual.

## Not here, and why

- Non-trivial components: break memcpy-based type erasure.
- Order-preserving remove: O(n). Swap-and-pop keeps it O(1).
- Templating EntityRegistry on component types: removes runtime registration.
- Entity tags, serialization and parallel `forEach`: not implemented. Do not document them as present.

## Check

```sh
bash tool/check.sh
./out/build/debug/saturn/tests/saturn_tests --gtest_filter='ECSTest*:TypelessVectorTest*:TypelessSparseSetMixedTest*'
```

The binary path assumes the `linux-debug` preset.
