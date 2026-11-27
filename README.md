# sdl

SDL3 graphics (2D renderer + GPU API for 3D) bindings for [Spinel](https://github.com/matz/spinel), an ahead-of-time Ruby compiler.

Uses Spinel's built-in FFI DSL (`ffi_lib`, `ffi_func`, `ffi_const`) — no external gems required.

## Requirements

- Spinel (`spin`)
- SDL3, SDL3_ttf, and SDL3_image (PNG/JPEG + the dependency-free formats — see `sdl/native/sdl3_image/build.sh`), all statically linked from source (see `spin.toml`'s `[[build]]`/`[native]` sections) — no `brew install` needed at build or run time, the compiled binaries have no SDL dylib dependency

The first build compiles a small C shim against SDL3. Spin will prompt you to allow it — answer `always` to permanently trust it, or run `spin trust sdl` beforehand to skip the prompt entirely.

## Usage

Create a new project and add sdl as a dependency:

```sh
mkdir myapp && cd myapp
spin init
spin add sdl --git https://github.com/jockofcode/sdl
```

Put your program in `bin/hello.rb`:

```ruby
require "sdl"

SDL::Screen.open("My Window", width: 800, height: 600) do |window, renderer|
  running = true
  while running
    while (event = SDL::Event.poll)
      running = false if event == LibSDL::QUIT
      running = false if event == LibSDL::KEYDOWN && SDL::Event.key_sym == LibSDL::K_ESCAPE
    end

    renderer.draw_color(0, 0, 0)
    renderer.clear
    renderer.draw_color(255, 80, 0)
    renderer.fill_rect(100, 100, 200, 150)
    renderer.present

    SDL::Screen.delay(16)
  end
end
```

Build and run:

```sh
spin run hello          # build + run in one step
```

Or build first and run the binary directly:

```sh
spin build
./build/bin/hello
```

## API

### `SDL::Screen`

The entry point. Always use the block form — it handles `SDL_Init`/`SDL_Quit` and resource cleanup.

```ruby
SDL::Screen.open("Title", width: 800, height: 600) do |window, renderer|
  SDL::Screen.ticks      # milliseconds since SDL_Init (SDL_GetTicks)
  SDL::Screen.delay(ms)  # pause for ms milliseconds (SDL_Delay)
end
```

The `flags:` keyword accepts any combination of `LibSDL::WINDOW_*` constants and defaults to `WINDOW_RESIZABLE` (windows are shown by default in SDL3 — there's no `WINDOW_SHOWN` flag anymore).

### `SDL::Window`

Wraps an `SDL_Window*`. Received as the first block argument from `Screen.open`.

```ruby
window.width         # current width in pixels
window.height        # current height in pixels
window.title = str   # update the window title bar
window.ptr           # raw SDL_Window* for advanced use
```

### `SDL::Renderer`

Wraps an `SDL_Renderer*`. Received as the second block argument from `Screen.open`.

```ruby
renderer.draw_color(r, g, b, a = 255)      # set current draw color
renderer.blend_mode = :blend                # :none (default, alpha ignored), :blend, :add, :mod, :mul
renderer.clear                              # fill with current draw color
renderer.present                            # flip to screen

renderer.draw_point(x, y)                  # draw a single pixel
renderer.draw_line(x1, y1, x2, y2)         # draw a line
renderer.fill_rect(x, y, w, h)             # draw a filled rectangle
renderer.draw_rect(x, y, w, h)             # draw a rectangle outline

renderer.save_screenshot("shot.png")       # this frame so far -> .png (or .bmp); call before present
surface = renderer.read_pixels             # ...or as an SDL::Surface to read yourself

renderer.ptr                               # raw SDL_Renderer* for advanced use
```

### `SDL::Event`

Polls events and exposes fields from the last polled event.

```ruby
# In your main loop — call until nil to drain the queue each frame
while (event_type = SDL::Event.poll)
  case event_type
  when LibSDL::QUIT
    # window closed
  when LibSDL::KEYDOWN, LibSDL::KEYUP
    SDL::Event.key_sym   # SDLK_* key code (integer)
    SDL::Event.key_mod   # modifier bitmask
    SDL::Event.shift?    # true if shift held
    SDL::Event.ctrl?     # true if ctrl held
    SDL::Event.alt?      # true if alt held
  when LibSDL::MOUSEMOTION
    SDL::Event.mouse_x
    SDL::Event.mouse_y
  when LibSDL::MOUSEBUTTONDOWN, LibSDL::MOUSEBUTTONUP
    SDL::Event.mouse_x
    SDL::Event.mouse_y
    SDL::Event.mouse_button   # LibSDL::BUTTON_LEFT / BUTTON_MIDDLE / BUTTON_RIGHT
    SDL::Event.mouse_clicks   # 1 = single, 2 = double
  when LibSDL::MOUSEWHEEL
    SDL::Event.wheel_x
    SDL::Event.wheel_y
  when LibSDL::EVENT_WINDOW_PIXEL_SIZE_CHANGED
    # SDL3 gives every window event its own top-level type — no more
    # SDL_WINDOWEVENT wrapper + sub-ID. Add more LibSDL::EVENT_WINDOW_*
    # constants straight from SDL_events.h as needed.
    window.width
    window.height
  end
end
```

### `SDL::Color`

Named color constants as `[r, g, b, a]` arrays, ready to splat into `draw_color`.

```ruby
renderer.draw_color(*SDL::Color::RED)
renderer.draw_color(*SDL::Color::WHITE)
```

Available colors: `BLACK WHITE RED GREEN BLUE YELLOW CYAN MAGENTA ORANGE GRAY`

### `SDL::Font`

```ruby
renderer.draw_text(font, "Score: 0", 8, 4, 255, 255, 255, 255)
```

Two ways to load one:

```ruby
# 1. One of sdl's own bundled fonts (SDL::Fonts), loaded from bytes
#    compiled directly into the binary -- no filesystem path involved.
font = SDL::Font.bundled(SDL::Fonts::VT323_NAME, 28)
# SDL::Fonts::PUBLIC_SANS_NAME / ::JETBRAINS_MONO_NAME also available.

# 2. Any font file at a path you supply yourself.
font = SDL::Font.new("/absolute/path/to/font.ttf", 28)

font.close   # call once you're done with it (e.g. after Screen.open's block)
```

To use text inside your own pixel art instead of drawing it straight to the
screen, rasterize it into a readable `SDL::Surface`:

```ruby
surface = font.render("SCORE", r, g, b, a)  # color defaults to opaque white; nil for ""
surface.width
surface.height
surface.alpha(x, y)          # coverage 0..255, 0 outside the surface
surface.pixel(x, y)          # [r, g, b, a]
surface.save("text.png")     # .png, or BMP for any other name
surface.close
```

Reads go through `SDL_ReadSurfacePixel`, one FFI call per pixel: fine for
text and screenshots, too slow to scan a big image every frame.

**Prefer `SDL::Font.bundled` over building a path with `__dir__`.** Spinel's
`__dir__` is a *compile-time* literal of the source file's directory on the
machine that ran `spin build` — it is not derived from the running
executable's location at runtime. A path like
`File.join(__dir__, "..", "assets", "fonts", "whatever.ttf")` bakes in that
build machine's absolute path, so it keeps working as long as you run the
binary from the same checkout on the same machine, but breaks silently the
moment you copy the compiled binary anywhere else (another machine, a
`dist/` folder, a released artifact) — `TTF_OpenFont` returns `NULL` for
the missing path, and `renderer.draw_text` just quietly draws nothing, with
every other graphic (which has no file dependency) rendering fine. If your
app needs its own custom font rather than one of sdl's bundled ones, embed
it the same way sdl embeds its own (see `sdl/bin2c.c` and
`build_shim.sh` for the pattern: convert the `.ttf` into a compiled-in byte
array in your own `[[build]]` step, then open it via `SDL_IOFromConstMem` +
`TTF_OpenFontIO` through your own small FFI shim) rather than shipping the
font file alongside the binary and hoping the path holds up.

### `SDL::Texture` (images — SDL_image)

```ruby
texture = SDL::Texture.load(renderer, "/absolute/path/to/image.png")
# BMP, GIF, PNM, XCF, XPM, PCX, LBM, QOI, TGA, SVG decode with no external
# dependency; PNG and JPEG are vendored in (libpng/libjpeg built from
# source — see sdl/native/sdl3_image/build.sh). AVIF/WEBP/TIFF/JXL are off.

renderer.draw_texture(texture, x, y)               # native pixel size
renderer.draw_texture(texture, x, y, w: 128, h: 128) # scaled
renderer.draw_texture(texture, x, y, src: [0, 0, 32, 32]) # crop to a source rect (e.g. one sprite-sheet frame)
renderer.draw_texture(texture, x, y, angle: 45, flip: :horizontal) # rotate/flip about the dst rect's center
renderer.draw_texture(texture, x, y, angle: 45, center: [0, 0])    # ...or an explicit pivot point

renderer.fill_polygon_textured(points, uvs, texture) # texture-mapped convex polygon/quad (points/uvs are
                                                       # flat [x0,y0,x1,y1,...]/[u0,v0,u1,v1,...] arrays)

texture.width
texture.height
texture.set_color_mod(255, 128, 64)  # tint this texture's pixels (0..255 each)
texture.set_alpha_mod(200)           # scale this texture's alpha (0..255)
texture.blend_mode = :blend          # :none, :blend, :add, :mod, :mul
texture.scale_mode = :nearest        # :nearest (crisp) or :linear (smooth)
texture.close
```

A texture can also come from pixels you build in Ruby, such as procedurally
painted art:

```ruby
pixels = IO::Buffer.new(w * h * 4)   # RGBA bytes, row by row from the top-left
pixels.set_value(:U8, (y * w + x) * 4 + 3, 255)   # ...fill it in
texture = SDL::Texture.from_pixels(renderer, w, h, pixels)               # alpha-blended, crisp
texture = SDL::Texture.from_pixels(renderer, w, h, pixels, smooth: true) # linear filtering
```

Same `__dir__` caveat as `SDL::Font.new` applies to `Texture.load`'s path — see "Fonts and portability" above.

### `SDL::Gamepad`

Poll/query-based — SDL3's gamepad API needs no callbacks. `SDL_INIT_GAMEPAD` is included in `Screen.open`'s default init flags.

```ruby
SDL::Gamepad.count           # number of connected gamepads
pad = SDL::Gamepad.open(0)   # by enumeration index, not instance ID — nil if none

pad.connected?
pad.name
pad.button(LibSDL::GAMEPAD_BUTTON_SOUTH)   # true/false
pad.axis(LibSDL::GAMEPAD_AXIS_LEFTX)       # -32768..32767
pad.rumble(low: 20000, high: 20000, duration_ms: 150)
pad.close
```

Handle `LibSDL::EVENT_GAMEPAD_ADDED` / `EVENT_GAMEPAD_REMOVED` from `SDL::Event.poll` to react to hotplug; `EVENT_GAMEPAD_BUTTON_DOWN` / `_UP` / `EVENT_GAMEPAD_AXIS_MOTION` carry `SDL::Event.gamepad_which` / `gamepad_button` / `gamepad_button_down?` / `gamepad_axis` / `gamepad_axis_value`.

### `SDL::Controls`

Named arcade controls merged from the keyboard and one gamepad, so a game asks "is fire held?" instead of matching keysyms and button ids. Actions are `:left :right :up :down :fire :alt :start :back :pause`. Defaults — keyboard: arrows / WASD, Space, X / Z / Shift, Enter, Esc, P; gamepad: d-pad and left stick, South (A), East or West (B / X), Start, Back, Guide.

```ruby
controls = SDL::Controls.new             # player: 0 opens gamepad 0 if present; hotplug handled
controls.bind_key(:fire, LibSDL::K_UP)   # add bindings on top of the defaults
controls.clear_keys(:back)               # or drop them (clear_buttons likewise)

loop do
  controls.begin_frame                   # clears the pressed?/released? edges
  while (event_type = SDL::Event.poll)
    controls.handle(event_type)          # true if it mapped to an action; the game still sees every event
  end
  controls.held?(:fire)                  # level: any bound key / button down, or the stick past its deadzone
  controls.pressed?(:fire)               # edge: went down this frame (keys repeat with the OS; pad directions auto-repeat after 320 ms)
  controls.released?(:fire)
  controls.dir_x / controls.dir_y        # -1, 0, 1 — right and down are positive
  controls.axis_x / controls.axis_y      # -1.0..1.0, proportional for the stick (deadzone removed), full for keys / d-pad
  controls.stick_x / controls.stick_y    # raw stick, -1.0..1.0
  controls.gamepad? / controls.gamepad_name
  controls.rumble(0.5, 120)              # strength 0..1, ms — no-op without a pad
end
controls.close
```

`Controls.new(gamepad: false)` skips opening a pad and then accepts events from any pad id (what `test/controls.rb` relies on); with the default `gamepad: true` an instance only ever listens to the pad it opened, so a second player without a pad is not steered by the first player's; `repeat: false` turns off the direction auto-repeat. Two-player games make one instance per `player:` index. A game that also wants raw access keeps using `SDL::Gamepad` / `SDL::Event` alongside.

### `SDL::PauseMenu`

A drop-in pause menu so Esc pauses instead of quitting. It owns its fonts (bundled VT323), draws a dimmed overlay with a centred panel, and understands the keyboard, a gamepad and the mouse.

```ruby
menu = SDL::PauseMenu.new                   # RESUME / QUIT; or labels: [...], actions: [...], title:, size:
while (event_type = SDL::Event.poll)
  if event_type == LibSDL::QUIT
    running = false
  elsif menu.open?
    running = false if menu.handle(event_type) == :quit   # :none, :resume or an action symbol; closes itself on a choice
  elsif event_type == LibSDL::KEYDOWN && SDL::Event.key_sym == LibSDL::K_ESCAPE
    menu.open                               # also open on gamepad Start / Back if you handle those
  end
end
game.update(dt) unless menu.open?
view.draw(game)
menu.draw(renderer, WINDOW_W, WINDOW_H)     # before present; w, h = the space you draw in (logical size if you use one)
menu.close_fonts                            # on the way out
```

Up / Down, W / S, the d-pad and the left stick move; Enter, Space and A choose; Esc, B, Back and Start resume. The mouse hovers and clicks items (`handle(event_type, x, y)` overrides the event's coordinates for games that map the mouse themselves). `item_rect(i)` gives an item's box from the last draw, `toggle` / `close` / `selected` round it out. `test/pause_menu.rb` drives it with synthetic events.

### `SDL::Audio` and `SDL::Sound`

```ruby
# Procedural tone, no asset file — a lazily-opened, process-lifetime stream.
SDL::Audio.beep(freq: 440, duration_ms: 200, volume: 80)
SDL::Audio.queued_ms   # how much queued beep audio is still waiting to play

# A loaded WAV file, played on its own dedicated stream opened at the WAV's
# own native sample rate/channels/format (so playback is never a manual
# format-matching exercise).
sound = SDL::Sound.new("/absolute/path/to/sound.wav")
sound.play    # restarts from the beginning
sound.len     # PCM byte count
sound.close
```

`SDL_INIT_AUDIO` is included in `Screen.open`'s default init flags; no separate setup call is needed before either of these.

### `SDL::Synth`

A small multi-channel chip synth — independently-pitched software oscillators (waveform + ADSR envelope), mixed in C and pushed to one shared playback stream every frame. `SDL::Audio.beep`/`SDL::Sound` cover a one-shot tone or a pre-recorded file; `SDL::Synth` is for driving several simultaneous, independently-controllable voices in real time (a tracker/sequencer, a synth-driven soundtrack). Waveform math (8 shapes below, plus two filter bits) is a direct port of `pico8tools/lemmings/build_music.rb`'s `waveform_sample` (itself a port of zepto8's `synth.cpp`), not a from-scratch design.

```ruby
# waveform is one of: TRIANGLE, TILTED_SAW, SAW, SQUARE, PULSE, ORGAN, NOISE, PHASER
SDL::Synth.note_on(channel, freq_hz, SDL::Synth::SQUARE, volume) # volume 0.0..1.0
SDL::Synth.set_flags(channel, buzz, noiz)                        # PICO-8's waveform-reshaping bits
SDL::Synth.set_envelope(channel, attack_ms, decay_ms, sustain_level, release_ms)
SDL::Synth.note_off(channel)   # starts the release stage, doesn't hard-cut
SDL::Synth.pump(ms)            # call once per frame — synthesizes+queues real audio
SDL::Synth.queued_ms           # how much queued synth audio is still waiting to play
```

`channel` is `0...SDL::Synth::CHANNELS` (4 by default). `pump` is safe to call unconditionally every frame, even before any note has played — it's a no-op until the first `note_on` opens the stream. Note-level effects (slide, vibrato, arpeggio, fades) aren't a C-side feature: resolve them in the caller by recomputing `freq_hz`/`volume` per tick and re-issuing `note_on`, the same way a tracker's playback routine already works.

### `SDL::GPU` (3D and compute — SDL3's GPU API)

Explicit, modern 3D on Metal (macOS), Vulkan or Direct3D 12. A window drawn this way uses a `GPU::Device` instead of an `SDL::Renderer` — don't create both for one window. `SDL::GPU::Screen.open` is the GPU counterpart of `SDL::Screen.open`:

```ruby
SDL::GPU::Screen.open("Cube", width: 800, height: 600) do |window, device|
  vs = SDL::GPU::Shader.new(device, MSL, stage: :vertex, format: :msl,
                            entrypoint: "vs_main", uniform_buffers: 1)
  fs = SDL::GPU::Shader.new(device, MSL, stage: :fragment, format: :msl,
                            entrypoint: "fs_main")

  pipeline = SDL::GPU::GraphicsPipeline.build(device, vs, fs) do |p|
    p.vertex_buffer(0, pitch: 24)           # bytes per vertex
    p.attribute(0, :float3, offset: 0)      # position
    p.attribute(1, :float3, offset: 12)     # color
    p.color_target(device.swapchain_format(window))   # blend: :alpha / :additive / ...
    p.depth(:d16)
    p.cull(:back)
  end

  vertices = SDL::GPU::Buffer.from_floats(device, vertex_floats)
  indices  = SDL::GPU::Buffer.from_indices(device, index_ints)
  depth    = nil

  # each frame:
  cmd    = device.command_buffer
  target = cmd.swapchain_texture(window)      # nil when minimized — still submit
  if target
    depth ||= SDL::GPU::Texture.depth(device, target.width, target.height)
    mvp = SDL::Mat4.multiply(proj, SDL::Mat4.multiply(view, model))
    cmd.push_vertex_uniforms(0, mvp)
    cmd.render_pass(target, clear: [0.1, 0.1, 0.12, 1.0], depth: depth) do |pass|
      pass.bind_pipeline(pipeline)
      pass.bind_vertex_buffer(vertices)
      pass.bind_index_buffer(indices)
      pass.draw_indexed(36)
    end
  end
  cmd.submit
end
```

**Shaders are not cross-compiled.** Hand `Shader.new` code in the format of whichever backend the device picked (`device.driver`, `device.shader_formats`, `device.supports?(:msl)`): MSL source text on macOS (no offline compile step), SPIR-V bytes for Vulkan, DXIL bytes for D3D12 (binary code via `File.binread`). Resource-binding order per format is documented on `SDL_CreateGPUShader` in `SDL_gpu.h` — for MSL, uniform buffer slot N is `[[buffer(N)]]`; for SPIR-V (e.g. GLSL compiled with `glslc`), vertex uniforms are `set = 1`, fragment uniforms `set = 3`, and compute read-write storage `set = 1`. `bin/gpu_demo.rb` is a complete spinning-cube program that carries both: inline MSL, and SPIR-V compiled from `bin/shaders/*.vert`/`*.frag` (committed; rerun `bin/shaders/build.sh` after editing the GLSL).

**Vulkan on macOS** (via MoltenVK) works too, which is handy for testing SPIR-V shaders before running on Linux. Install `brew install molten-vk vulkan-loader shaderc`, then point SDL at the loader, since Homebrew's lib directory isn't on the default library search path:

```sh
SDL_GPU_DRIVER=vulkan SDL_VULKAN_LIBRARY=/opt/homebrew/lib/libvulkan.1.dylib ./build/bin/your_program
```

(`Device.new(name: "vulkan")` forces it from code instead of `SDL_GPU_DRIVER`.)

Also available:

- `SDL::GPU::Texture.create(device, w, h, format:, usage: [...])`, `.depth(device, w, h)`, `.load(device, path, mipmaps: true)` (any image SDL_image decodes, uploaded as `:rgba8`), and `SDL::GPU::Sampler.new(device, filter:, mipmap:, address:, anisotropy:)` — bind with `pass.bind_fragment_sampler(texture, sampler, slot:)`.
- `SDL::GPU::TransferBuffer` — staging memory with `write_floats` / `write_u16` / `write_u32` / `write_u8` / `write_bytes` and `read_floats` / `read_u32` / `read_u8`; move it with `cmd.copy_pass { |c| c.upload_buffer / download_buffer / copy_buffer / upload_texture / download_texture }`.
- Compute: `SDL::GPU::ComputePipeline.new(device, code, entrypoint:, threads: [x, y, z], readwrite_storage_buffers: 1, ...)`, then `cmd.compute_pass(rw_buffer: buf) { |pass| pass.bind_pipeline(cp); pass.dispatch(groups) }`.
- `cmd.submit_with_fence` → `Fence#wait` / `#done?` (wait before reading back a download), `cmd.generate_mipmaps(texture)`, `cmd.debug_group(name) { ... }`, `device.set_swapchain(window, present_mode: :mailbox)`.
- `SDL::Mat4` — column-major `identity`, `multiply`, `translation`, `scale`, `rotation_x/y/z`, `perspective`, `orthographic`, `look_at` (right-handed, 0..1 clip depth), as flat 16-Float arrays ready for `push_vertex_uniforms`.

Every enum-like argument is a Symbol (tables in `sdl/gpu.rb`); flags take an Array of Symbols; the raw values are `LibSDL::GPU_*`. Pass Floats, not Integers, where a float is expected. Current limits: one color target per render pass (no MRT), one read-write storage buffer + texture per compute pass, and stencil state left at defaults.

### Multi-window

`SDL::Screen.open` only ever opens one `Window`/`Renderer` pair, but neither class was ever a singleton — a second independent pair is just a second `Window.new` / `Renderer.new`:

```ruby
SDL::Screen.open("Window A", width: 480, height: 320) do |window_a, renderer_a|
  window_b   = SDL::Window.new("Window B", width: 480, height: 320)
  renderer_b = SDL::Renderer.new(window_b)

  # ... main loop: dispatch each polled event by SDL::Event.window_id,
  # matched against window_a.id / window_b.id (SDL_GetWindowID) ...

  renderer_b.close
  window_b.close
end
```

See `bin/multi_window_demo.rb` for the full dispatch loop.

### Touch and pen

Both flow through `SDL::Event.poll` like keyboard/mouse — no extra setup.

```ruby
when LibSDL::EVENT_FINGER_DOWN, LibSDL::EVENT_FINGER_MOTION, LibSDL::EVENT_FINGER_UP
  SDL::Event.touch_x         # normalized 0..1
  SDL::Event.touch_y         # normalized 0..1
  SDL::Event.touch_dx        # normalized -1..1, motion since last event
  SDL::Event.touch_dy
  SDL::Event.touch_pressure  # normalized 0..1

when LibSDL::EVENT_PEN_DOWN, LibSDL::EVENT_PEN_MOTION, LibSDL::EVENT_PEN_UP,
     LibSDL::EVENT_PEN_BUTTON_DOWN, LibSDL::EVENT_PEN_BUTTON_UP, LibSDL::EVENT_PEN_AXIS
  SDL::Event.pen_x            # window-relative pixels
  SDL::Event.pen_y
  SDL::Event.pen_down?
  SDL::Event.pen_eraser?      # true if using the eraser end
  SDL::Event.pen_button       # button index (EVENT_PEN_BUTTON_* only)
  SDL::Event.pen_button_down?
  SDL::Event.pen_axis         # LibSDL::PEN_AXIS_* (EVENT_PEN_AXIS only)
  SDL::Event.pen_axis_value
```

### `SDL::Log`

Optional file logger. Useful when you can't write to stdout during an SDL session.

```ruby
SDL::Log.open("/tmp/sdl.log")   # call before Screen.open
SDL::Log.write("message")
# SDL::Log.close is called automatically by Screen.open's ensure clause
```

## Constants

### Event types (`LibSDL::*`)

| Constant | Value |
|----------|-------|
| `QUIT` | `0x100` |
| `KEYDOWN` | `0x300` |
| `KEYUP` | `0x301` |
| `MOUSEMOTION` | `0x400` |
| `MOUSEBUTTONDOWN` | `0x401` |
| `MOUSEBUTTONUP` | `0x402` |
| `MOUSEWHEEL` | `0x403` |
| `EVENT_WINDOW_PIXEL_SIZE_CHANGED` | `0x207` |

### Key codes (`LibSDL::K_*`)

Printable characters map 1:1 to ASCII. Special keys:

| Constant | Description |
|----------|-------------|
| `K_UP K_DOWN K_LEFT K_RIGHT` | Arrow keys |
| `K_RETURN` | Enter |
| `K_ESCAPE` | Escape |
| `K_BACKSPACE` | Backspace |
| `K_TAB` | Tab |
| `K_SPACE` | Space |
| `K_F1` – `K_F12` | Function keys |

### Modifier flags (`LibSDL::KMOD_*`)

`KMOD_SHIFT`, `KMOD_CTRL`, `KMOD_ALT` (also `KMOD_LSHIFT`, `KMOD_RSHIFT`, etc.)

### Mouse buttons (`LibSDL::BUTTON_*`)

`BUTTON_LEFT`, `BUTTON_MIDDLE`, `BUTTON_RIGHT`

### Gamepad buttons/axes (`LibSDL::GAMEPAD_BUTTON_*` / `GAMEPAD_AXIS_*`)

`GAMEPAD_BUTTON_SOUTH EAST WEST NORTH BACK GUIDE START LEFT_STICK RIGHT_STICK LEFT_SHOULDER RIGHT_SHOULDER DPAD_UP DPAD_DOWN DPAD_LEFT DPAD_RIGHT`

`GAMEPAD_AXIS_LEFTX LEFTY RIGHTX RIGHTY LEFT_TRIGGER RIGHT_TRIGGER`

### Pen axes (`LibSDL::PEN_AXIS_*`)

`PEN_AXIS_PRESSURE XTILT YTILT DISTANCE ROTATION SLIDER TANGENTIAL_PRESSURE`

### More event types (`LibSDL::*`)

`EVENT_GAMEPAD_ADDED REMOVED BUTTON_DOWN BUTTON_UP AXIS_MOTION`, `EVENT_FINGER_DOWN UP MOTION CANCELED`, `EVENT_PEN_DOWN UP BUTTON_DOWN BUTTON_UP MOTION AXIS`

## C shim

SDL3's `SDL_Event` is a C union and `SDL_FRect` is a struct — neither can be constructed directly through Spinel's FFI DSL. `sdl/shim.c` is compiled into the binary alongside the generated code and provides plain-function accessors for event fields and rect-based draw calls. The approach is identical to the `mouse_shim.c` in the spinel-ncurses library.

`shim.c` also embeds sdl's bundled fonts (`sdl/fonts/*.ttf`) as compiled-in byte arrays, generated at build time by `bin2c.c` and linked in by `build_shim.sh`. `sdl_open_bundled_font` wraps them with `SDL_IOFromConstMem` + `TTF_OpenFontIO` so `SDL::Font.bundled` never touches the filesystem at runtime — see "Fonts and portability" above for why that matters.

`shim.c` also carries: `sdl_event_window_id` (dispatches on event category — SDL3 has no one shared union member for it), the gamepad/touch/pen event-field accessors, `sdl_audio_beep` (synthesizes a sine wave directly in C — Spinel's FFI has no bulk-array spec shaped for raw PCM bytes) and the `sdl_wav_*` family (loads a WAV onto its own dedicated audio stream, opened at the WAV's native format), the `sdl_synth_*` family (a small fixed bank of oscillator+envelope channels, mixed in C for the same bulk-PCM-through-FFI reason as `sdl_audio_beep` — see `SDL::Synth` above), and `sdl_surface_width`/`height`. A handful of `sdl_test_push_*_event` functions at the bottom inject synthetic events via `SDL_PushEvent` purely so `test/*.rb` can exercise the touch/pen/gamepad/key/mouse accessors, `SDL::Controls` and `SDL::PauseMenu` deterministically without real hardware attached, plus `sdl_synth_test_active` (exposes a channel's envelope-active flag so `test/synth.rb` can confirm release actually reaches silence) — none of this test-support group is part of the public API.

`sdl/gpu_shim.c` does the same job for the SDL3 GPU API: nearly every `SDL_GPU*` call takes a create-info or binding struct by pointer, so each wrapper takes plain scalars and fills the struct in C. The graphics pipeline goes through a heap-allocated descriptor that `SDL::GPU::PipelineDescriptor` fills one call at a time. Float data arrives as doubles (`:float_array`) and is narrowed to 32-bit floats there.

## Examples

| Program | Description |
|---------|-------------|
| `bin/demo.rb` | Bouncing colored rectangle |
| `bin/snake.rb` | Classic Snake — arrow keys to steer, R to restart, Esc to quit |
| `bin/mouse_demo.rb` | Mouse position/buttons/clicks |
| `bin/gamepad_demo.rb` | Live button/axis display + rumble on button press; handles hotplug |
| `bin/image_demo.rb` | `SDL_image` texture loading — native/scaled/orbiting/tiled draws |
| `bin/audio_demo.rb` | Procedural beep tones (1-5 keys) + loaded-WAV playback (space) |
| `bin/synth_demo.rb` | Multi-channel chip synth — waveform switching (1-8), a 4-channel arpeggio (space), live envelope tweaking (up/down) |
| `bin/multi_window_demo.rb` | Two independent windows, events routed by `SDL::Event.window_id` |
| `bin/touch_pen_demo.rb` | Touch/pen event visualization, with a mouse fallback shape |
| `bin/gpu_demo.rb` | SDL GPU API — a spinning, depth-tested, indexed 3D cube — MSL shaders for Metal, SPIR-V for Vulkan (Linux, or MoltenVK on macOS) |

Build all examples:

```sh
spin build
```

Run an example:

```sh
spin run demo
```

Or after building:

```sh
./build/bin/demo
```

## Tests

```sh
spin test
```

Snapshot tests print to stdout and diff against `.expected` files in `test/`. `test/gamepad_events.rb`, `test/touch_events.rb`, `test/pen_events.rb`, `test/controls.rb`, and `test/pause_menu.rb` inject synthetic events via the `sdl_test_push_*_event` shim helpers (see "C shim" above) so they're deterministic without real hardware; `test/audio.rb`, `test/synth.rb`, and `test/image.rb` exercise `SDL::Audio`/`SDL::Sound`/`SDL::Synth`/`SDL::Texture` against the fixtures in `sdl/assets/` (`test.wav`, `test.bmp` — both hand-built with no external tooling, see the generator scripts referenced in their header comments); `test/surface.rb` round-trips pixels through `Texture.from_pixels`, `Renderer#read_pixels`/`save_screenshot` and `Font#render`; `test/multi_window.rb` covers opening a second independent `Window`/`Renderer` pair. `test/gpu.rb` exercises `SDL::GPU` without shaders, so it is backend-independent: buffer upload/copy/download round trip, an offscreen render-pass clear read back pixel by pixel, and `SDL::Mat4`.

## License

MIT — see [LICENSE](LICENSE).
