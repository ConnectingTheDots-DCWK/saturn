# saturn/window

Cross-platform window abstraction and its GLFW and AGDK implementations, in `saturn/include/saturn/window/` and `saturn/src/window/`. Root: [root CLAUDE.md](../../../../CLAUDE.md).

See also:

- [platform](../platform/CLAUDE.md) (mandatory): target selection and the `Application` lifecycle that calls `WindowSystem::update()`.
- [graphics](../graphics/CLAUDE.md) (mandatory): creates render contexts and surfaces for windows.
- [input](../input/CLAUDE.md) (optional): consumes window focus events.

## What is here

- `saturn/include/saturn/window/window.hpp`: `Window`, `WindowProperties`, cursor types and modes.
- `saturn/include/saturn/window/window_system.hpp`: `WindowSystem` (engine system, factory, named windows).
- `saturn/include/saturn/window/callbacks.def`: window callback list, expanded through `DEFINE_CALLBACK`.
- `saturn/src/window/window.cpp`, `window_system.cpp`: shared logic.
- `saturn/src/platform/GLFW/glfw_window.cpp`, `glfw_window_system.cpp`: desktop and web windows.
- `saturn/src/platform/AGDK/agdk_window.cpp`, `agdk_window_system.cpp`: Android windows.

## Boundary

- **Window knows nothing about rendering or input.** No header under `saturn/include/saturn/window/` includes graphics or input headers. Guard: manual.
- **Native handles stay behind the Pimpl.** `GLFWwindow*` and `ANativeWindow*` never leave the implementation. Guard: manual.

## Rules

- **`WindowSystem::update()` runs first in each frame.** `Application::update()` calls it before input and render, so events are processed before the frame reads state. Guard: manual.
- **Window IDs are unique string keys.** `createWindow` with an existing ID returns the existing window and logs a warning; it never replaces a window. Guard: manual.
- **One `WindowSystem` exists per process.** Its constructor asserts that `g_instance` is null, in debug builds only. Obtain it through `WindowSystem::create()`. Guard: manual.
- **`destroyWindow()` shuts the window down and erases it.** Anything holding its `Window*`, such as a render context, must be released first. Guard: manual.
- **Multi-window is a GLFW feature.** The AGDK window system implements only initialize, shutdown and update. Guard: manual.
- **`WindowSystem` and `Window` are main-thread only and not thread-safe.** GLFW and the Android UI thread both require it. Guard: manual.

## Traps

- **Android `WindowSystem::update()` has no return.** Symptom: undefined behaviour on the first Android frame. Cause: `saturn/src/platform/AGDK/agdk_window_system.cpp` defines `update()` with an empty body for a `RefResult` return type. Fix: return the OK result as the other systems do (not done). Guard: manual.
- **Destroying a window that a render context still uses.** Symptom: use-after-free through the `Window*`. Cause: the render context holds a raw pointer. Fix: destroy the render context first. Guard: manual.
- **Resize bursts stall the frame.** Symptom: hitches while dragging a window edge. Cause: each size change rebuilds the swapchain in graphics/. Fix: debounce in the callback and defer work to `update()`. Guard: manual.
- **Cursor clipping differs per target.** Symptom: clipping may do nothing on non-Windows targets. Cause: clipping is implemented per backend. Fix: check the backend before relying on it. Guard: manual.

## Not here, and why

- Input handling beyond focus: input/ owns it, and window must not depend on input.
- Render surface creation: graphics/ owns it; window supplies only the native handle.

## Check

```sh
bash tool/check.sh   # Linux build; no unit tests cover window/ yet
```
