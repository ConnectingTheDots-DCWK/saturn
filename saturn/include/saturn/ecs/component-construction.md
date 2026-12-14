# saturn/ecs component construction

Shard of `saturn/include/saturn/ecs/CLAUDE.md`. Read when changing how components are constructed or passed arguments.

## Rules

- Components are default-initialized when no arguments are given. Their values are indeterminate.
- Constructor arguments are passed as one `std::make_tuple(...)` per component type, in type-list order.
- Bulk creation (`createEntityBulk`) uses one shared argument set for all entities. This favours performance over flexibility.
- The registry constructs components with placement new, then memcpy's them into type-erased storage. Type-erased storage never invokes constructors.
- Existing calls without arguments keep working.

Guard: `ECSTest.CreateEntityWithConstructorArgs`, `ECSTest.CreateEntityBulkWithSharedArgs`, `ECSTest.AddComponentsWithArgs`.

## Examples (illustrative)

Create one entity with constructor arguments:

```cpp
auto entity = registry->createEntity<Position, Velocity>(
    std::make_tuple(10.0f, 20.0f, 30.0f),  // Position(x, y, z)
    std::make_tuple(1.0f, 2.0f, 3.0f)      // Velocity(dx, dy, dz)
);
```

Create 100 entities that share one Position value:

```cpp
auto entities = registry->createEntityBulk<Position>(100,
    std::make_tuple(0.0f, 0.0f, 0.0f)
);
```

Add a component during archetype migration, keeping existing components:

```cpp
registry->addComponents<Velocity>(entityID,
    std::make_tuple(5.0f, 10.0f, 15.0f)
);
```
