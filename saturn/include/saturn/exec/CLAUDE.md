# saturn/exec

Multi-threaded task execution for the saturn library: `saturn/include/saturn/exec/` and `saturn/src/exec/`. Root: `../../../../CLAUDE.md`.

See also:
- `pieces/CLAUDE.md` (mandatory): `Result` and the `Task<T>` coroutine type are defined there, not here.
- `saturn/include/saturn/core/CLAUDE.md` (optional): Application may own the ThreadPool lifetime; core/ owns lifecycle.
- `saturn/include/saturn/ecs/CLAUDE.md` (optional): ECS must not depend on exec; callers parallelise `forEach` themselves.

## What is here

| Concept | Location |
|---|---|
| `ThreadPool`, `ThreadWorker`, `WorkerSharingMode` | `thread_pool.hpp`, `src/exec/thread_pool.cpp` |
| `TaskFuture<T>`, `TaskPromise<T>`, `SharedState<T>`, `FutureStatus`, `FutureErrorCode` | `task_future.hpp` |
| Move-only task wrapper used by the queues | `move_only_task.hpp` |

Not implemented: `TaskGraph` and `TaskScheduler`. No header or source exists for either. Do not describe them as available.

## Boundary

- **This module knows nothing about Application, systems or ECS.** Lifecycle lives in `saturn/core/`. ECS parallelism is caller code.
- **Coroutines are not implemented here.** `Task<T>` lives in `pieces/include/pieces/utils/coroutines.hpp`.
- **Threads come from `std::thread` and `std::mutex` only.** The sole platform code is CPU affinity in `src/exec/thread_pool.cpp` (`SetThreadAffinityMask` on Win32, `pthread_setaffinity_np` on POSIX).
- **Rendering does not use the pool automatically.** Callers decide what to submit.
- **Ownership:** the pool owns its ThreadWorkers through `unique_ptr`. A TaskFuture and its TaskPromise share one `SharedState<T>` through `shared_ptr`.

## Rules

- **Worker count is logical cores minus one, floored at `k_minThreads`.** Why: none recorded in code; change only with a benchmark. Guard: manual.
- **Only workers with the `allow_steal` flag are stolen from.** Exclusive workers keep their queue private. Guard: `saturn/tests/unit/thread_pool_test.cpp` (`ThreadPoolTest.WorkStealingOccurs`).
- **`SharedState` spins `k_spinCount` times before blocking on its condition variable.** Spinning avoids a context switch on short waits. Guard: manual.
- **The mutex and condition variable in `SharedState` are cache-line aligned** (`SATURN_CACHE_LINE_SIZE`). Without it, adjacent state false-shares. Guard: manual.
- **A `TaskFuture` is retrieved from its promise exactly once.** `tryRetrieveFuture` is a CAS that enforces this. Guard: manual.
- **A promise is satisfied exactly once.** A second `setValue` or `setException` throws `promise_already_satisfied`. Guard: manual.
- **`cancel()` is idempotent and cooperative.** It sets status by CAS; the task must poll `isCancellationRequested()`. Guard: manual (no test covers cancel).
- **Status moves pending, executing, then ready, error or cancelled, then consumed.** User code branches on status, so these transitions are API. Guard: manual.
- **`get()` rethrows the stored `exception_ptr`.** Guard: `ThreadPoolTest.ExceptionInTask`.
- **`enqueueToGlobal` and `enqueueToWorker` return `std::nullopt` once the pool is shut down.** Guard: `ThreadPoolTest.TaskAfterShutdown`.
- **The first constructed ThreadPool is the global instance** returned by `ThreadPool::getInstance()`. A later instance is not registered globally. Guard: manual.

## Traps

- **Worker count exceeds cores on small machines.** Symptom: more workers than logical cores on hosts with fewer than six. Cause: `k_minThreads` floor in `src/exec/thread_pool.cpp`. Fix: decide the intended policy; the code and this file both contradict "one per core". Guard: manual.
- **`get()` on a cancelled future.** Symptom: `FutureException` with `broken_promise`. Cause: cancelled status maps to that code. Fix: check status before `get()`. Guard: manual.
- **Unchecked enqueue result.** Symptom: dereferencing a nullopt after shutdown. Fix: check the optional. Guard: `ThreadPoolTest.TaskAfterShutdown`.
- **Promise destroyed unsatisfied.** Symptom: `get()` throws `broken_promise`. Fix: always satisfy or cancel. Guard: manual.
- **`wait()` with no path to satisfaction.** Symptom: blocks forever. Fix: use `wait_for` with a timeout. Guard: manual.
- **Blocking on child futures inside a task.** Symptom: deadlock once every worker blocks. Cause: no continuation API exists. Fix: restructure so tasks do not wait on tasks. Guard: manual.
- **Tiny tasks.** Symptom: submission overhead dominates. Fix: batch work or run inline. Guard: manual. No exec benchmark exists in `saturn/bench/`.
- **Contended global queue.** Symptom: lock contention when many threads submit. Fix: prefer worker-local submission. Guard: manual.

## Not here, and why

- `std::future`: no cancellation support, which is why `TaskFuture` exists.
- Continuations (`.then`): not implemented. Do not assume they exist.
- Parallel ECS iteration: ECS must stay independent of exec.

## Check

```sh
bash tool/check.sh                          # configure, build and run unit tests (linux-debug)
PRESET=clang-sanitizers bash tool/check.sh  # same suite under the sanitizer preset
```

Exec's only test file is `saturn/tests/unit/thread_pool_test.cpp`. Changes to `SharedState` or cancellation need a ThreadSanitizer run and a benchmark, which are manual.
