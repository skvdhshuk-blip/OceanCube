# Engine Version

| Item | Value |
|---|---|
| Engine | Godot 4.8-dev, **custom build** (`4.8.dev.custom_build.c971f93e7`, built 2026-09-29) |
| Binary used for development | `D:\CodeDev\godot\bin\godot.windows.editor.x86_64.console.exe` |
| `config/features` | `4.8`, `Mobile` |
| Renderer | Mobile (`renderer/rendering_method="mobile"`) |
| Windows graphics API | D3D12 (`rendering_device/driver.windows="d3d12"`) |
| 3D physics | Jolt (unused so far) |

## Status

PROJECT_DESIGN.md section 5.2 asks for a **pinned stable** release, recorded here.
The only engine currently available on the development machine is a local
source build of a development branch, so that is what everything in Phase 0/1 was
verified against. **Before production, pin an official stable Godot 4.x release** and
repeat the Phase 1 checks (transparency, mouse passthrough, exported build) on it.

## APIs that differ from the design documents

- `OS.get_power_state()` does not exist in Godot 4. Battery detection needs the
  optional native extension (see `docs/TEST_PLAN.md`, known limitations).
- `Window.transparent_bg` is inherited from `Viewport` (the design doc writes it
  as if it were a `Window` property; it works the same).
