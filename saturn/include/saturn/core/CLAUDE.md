# saturn/core

Application lifecycle, engine system ownership, platform services and the entry point, under `saturn/include/saturn/core/` and `saturn/src/core/`, plus `saturn/include/saturn/entry_point.hpp`. Root: `../../../../CLAUDE.md`.

See also:
- `../platform/CLAUDE.md` (mandatory for `Platform` changes): every backend implements the `Platform` interface.
- `../window/CLAUDE.md` (optional): Application owns the WindowSystem.
- `../input/CLAUDE.md` (optional): Application owns the InputSystem.
- `../graphics/CLAUDE.md` (optional): Application owns the RenderSystem.

## What is here

- `application.hpp`, `src/core/application.cpp`: `Application` base class, `Impl` pimpl, lifecycle.
- `system.hpp`: `System`, `EngineSystem`, `ClientSystem`, `SystemState`, `EngineSystemType`.
- `platform.hpp`, `src/core/platform.cpp`: `Platform` interface and `Platform::create`.
- `sys_console.hpp`, `sys_ui.hpp`, `sys_info.hpp`: platform services.
- `timer.hpp`, `cmd_line_parser.hpp`: timing and the command-line parser singleton.
- `saturn/include/saturn/entry_point.hpp`: `SATURN_ENTRY_POINT` and `runApp`.
- `saturn/include/saturn/tools/logger.hpp`, `tracer.hpp`: singletons that `runApp` initializes.

## Boundary

- **core owns the engine system objects, not their behaviour.** Window, input and graphics logic lives in their packages. Guard: manual.
- **No event bus exists in the tree.** Do not reference or assume EventBus, EventEmitter or EventReceiver. Guard: manual.
- **ecs/ must not include core/.** Today it does not. Guard: manual.
- **exec/ currently includes core/.** `saturn/include/saturn/exec/thread_pool.hpp:9` includes `saturn/core/sys_info.hpp`. No rule is stated until the owner decides whether it is allowed.

## Rules

- **The lifecycle is a state machine: uninitialized -> initialized -> resumed <-> paused -> shutdown.** `initialize()` runs only from uninitialized, `resume()` from initialized or paused, `pause()` only from resumed, and `shutdown()` from any state except shutdown (application.cpp:56-195). Guard: manual; no core test exists.
- **initialize() and update() return `RefResult<Application, std::string>` and never throw.** pause(), resume() and shutdown() return void. Errors travel as values. Guard: manual.
- **Application is non-copyable and non-movable.** Copy and move are deleted (application.hpp:71-74); state stays behind `Impl`. Guard: compile error at application.hpp:71-74.
- **SATURN_ENTRY_POINT appears exactly once per executable.** It defines `WinMain` on Windows and `main` on Linux, macOS and Emscripten. On Android the macro is disabled and `android_main` is used (entry_point.hpp:14, 120, 284). Guard: manual (duplicate definitions fail to link).
- **Singletons start in the order CommandLineParser, Logger, Tracer, and shut down in reverse.** Order is enforced by `runApp` (entry_point.hpp:25, 43, 49, 71-73). Guard: manual.
- **Engine systems start in the order window, input, render, and stop in reverse.** Input registers the main window, and render creates its context from it (application.cpp:61-81, 191-193). Guard: manual.
- **Platform is created with `Platform::create(Application*)`, which returns `std::unique_ptr<Platform>`.** Its `initialize()` and `run()` return `RefResult` and are chained by the entry point. Guard: manual.

## Traps

- **update() is a silent no-op when not resumed.** Symptom: no frame work and no error. Cause: the state check returns `OkRef` early (application.cpp:106-109). Fix: check `isResumed()` before the loop. Guard: manual.
- **Logging before Logger::initialize().** Symptom: null dereference. Cause: logging macros call `Logger::getInstance()->log(...)` with no null check (logger.hpp:262-282). Fix: initialize logging before the first log call. Guard: manual.
- **Second SATURN_ENTRY_POINT.** Symptom: duplicate-symbol link error. Fix: one per executable. Guard: manual.

## Not here, and why

- Movable Application: breaks the ownership model of `Impl`.
- Exceptions across lifecycle methods: lifecycle errors are `RefResult` values.
- Scene system wiring: `EngineSystemType::scene` exists, but Application does not create a scene system.

## Modification rules

**Safe:** new `EngineSystemType` entries; new query methods on `System`; new singleton services that follow the Logger and Tracer pattern; clearer error messages in `RefResult` returns.

**Coordinate first:** the lifecycle or `System` interface (every engine system implements it); `SATURN_ENTRY_POINT` (testbed and platform builds depend on its expansion); the `Platform` interface (all backends under `saturn/src/platform/` must change together).

**Almost never change:** the state machine (add states only, and update every transition); the `initialize`, `update`, `pause`, `resume`, `shutdown` contract; singleton initialization order.

## Check

```sh
bash tool/check.sh
```

No core unit tests exist yet. Add state-transition tests under `saturn/tests/unit/` before changing the state machine.
