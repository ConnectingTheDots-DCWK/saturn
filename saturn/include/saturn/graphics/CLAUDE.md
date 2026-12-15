# saturn/graphics

Rendering abstraction and its Vulkan and WebGPU backends: `saturn/include/saturn/graphics/` and `saturn/src/graphics/`. Root: `../../../../CLAUDE.md`.

See also:
- `saturn/include/saturn/window/CLAUDE.md` (mandatory): every RenderContext targets a `Window`, which window/ creates.
- `saturn/include/saturn/core/CLAUDE.md` (mandatory): RenderSystem is an EngineSystem; Application owns its lifecycle.
- `saturn/include/saturn/platform/CLAUDE.md` (optional): platform surface creation and conditional compilation.
- `saturn/include/saturn/input/CLAUDE.md` (optional): input does not depend on rendering.

## What is here

| Concept | Location |
|---|---|
| `RenderSystem`, `RendererAPIType`, `create()`, `createContext()` | `render_system.hpp`, `src/graphics/render_system.cpp` |
| `RenderContext` (per window, frame lifecycle), `RenderContextSettings` | `render_context.hpp`, `src/graphics/render_context.cpp` |
| Public abstractions: buffer, shader, texture, pipeline, draw call | `include/saturn/graphics/*.hpp`. Check `src/` before relying on one. |
| Vulkan backend | `src/graphics/Vulkan/` (`context/`, `commands/`, `pipelines/`, swapchain, framebuffers, allocator) |
| WebGPU backend (Dawn on desktop, Emscripten on web) | `src/graphics/WebGPU/` |

## Boundary

- **This module knows nothing about ECS or scenes.** It must not include `saturn/include/saturn/ecs/` headers or scene code (`saturn/src/scene/`). Scene integration belongs in scene. Guard: manual.
- **Window creation and the event loop are not here.** graphics takes a `window::Window*` and creates a context for it.
- **Ownership:** Application owns RenderSystem. RenderSystem owns RenderContexts, keyed by `Window*`. RenderContext owns its swapchain, framebuffers and command pools.
- **Materials, meshes, lights and asset loading are user code.** Guard: manual.

## Rules

- **Frame order is `beginFrame`, `updateResources`, `drawScene`, `endFrame`.** `render()` calls them in this order, and `drawScene` outside a frame is undefined. Guard: manual.
- **One RenderContext per Window.** Why: a second context breaks swapchain and frame synchronisation. `createContext` returns the existing context and logs a warning. Guard: manual.
- **Vulkan is unavailable on Emscripten; WebGPU is unavailable on Android.** The factory throws for both. Guard: manual.
- **Only `VulkanAllocator` calls VMA.** Why: it owns the `VmaAllocator`; direct calls bypass the abstraction. Guard: manual.
- **Vulkan loads through volk and is never linked statically.** Why: smaller binary and runtime backend selection. Guard: manual.
- **Command buffers begin before recording and end before submission.** Guard: manual.
- **Frames in flight synchronise with fences and semaphores in acquire, render, present order.** Guard: manual.
- **The swapchain is recreated on resize through `resizeFramebuffer()`.** Guard: manual.
- **RenderSystem and RenderContext are single-threaded.** Call them from `Application::update()`. Guard: manual.

## Traps

- **Debug layers are always requested.** Symptom: validation active in release builds. Cause: `RenderSystem::createContext` passes `RenderContextSettings(true, 2)` for both backends (`src/graphics/render_system.cpp`) with no build-type gate. Fix: derive the flag from build configuration. Guard: manual.
- **`drawScene()` before `beginFrame()`.** Symptom: undefined behaviour; no command buffer is started. Fix: use `render()` or keep the order. Guard: manual.
- **Skipped swapchain recreation.** Symptom: wrong resolution or a crash after resize. Fix: call `resizeFramebuffer()` on resize. Guard: manual.
- **Destroying a RenderContext with a frame in flight.** Symptom: GPU crash. Fix: wait for the device to idle first. Guard: manual.
- **Missing fence or semaphore.** Symptom: frame overlap and image corruption. Guard: manual.
- **Pipelines or descriptor sets created every frame.** Symptom: CPU cost per frame. Fix: create once and reuse. Guard: manual.
- **Many small draw calls.** Symptom: CPU-bound submission. Fix: batch geometry or use instancing. Guard: manual.
- **Synchronous resource uploads.** Symptom: rendering stalls. Fix: stage through staging buffers. Guard: manual.

## Coordinate first

- Changing the frame lifecycle affects `Application::update()`.
- Changing the RenderContext API breaks window/ integration.
- Adding a `RendererAPIType` requires a factory update in `render_system.cpp`.
- Changing the swapchain format affects shader outputs.

Safe without coordination: new shader stages, new `RenderContextSettings` fields, profiling labels.

## Not here, and why

- Render graph: not implemented; no source exists.
- MSAA resolve: not implemented; no source exists.
- Materials, lights and asset loading: user code, by design.

## Check

```sh
bash tool/check.sh   # Linux preset build; no graphics unit tests exist
```

Manual checks before a backend change: validation output clean, resize, minimise and fullscreen, and a run on at least two GPU vendors. Web: build the `emscripten-debug` preset with emsdk active; `tool/check.sh` does not run it.
