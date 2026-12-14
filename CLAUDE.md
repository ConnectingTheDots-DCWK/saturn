# Saturn

Cross-platform C++23 game engine (archetypal ECS, Vulkan/WebGPU renderer, layered input, async execution) plus a Flutter editor. Follows the ctd harness; its conventions are not repeated here.

## Owner's instructions

- **Be extremely concise in replies and commit messages; sacrifice grammar for concision.**
- **End every plan with a short list of unresolved questions, if any.**

## Agents

- **Engine work (saturn/, pieces/, cross-package, architecture) goes to `engine-architect`**, which coordinates the specialists. Definitions: `.claude/agents/`.
- **Specialists directly only for standalone work:** docs and CLAUDE.md `doc-context-manager`; tests without engine changes `test-ci-agent`; perf analysis only `performance-specialist`; Flutter/Dart `dart-flutter-tooling-agent`.
- **Gemini is a support agent for files over 1000 lines and bulk boilerplate, never for ECS, renderer, threading, memory or architecture.** Check first with `python .claude/skills/invoke-gemini/scripts/check_line_count.py <file>`. Rules: `GEMINI.md` (mandatory before using it).

## Where things live

Module files are authoritative for local invariants and modification rules; read them before changing that area.

| Path | Scope |
|---|---|
| `pieces/` | Header-only, dependency-free utilities (containers, allocators, `Result`, SIMD); `pieces/CLAUDE.md` |
| `saturn/include/`, `saturn/src/` | Engine library; per-subsystem notes in `saturn/<subsystem>/CLAUDE.md` |
| `saturn/core/` | Application lifecycle, system registry; `saturn/core/CLAUDE.md` |
| `saturn/ecs/` | Archetypal, type-erased ECS; `saturn/ecs/CLAUDE.md` |
| `saturn/exec/` | ThreadPool, TaskFuture; `saturn/exec/CLAUDE.md` |
| `saturn/graphics/` | Vulkan and WebGPU backends; `saturn/graphics/CLAUDE.md` |
| `saturn/input/` | Sources, contexts, actions; `saturn/input/CLAUDE.md` |
| `saturn/platform/` | Win32/POSIX/AGDK/Emscripten/GLFW; `saturn/platform/CLAUDE.md` |
| `saturn/window/` | Window management; `saturn/window/CLAUDE.md` |
| `saturn/scene/` | Scene graph, in development; `saturn/scene/CLAUDE.md` |
| `testbed/`, `testbed_android/` | Sandbox apps for engine features |
| `editor/` | Flutter editor (pub workspace, fvm) |
| `docs/` | Astro + Starlight site; `docs/CLAUDE.md` |
| `tool/` | Hook wrapper, `check.sh`, shader compile, JNI loader generator |
| `vendor/` | Submodules (Dawn prebuilt, glfw3webgpu) |

## Cross-area reading

| Change | Read |
|---|---|
| New engine system | `saturn/core/CLAUDE.md`, the subsystem's file |
| Component or storage change | `saturn/ecs/CLAUDE.md`, `pieces/CLAUDE.md` |
| New platform or backend | `saturn/platform/CLAUDE.md`, `saturn/window/CLAUDE.md`, `saturn/graphics/CLAUDE.md` |
| Async work in a system | `saturn/exec/CLAUDE.md`, `saturn/core/CLAUDE.md` |

## Verifying a change

```sh
bash tool/check.sh                          # defines green: linux-debug configure, build, ctest (needs VCPKG_ROOT)
PRESET=clang-sanitizers bash tool/check.sh  # ASan + UBSan
./out/build/debug/saturn/tests/saturn_tests --gtest_filter=ECS*
./out/build/debug/saturn/bench/saturn_bench
```

Presets per platform and sanitizer: `CMakePresets.json`; build types (Debug, Dev, Release, Sanitizers): `cmake/ConfigureForBuildType.cmake`. Windows: `cmake --preset=windows-multi`. Web: `emscripten-*` presets.

## Repo-wide decisions

- **Fallible operations return `pieces::Result<T, E>` (`RefResult` for references) and compose with `andThen`.** Railway-style error flow keeps failures explicit. Guard: manual.
- **Log through `saturn::Logger` (`saturn/tools/logger.hpp`), fmt-style.** Guard: manual.
- **Platform code lives in `saturn/src/platform/<Platform>/`, selected in CMake, not by `#ifdef` in public headers.** Guard: manual.
- **Apps derive `saturn::Application` and use `SATURN_ENTRY_POINT(App)`** (`saturn/include/saturn/entry_point.hpp`), which supplies WinMain/main/android_main.
- **Backends are chosen at runtime by factory (`RenderSystem::create`); Pimpl hides implementation in `Application`, `Window`, `InputContext`, `ThreadPool`, `RenderContext`.**
- **Web builds WebGPU only; Android builds Vulkan only.** Desktop builds both (WebGPU via Dawn).
- **Dependencies come from vcpkg manifest mode (`vcpkg.json`).** Tool pins: `mise.toml`.

## Traps

- **CMake cannot find packages.** Cause: `VCPKG_ROOT` unset. Fix: export it; presets read `$VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake`.
- **Shader step fails post-build.** Cause: `glslc` not on PATH. Fix: install the Vulkan SDK (or `glslc`); `tool/compile_shaders.sh` runs from `testbed/CMakeLists.txt`.
- **`saturn/include/saturn/version.h` shows a diff after configure.** Cause: CMake writes it from `version.h.in`. Fix: edit the `.in` file only.
