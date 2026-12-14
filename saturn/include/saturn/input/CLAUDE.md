# saturn/input

Three-layer input system (sources, per-window contexts, named actions): `saturn/include/saturn/input/` and `saturn/src/input/`. Root: `../../../../CLAUDE.md`.

See also:
- `saturn/include/saturn/window/CLAUDE.md` (mandatory): window/ pumps the platform event queue; input reads state after that poll.
- `saturn/include/saturn/core/CLAUDE.md` (mandatory): InputSystem is an EngineSystem driven by `Application::update()`.
- `saturn/include/saturn/platform/CLAUDE.md` (optional): platform input backends (GLFW, Win32, AGDK).
- `saturn/include/saturn/graphics/CLAUDE.md` (optional): input and rendering do not depend on each other.

## What is here

| Concept | Location |
|---|---|
| `InputSystem`: EngineSystem, singleton, one context per window | `input_system.hpp`, `src/input/input_system.cpp` |
| `InputContext`: per-window sources, actions, virtual keys, JSON load | `input_context.hpp`, `src/input/input_context.cpp` |
| `Action`: name plus `function<bool(InputContext*)>` trigger | `action.hpp` |
| Sources: base, mouse, keyboard, unified text and IME | `include/saturn/input/sources/`, `src/input/sources/` |
| `KeyboardKey`, `MouseButton`, `ActionableState`, event types | `mappings.hpp`, `events.hpp`, `constants.hpp` |
| Platform sources | `src/platform/GLFW/glfw_{mouse,keyboard}_input_source.cpp`, `src/platform/Win32/win32_unified_text_input_source.cpp` |

Layers: InputSource reads raw state, InputContext caches it and maps keys, Action evaluates named predicates.

## Boundary

- **Input knows nothing about rendering or ECS.** Bridging input into ECS is user code. Guard: manual.
- **Window polling is not here.** window/ pumps events; input only reads the result.
- **Ownership:** Application owns InputSystem. InputSystem owns one InputContext per window. InputContext owns its sources and its actions.
- **Gamepad, touch and gesture input are not implemented.** Guard: manual.

## Rules

- **`InputSystem::update()` runs after the window event poll.** Why: otherwise every query reads one-frame-old state. Guard: manual.
- **Action triggers are read-only predicates.** Why: they run during queries and must not change the context they read. Guard: manual.
- **Action names are unique per context.** A duplicate registration logs an error and is skipped; the first registration stays. Guard: manual.
- **Each Window maps to exactly one InputContext.** Why: state must stay isolated between windows. Guard: manual.
- **InputContext owns its sources through `unique_ptr` and destroys them with itself.** Guard: manual.
- **Edge detection compares the current poll with the previous one.** Press means down now and not down on the previous poll. Guard: manual.
- **Trigger results are cached until the next `update()`.** Each trigger runs at most once per update. Guard: manual.
- **`KeyboardKey` and `MouseButton` values are stored as numbers in JSON virtual-key files.** Add new keys at the end only; never renumber or remove one. Guard: manual.

## Traps

- **`update()` before the window poll.** Symptom: input lags one frame. Fix: call it after `pollEvents`. Guard: manual.
- **A trigger that mutates the context.** Symptom: results depend on query order. Fix: keep triggers pure. Guard: manual.
- **Virtual keyboard map keyed by value.** Symptom: `translateKey(name)` logs "not found" and returns key 0 for names loaded from JSON. Cause: `loadVirtualKeysAndButtons` inserts `virtualKeyboardKeys[v]` (the JSON value) instead of `[k]` (the name), `src/input/input_context.cpp`. Fix: key by `k`. Status: open bug; no guard yet.
- **`onlyCurrPoll` is ignored.** Symptom: `isActionTriggered(name, false)` behaves like `true`. Cause: parameter is `[[maybe_unused]]` in `isActionTriggered`. Fix: implement or remove it. Status: open; no guard yet.
- **Text input outside Win32 is not wired.** Symptom: a warning and no text events. Cause: `UnifiedTextInputSource::create` returns only the Win32 implementation. `src/platform/AGDK/agdk_text_input_source.*` exists but is unused by that factory. Guard: manual.
- **Mixing GLFW and AGDK sources.** Symptom: build or runtime failure. Fix: use one source family per window. Guard: manual.
- **Destroying an InputContext while user code holds its pointer.** Symptom: dangling pointer. Fix: drop references before unregistering the window. Guard: manual.
- **Loading JSON every frame.** Symptom: frame-time cost. Fix: load mappings at startup. Guard: manual.

## Not here, and why

- Gamepad, touch and gestures: not implemented.
- Action priority and modifier combinations (shift+key): not implemented.
- Text input on GLFW, AGDK and Emscripten: not implemented; the factory only warns.

## Check

```sh
bash tool/check.sh   # Linux preset build; no input unit tests exist
```

Manual checks before an input change: JSON load and save roundtrip, press, release, hold and double-press behaviour, and per-window isolation with two windows.
