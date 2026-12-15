# pieces

Header-only utility library under `pieces/include/pieces/`, with no saturn dependency. Root: `../CLAUDE.md`.

See also:
- `../saturn/include/saturn/ecs/CLAUDE.md` (mandatory for BitSet changes): `ComponentSignature` is `pieces::BitSet`.
- `../saturn/include/saturn/core/CLAUDE.md` (optional): lifecycle methods return `pieces::RefResult`.

## What is here

Paths are relative to `pieces/include/pieces/`.

| Path | Contents |
|---|---|
| `core/result.hpp` | `Result<T, E>`, `RefResult<T, E>`; `andThen`, `orElse`, `isOk`, `isErr`, `unwrap` |
| `core/templates.hpp` | `NonCopyable`, `NonMovable` CRTP bases |
| `containers/sparse_set.hpp` | `SparseSet<K, T, PageSize, AggressiveReclaim>` |
| `containers/bitset.hpp` | `BitSet`, dynamic size |
| `containers/circular_buffer.hpp` | `CircularBuffer<T, Size>`, fixed size, overwrites oldest |
| `containers/constexpr_map.hpp` | `ConstexprMap`, compile-time associative array |
| `containers/spmc_snapshot_buffer.hpp` | `SPMCSnapshotBuffer<T>` and its registry |
| `memory/pool_allocator.hpp` | `PoolAllocator<T, Policy>`, slot state in a `BitSet` |
| `memory/contiguous_allocator.hpp` | `ContiguousAllocator<T>`; linear, stack and circular policies |
| `memory/freelist_allocator.hpp` | free-list allocator |
| `memory/base_allocator.hpp`, `memory/proxy_allocator.hpp` | allocator interface and wrapper |
| `utils/coroutines.hpp` | `Task<T>`, promise types, lambda awaitable |
| `utils/string.hpp` | UTF-8 conversion helpers (utf8cpp) |
| `utils/enum_flags.hpp` | bitwise operators for enum classes |
| `intrinsics/simd.hpp` | SSE, AVX and NEON wrappers, selected by macro |
| `internal/error_codes.hpp` | internal; users must not include it directly |

Tests: `pieces/tests/unit/` (allocators, bitset, coroutines, result, sparse_set, spmc_snapshot_buffer). Bench: `pieces/bench/sparse_vs_map_bench.cpp`.

## Boundary

- **pieces knows nothing about saturn.** No saturn headers or types; saturn-specific code belongs in `saturn/`. Guard: manual (include scan).
- **pieces stays header-only.** Saturn links it as an interface target, so `.cpp` files here break the build model. Guard: manual.
- **utf8cpp is the only third-party dependency.** Keeps the zero-dependency promise. New dependencies are rejected by default. Guard: manual.
- **pieces compiles on MSVC, GCC, Clang (Linux, Android, Emscripten).** Platform-specific code belongs in saturn. Guard: manual.

## Rules

- **Result<T, E> keeps its discriminant in step with the active union member.** Every accessor and monadic operation depends on it. Guard: `pieces/tests/unit/result_test.cpp`.
- **Unchecked Result access throws.** `value()` on Err and `error()` on Ok throw `std::runtime_error` (result.hpp:127, 135). Check `isOk()` or `isErr()` first. Guard: manual.
- **SparseSet keys are unsigned integral, and PageSize is positive.** Compile-time `requires` clause in sparse_set.hpp:32. Guard: `pieces/tests/unit/sparse_set_test.cpp`.
- **PoolAllocator supports only trivially destructible T.** Destructors never run, which the performance design depends on. No `static_assert` enforces this today. Guard: manual (@note in pool_allocator.hpp).
- **Allocators never construct or destruct user objects.** Callers must deallocate every slot before the allocator is destroyed, or slots leak. Guard: manual.
- **No container here is lock-free by contract today.** CircularBuffer has no synchronization. SPMCSnapshotBuffer locks a mutex on publish and snapshot reads, which contradicts its header comment. Guard: manual.
- **Result, allocators and coroutines are thread-compatible, not thread-safe.** Callers synchronize. Guard: manual.

## Modification rules

**Safe:** new containers and allocators that follow existing templates; new Result operations; string helpers; SIMD coverage. Guard: the matching file under `pieces/tests/unit/`.

**Coordinate first:** the `Result<T, E>` API (grep saturn/ before changing it); `SparseSet` interface and semantics (saturn/ecs depends on its ordering); `Task<T>` (saturn/exec depends on it).

**Almost never change:** `Result` core API (`isOk`, `isErr`, `value`, `error`); SparseSet O(1) insert and erase; the PoolAllocator trivial-destruction constraint; the header-only layout.

## Traps

- **SparseSet erase reorders dense storage.** Symptom: an element's dense index changes after another key is erased. Cause: swap-and-pop (sparse_set.hpp:155-169). Fix: never cache dense indices across erase. Guard: `pieces/tests/unit/sparse_set_test.cpp`.
- **Sparse key ranges cost memory.** Symptom: high memory use for keys such as {0, 1000000}. Cause: memory is paged per touched key range. Fix: keep keys dense, or set `AggressiveReclaim`. Guard: manual.
- **CircularBuffer overwrites silently.** Symptom: the oldest element disappears with no error. Cause: `push()` on a full buffer reuses the oldest slot. Fix: check size before push, or size the buffer for the burst. Guard: manual (no CircularBuffer test exists).
- **SPMCSnapshotBuffer blocks.** Symptom: publish and snapshot reads wait on a mutex, despite the lock-free claim in its header. Cause: `m_snapshotMutex` guards the snapshot pointer. Fix: open question for the owner; do not rely on lock-freedom. Guard: manual.
- **Task<T> frames use the default allocator.** Symptom: one heap allocation per coroutine call. Fix: measure before changing it. Guard: manual.

## Not here, and why

- Saturn types (ECS, rendering, platform, input): break standalone reuse of pieces; they belong in `saturn/`.
- `.cpp` implementations: break the header-only model.
- New third-party dependencies: rejected by default; each needs a case-by-case justification.

## Check

```sh
bash tool/check.sh
./out/build/debug/pieces/tests/pieces_tests --gtest_filter='SparseSetTest*:ResultTest*'
```

The binary path assumes the `linux-debug` preset.
