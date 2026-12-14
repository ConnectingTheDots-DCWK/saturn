# saturn/platform

Platform lifecycle, system services and per-target implementations in `saturn/include/saturn/platform/` and `saturn/src/platform/`. Root: [root CLAUDE.md](../../../../CLAUDE.md).

See also:

- [core](../core/CLAUDE.md) (mandatory): `Platform` base type, system service interfaces and the `Application` lifecycle live there.
- [window](../window/CLAUDE.md) (mandatory): platform sources implement the window abstraction, and its rules are owned there.
- [input](../input/CLAUDE.md) (optional): GLFW and AGDK provide input sources.

## What is here

- `saturn/include/saturn/core/platform.hpp`: `Platform` (factory, singleton, lifecycle) and `PlatformContext`.
- `saturn/include/saturn/core/sys_info.hpp`, `sys_console.hpp`, `sys_ui.hpp`: `SystemInfo`, `SystemConsole`, `SystemUI` interfaces.
- `saturn/include/saturn/entry_point.hpp`: `SATURN_ENTRY_POINT` (expands to `WinMain`, `main` or `android_main`).
- `saturn/include/saturn/platform/`: public headers for Win32 (wide strings), GLFW (key mappings) and AGDK (platform, JNI helper, key mappings).
- `saturn/src/platform/Win32/`, `POSIX/`, `Emscripten/`, `AGDK/`, `GLFW/`: one folder per target.

## Boundary

- **This package knows nothing about graphics or ECS.** Graphics takes its surface from window/, so an include of `graphics/` or `ecs/` here is a layering break. Guard: manual.
- **Application logic is not here.** `Application` lives in `saturn/core/`; this package only drives its lifecycle. Guard: manual.
- **Window and input rules are not here.** Platform files implement those interfaces; the rules sit in [window](../window/CLAUDE.md) and [input](../input/CLAUDE.md). Guard: manual.

## Rules

- **Exactly one platform implementation compiles per target.** The choice is a CMake condition in `saturn/CMakeLists.txt`; two implementations break the single factory. Guard: manual, per-target build.
- **Exactly one entry point is defined per binary.** A second `SATURN_ENTRY_POINT` expansion fails at link time. Guard: manual.
- **`Platform` is created only by `Platform::create()`, and only one instance exists.** `Platform::getInstance()` is the global path to system services. Guard: manual.
- **Lifecycle order is `initialize`, then `run`, then `shutdown`.** `run` calls `Application::update()` each frame, and application systems depend on this order. Guard: manual.
- **Each frame, `WindowSystem::update()` runs before input and render.** `Application::update()` in `saturn/src/core/application.cpp` sets the order. Guard: manual.
- **Emscripten runs its loop through `emscripten_set_main_loop_arg`, and `main` never blocks.** The browser event loop requires it. Guard: manual.
- **JNI calls go through `JNIHelper`, which attaches the calling thread on demand.** The engine never detaches a thread: `releaseEnv()` only clears a thread-local pointer. Guard: manual.
- **The platform lifecycle runs on the main thread.** Window and UI calls depend on it. Guard: manual.
- **`SystemConsole` is not thread-safe; the caller synchronizes.** Guard: manual.

## Traps

- **`Platform::create()` has no return on an unrecognised target.** Symptom: undefined behaviour at startup on a target with no `SATURN_PLATFORM_*` macro. Cause: `saturn/src/core/platform.cpp` has no fallback return. Fix: add an explicit error path (not done). Guard: manual.
- **Modal dialogs freeze the frame.** Symptom: hitching or no redraw. Cause: `SystemUI::messageBox` blocks the calling thread. Fix: call it outside the frame loop. Guard: manual.
- **Repeated system queries cost time.** Symptom: slow frames when `SystemInfo` is polled per frame. Cause: CPU topology and GPU queries are expensive. Fix: query once and cache. Guard: manual.
- **Android window update is unimplemented.** Symptom: undefined behaviour on the first Android frame. Cause: detailed in [window](../window/CLAUDE.md). Guard: manual.

## Not here, and why

- Render surface creation: graphics/ owns it; platform supplies native handles through window/.
- macOS and iOS targets: no implementation or CMake branch exists.

## Check

```sh
bash tool/check.sh   # Linux preset only; Win32, AGDK and Emscripten sources need a manual target build
```
