module LibSDL
  ffi_lib "SDL3"
  ffi_lib "SDL3_ttf"
  # No ffi_lib "SDL3_image" — unlike SDL3/SDL3_ttf (both installed as
  # libSDL3.a/libSDL3_ttf.a, a name -lSDL3/-lSDL3_ttf can resolve),
  # SDL3_image's build script (see sdl/native/sdl3_image/build.sh) merges
  # it with its vendored libpng/zlib/libjpeg deps into one differently-named
  # archive (libSDL3_image_bundle.a) since the vendored deps' own target
  # names weren't confirmed from this environment. [native].libs below
  # already links that archive by its full ${build.out} path; ffi_lib would
  # only add a redundant, wrongly-named -lSDL3_image the linker can't
  # resolve.
  # No ffi_cflags here: with SDL3/SDL3_ttf now built by spin.toml's [[build]]
  # entries (see there), their headers only exist transiently inside each
  # entry's own scratch dir (or as tarballs under ${build.out}) — there is
  # no stable path to point a compile-time -I flag at. ffi_func declarations
  # don't need the real headers to compile (they're self-contained extern
  # prototypes); only shim.c does, and it gets its own -I flags from
  # sdl/build_shim.sh, independent of this DSL.

  # Init flags
  ffi_const :INIT_VIDEO,    0x00000020
  ffi_const :INIT_AUDIO,    0x00000010
  ffi_const :INIT_JOYSTICK, 0x00000200
  ffi_const :INIT_GAMEPAD,  0x00002000
  ffi_const :INIT_EVENTS,   0x00004000

  # Window position
  ffi_const :WINDOWPOS_CENTERED,  0x2FFF0000
  ffi_const :WINDOWPOS_UNDEFINED, 0x1FFF0000

  # Window flags
  ffi_const :WINDOW_FULLSCREEN, 0x00000001
  ffi_const :WINDOW_BORDERLESS, 0x00000010
  ffi_const :WINDOW_RESIZABLE,  0x00000020

  # Event types
  ffi_const :QUIT,            0x100
  ffi_const :KEYDOWN,         0x300
  ffi_const :KEYUP,           0x301
  ffi_const :TEXT_EDITING,    0x302
  ffi_const :TEXT_INPUT,      0x303
  ffi_const :MOUSEMOTION,     0x400
  ffi_const :MOUSEBUTTONDOWN, 0x401
  ffi_const :MOUSEBUTTONUP,   0x402
  ffi_const :MOUSEWHEEL,      0x403

  # Window events — SDL3 flattens these to top-level event types (no more
  # SDL_WINDOWEVENT wrapper + sub-ID). Only the one this binding actually
  # uses is declared; add more EVENT_WINDOW_* as needed straight from
  # SDL_events.h's SDL_EventType enum (window events run 0x202-0x210+).
  ffi_const :EVENT_WINDOW_PIXEL_SIZE_CHANGED, 0x207
  ffi_const :EVENT_WINDOW_CLOSE_REQUESTED,    0x210

  # Gamepad events
  ffi_const :EVENT_GAMEPAD_AXIS_MOTION,  0x650
  ffi_const :EVENT_GAMEPAD_BUTTON_DOWN,  0x651
  ffi_const :EVENT_GAMEPAD_BUTTON_UP,    0x652
  ffi_const :EVENT_GAMEPAD_ADDED,        0x653
  ffi_const :EVENT_GAMEPAD_REMOVED,      0x654

  # Touch events
  ffi_const :EVENT_FINGER_DOWN,     0x700
  ffi_const :EVENT_FINGER_UP,       0x701
  ffi_const :EVENT_FINGER_MOTION,   0x702
  ffi_const :EVENT_FINGER_CANCELED, 0x703

  # Pen events — SDL_EVENT_PEN_PROXIMITY_IN/OUT (0x1300/0x1301, pen enters/
  # leaves range) aren't exposed as separate constants here; everything
  # else in the run is.
  ffi_const :EVENT_PEN_DOWN,        0x1302
  ffi_const :EVENT_PEN_UP,          0x1303
  ffi_const :EVENT_PEN_BUTTON_DOWN, 0x1304
  ffi_const :EVENT_PEN_BUTTON_UP,   0x1305
  ffi_const :EVENT_PEN_MOTION,      0x1306
  ffi_const :EVENT_PEN_AXIS,        0x1307

  # Key modifier flags
  ffi_const :KMOD_NONE,   0x0000
  ffi_const :KMOD_LSHIFT, 0x0001
  ffi_const :KMOD_RSHIFT, 0x0002
  ffi_const :KMOD_SHIFT,  0x0003
  ffi_const :KMOD_LCTRL,  0x0040
  ffi_const :KMOD_RCTRL,  0x0080
  ffi_const :KMOD_CTRL,   0x00C0
  ffi_const :KMOD_LALT,   0x0100
  ffi_const :KMOD_RALT,   0x0200
  ffi_const :KMOD_ALT,    0x0300

  # SDLK key constants (printable range maps 1:1 to ASCII) — unchanged values in SDL3
  ffi_const :K_BACKSPACE, 8
  ffi_const :K_TAB,       9
  ffi_const :K_RETURN,    13
  ffi_const :K_ESCAPE,    27
  ffi_const :K_SPACE,     32

  # Arrow / navigation keys use SDL_SCANCODE_MASK (1<<30) — unchanged values in SDL3
  ffi_const :K_RIGHT,  0x4000004F
  ffi_const :K_LEFT,   0x40000050
  ffi_const :K_DOWN,   0x40000051
  ffi_const :K_UP,     0x40000052
  ffi_const :K_HOME,   0x4000004A
  ffi_const :K_END,    0x4000004D

  # Function keys — unchanged values in SDL3
  ffi_const :K_F1,  0x4000003A
  ffi_const :K_F2,  0x4000003B
  ffi_const :K_F3,  0x4000003C
  ffi_const :K_F4,  0x4000003D
  ffi_const :K_F5,  0x4000003E
  ffi_const :K_F6,  0x4000003F
  ffi_const :K_F7,  0x40000040
  ffi_const :K_F8,  0x40000041
  ffi_const :K_F9,  0x40000042
  ffi_const :K_F10, 0x40000043
  ffi_const :K_F11, 0x40000044
  ffi_const :K_F12, 0x40000045

  # Mouse buttons
  ffi_const :BUTTON_LEFT,   1
  ffi_const :BUTTON_MIDDLE, 2
  ffi_const :BUTTON_RIGHT,  3

  # SDL_GamepadButton — matches SDL3's enum order exactly (SOUTH=0..
  # DPAD_RIGHT=15); the buttons past DPAD_RIGHT (MISC1, paddles, touchpad,
  # ...) aren't named here, pass their raw int if needed.
  ffi_const :GAMEPAD_BUTTON_SOUTH,          0
  ffi_const :GAMEPAD_BUTTON_EAST,           1
  ffi_const :GAMEPAD_BUTTON_WEST,           2
  ffi_const :GAMEPAD_BUTTON_NORTH,          3
  ffi_const :GAMEPAD_BUTTON_BACK,           4
  ffi_const :GAMEPAD_BUTTON_GUIDE,          5
  ffi_const :GAMEPAD_BUTTON_START,          6
  ffi_const :GAMEPAD_BUTTON_LEFT_STICK,     7
  ffi_const :GAMEPAD_BUTTON_RIGHT_STICK,    8
  ffi_const :GAMEPAD_BUTTON_LEFT_SHOULDER,  9
  ffi_const :GAMEPAD_BUTTON_RIGHT_SHOULDER, 10
  ffi_const :GAMEPAD_BUTTON_DPAD_UP,        11
  ffi_const :GAMEPAD_BUTTON_DPAD_DOWN,      12
  ffi_const :GAMEPAD_BUTTON_DPAD_LEFT,      13
  ffi_const :GAMEPAD_BUTTON_DPAD_RIGHT,     14

  # SDL_GamepadAxis — matches SDL3's enum order exactly.
  ffi_const :GAMEPAD_AXIS_LEFTX,         0
  ffi_const :GAMEPAD_AXIS_LEFTY,         1
  ffi_const :GAMEPAD_AXIS_RIGHTX,        2
  ffi_const :GAMEPAD_AXIS_RIGHTY,        3
  ffi_const :GAMEPAD_AXIS_LEFT_TRIGGER,  4
  ffi_const :GAMEPAD_AXIS_RIGHT_TRIGGER, 5

  # SDL_PenAxis — matches SDL3's enum order exactly.
  ffi_const :PEN_AXIS_PRESSURE,            0
  ffi_const :PEN_AXIS_XTILT,               1
  ffi_const :PEN_AXIS_YTILT,               2
  ffi_const :PEN_AXIS_DISTANCE,            3
  ffi_const :PEN_AXIS_ROTATION,            4
  ffi_const :PEN_AXIS_SLIDER,              5
  ffi_const :PEN_AXIS_TANGENTIAL_PRESSURE, 6

  # SDL_AudioFormat — little-endian values only (LP64 arm64/x86_64 target,
  # per ffi_spec.c's own header comment). SDL_AUDIO_S16/_F32 without an
  # LE/BE suffix resolve to these same values on a little-endian build.
  ffi_const :AUDIO_S16, 0x8010
  ffi_const :AUDIO_F32, 0x8120

  # Lifecycle — SDL_Init/error-returning render & window calls now return
  # real bool (spiked and confirmed safe to declare :bool — see
  # SDL3_MIGRATION_PLAN.md)
  ffi_func :SDL_Init,     [:int],  :bool
  ffi_func :SDL_Quit,     [],      :void
  ffi_func :SDL_GetError, [],      :str

  # Window — SDL_CreateWindow dropped its x/y params in SDL3; center (or
  # position) the window afterward with SDL_SetWindowPosition. Window flags
  # are Uint64 now, so the flags arg uses :long rather than :int.
  ffi_func :SDL_CreateWindow,     [:str, :int, :int, :long], :ptr
  ffi_func :SDL_SetWindowPosition, [:ptr, :int, :int], :bool
  ffi_func :SDL_DestroyWindow,    [:ptr], :void
  ffi_func :SDL_SetWindowTitle,   [:ptr, :str], :bool

  # Renderer — SDL_CreateRenderer dropped its flags param and its 2nd arg
  # is now a driver-name string (NULL/nil = auto-pick), not an index.
  # VSync is a separate post-creation call in SDL3, not a creation flag.
  ffi_func :SDL_CreateRenderer,     [:ptr, :ptr], :ptr
  ffi_func :SDL_SetRenderVSync,     [:ptr, :int], :bool
  ffi_func :SDL_DestroyRenderer,    [:ptr], :void
  ffi_func :SDL_SetRenderDrawColor, [:ptr, :int, :int, :int, :int], :bool
  ffi_func :SDL_RenderClear,        [:ptr], :bool
  ffi_func :SDL_RenderPresent,      [:ptr], :bool
  # Renamed from SDL_RenderDrawPoint/Line in SDL2; coordinates are float now.
  ffi_func :SDL_RenderPoint, [:ptr, :float, :float], :bool
  ffi_func :SDL_RenderLine,  [:ptr, :float, :float, :float, :float], :bool

  # Timer — SDL_GetTicks returns Uint64 now (was Uint32); :int here would
  # silently truncate after ~35 minutes of uptime, so this must be :long.
  ffi_func :SDL_GetTicks, [], :long
  ffi_func :SDL_Delay,    [:int], :void

  # SDL_ttf — font loading + text rendering. TTF_Init/TTF_Quit bracket
  # library use the same way SDL_Init/SDL_Quit do.
  ffi_func :TTF_Init,      [],                :bool
  ffi_func :TTF_Quit,      [],                :void
  ffi_func :TTF_OpenFont,  [:str, :float],    :ptr
  ffi_func :TTF_CloseFont, [:ptr],            :void

  # Shim function (see sdl/shim.c) — opens one of the fonts embedded into
  # this binary by build_shim.sh, with no filesystem path involved. See
  # SDL::Font.bundled and the README's "Fonts and portability" section.
  ffi_func :sdl_open_bundled_font, [:str, :float], :ptr

  # Surface -> texture handoff for rendering rasterized text.
  ffi_func :SDL_CreateTextureFromSurface, [:ptr, :ptr], :ptr
  ffi_func :SDL_DestroySurface,           [:ptr],       :void
  ffi_func :SDL_DestroyTexture,           [:ptr],       :void

  # Texture tinting — SDL_SetTextureColorMod multiplies each pixel's RGB by
  # (r,g,b)/255 at draw time (SDL_SetTextureAlphaMod likewise for alpha),
  # letting one grayscale/white sprite be recolored per draw call instead of
  # needing a separate texture file per color variant.
  ffi_func :SDL_SetTextureColorMod, [:ptr, :uint8, :uint8, :uint8], :bool
  ffi_func :SDL_SetTextureAlphaMod, [:ptr, :uint8], :bool

  # Textures built from a pixel buffer (SDL::Texture.from_pixels): create
  # an empty static texture, copy RGBA bytes (an IO::Buffer, `pitch` bytes
  # per row) into it, and pick how it blends and scales when drawn.
  ffi_const :PIXELFORMAT_RGBA32,   0x16762004
  ffi_const :TEXTUREACCESS_STATIC, 0
  ffi_const :SCALEMODE_NEAREST,    0
  ffi_const :SCALEMODE_LINEAR,     1
  ffi_func :SDL_CreateTexture,       [:ptr, :int, :int, :int, :int], :ptr
  ffi_func :SDL_UpdateTexture,       [:ptr, :ptr, :ptr, :int], :bool
  ffi_func :SDL_SetTextureBlendMode, [:ptr, :uint32], :bool
  ffi_func :SDL_SetTextureScaleMode, [:ptr, :int], :bool

  # Reading surfaces back (SDL::Surface): one pixel at a time, as four
  # Uint8 out-params; the whole current render target as a new surface
  # (NULL rect = everything); and writing a surface to disk.
  ffi_func :SDL_ReadSurfacePixel, [:ptr, :int, :int, :ptr, :ptr, :ptr, :ptr], :bool
  ffi_func :SDL_RenderReadPixels, [:ptr, :ptr], :ptr
  ffi_func :SDL_SaveBMP,          [:ptr, :str], :bool
  ffi_func :IMG_SavePNG,          [:ptr, :str], :bool

  # Shim functions (see sdl/shim.c) — event access and rect helpers
  ffi_func :sdl_poll_event,      [], :int
  ffi_func :sdl_event_type,      [], :int
  ffi_func :sdl_key_sym,         [], :int
  ffi_func :sdl_key_mod,         [], :int
  ffi_func :sdl_mouse_x,         [], :int
  ffi_func :sdl_mouse_y,         [], :int
  ffi_func :sdl_mouse_button,    [], :int
  ffi_func :sdl_mouse_clicks,    [], :int
  ffi_func :sdl_wheel_x,         [], :int
  ffi_func :sdl_wheel_y,         [], :int
  ffi_func :sdl_render_fill_rect, [:ptr, :int, :int, :int, :int], :int
  ffi_func :sdl_render_draw_rect, [:ptr, :int, :int, :int, :int], :int
  ffi_func :sdl_get_window_width,  [:ptr], :int
  ffi_func :sdl_get_window_height, [:ptr], :int

  # Shim functions (see sdl/shim.c) — clip/scissor rect and filled-polygon
  # geometry, both needed by an immediate-mode UI's draw list (scroll-clipped
  # child regions, rounded corners, circular color pickers, ...) that plain
  # fill_rect/draw_rect can't express. fill_convex_polygon's `points` arg is
  # a flat [x0,y0,x1,y1,...] Array<Float>; its `n` companion is the element
  # count (2 * point count), not the point count — same :float_array + count
  # convention FFI.md documents for array args generally.
  ffi_func :sdl_set_render_clip_rect,   [:ptr, :int, :int, :int, :int], :int
  ffi_func :sdl_clear_render_clip_rect, [:ptr], :int
  ffi_func :sdl_fill_convex_polygon, [:ptr, :float_array, :size_t, :int, :int, :int, :int], :int

  # sdl_fill_convex_polygon_textured — same fan-triangulated
  # SDL_RenderGeometry call as sdl_fill_convex_polygon above, but mapped
  # with a texture instead of a solid color: `uvs` is a second flat
  # [u0,v0,u1,v1,...] array (normalized 0..1 texture coords), same point
  # count as `coords`.
  ffi_func :sdl_fill_convex_polygon_textured, [:ptr, :ptr, :float_array, :float_array, :size_t], :int

  # Shim functions (see sdl/shim.c) — text rendering
  ffi_func :sdl_ttf_render_text_blended, [:ptr, :str, :int, :int, :int, :int], :ptr
  ffi_func :sdl_get_texture_width,  [:ptr], :int
  ffi_func :sdl_get_texture_height, [:ptr], :int
  ffi_func :sdl_render_texture, [:ptr, :ptr, :int, :int, :int, :int], :int

  # sdl_render_texture_rotated — SDL_RenderTextureRotated with an optional
  # source rect, rotation angle (degrees, clockwise), optional pivot
  # point, and flip mode. has_src/has_center pick NULL vs a real
  # rect/point on the C side (see shim.c) since 0 isn't a safe "unset"
  # sentinel for either.
  ffi_func :sdl_render_texture_rotated,
    [:ptr, :ptr, :int, :int, :int, :int, :int, :int, :int, :int, :int, :double, :int, :int, :int, :int], :int

  # Draw blend mode (SDL_BlendMode) — SDL::Renderer#blend_mode= and the
  # overlay SDL::PauseMenu draws.
  ffi_const :BLENDMODE_NONE,  0x00000000
  ffi_const :BLENDMODE_BLEND, 0x00000001
  ffi_const :BLENDMODE_ADD,   0x00000002
  ffi_const :BLENDMODE_MOD,   0x00000004
  ffi_const :BLENDMODE_MUL,   0x00000008
  ffi_func :SDL_SetRenderDrawBlendMode, [:ptr, :uint32], :bool
  ffi_func :SDL_GetRenderDrawBlendMode, [:ptr, :ptr], :bool

  # Shim functions (see sdl/shim.c) — text measurement, needed for layout
  # (button auto-sizing, text wrapping, caret placement in input fields).
  ffi_func :sdl_measure_text_width,  [:ptr, :str], :int
  ffi_func :sdl_measure_text_height, [:ptr, :str], :int

  # Clipboard — SDL_SetClipboardText is a plain direct binding, but
  # SDL_GetClipboardText's malloc'd return needs sdl_get_clipboard_text's
  # copy-then-SDL_free shim wrapper (see shim.c) since Spinel's :str return
  # marshalling never frees the pointer it copies from.
  ffi_func :SDL_SetClipboardText,   [:str], :bool
  ffi_func :sdl_get_clipboard_text, [], :str

  # Text input mode — brackets IME composition / SDL_EVENT_TEXT_INPUT
  # delivery while a text field is focused; events don't fire without this.
  ffi_func :SDL_StartTextInput, [:ptr], :bool
  ffi_func :SDL_StopTextInput,  [:ptr], :bool

  # Shim function (see sdl/shim.c) — composed text for the current polled
  # SDL_EVENT_TEXT_INPUT event.
  ffi_func :sdl_text_input_text, [], :str

  # Windows — multi-window dispatch. SDL_GetWindowID lets a program match
  # its own Window objects against a polled event's window (see
  # sdl_event_window_id below).
  ffi_func :SDL_GetWindowID, [:ptr], :int

  # Shim function (see sdl/shim.c) — which window a polled event belongs
  # to; dispatches on event category internally since SDL3 doesn't expose
  # windowID through one shared union member.
  ffi_func :sdl_event_window_id, [], :int

  # Gamepad — poll/query-based, no callbacks needed. SDL_GetGamepadButton's
  # 2nd arg and SDL_GetGamepadAxis's are SDL_GamepadButton/SDL_GamepadAxis
  # enums (int-sized); pass the GAMEPAD_BUTTON_*/GAMEPAD_AXIS_* constants
  # above. SDL_GetGamepadAxis's real return type is Sint16 (-32768..32767),
  # declared :int16 to match the ABI width exactly rather than assume the
  # same wide-return safety already spiked for :bool (see the SDL3
  # migration notes on SDL_CreateRenderer above) extends to every narrow
  # return type.
  ffi_func :SDL_OpenGamepad,      [:uint32], :ptr
  ffi_func :SDL_CloseGamepad,     [:ptr],    :void
  ffi_func :SDL_GamepadConnected, [:ptr],    :bool
  ffi_func :SDL_GetGamepadName,   [:ptr],    :str
  ffi_func :SDL_GetGamepadButton, [:ptr, :int], :bool
  ffi_func :SDL_GetGamepadAxis,   [:ptr, :int], :int16
  ffi_func :SDL_RumbleGamepad,    [:ptr, :uint16, :uint16, :uint32], :bool

  # Shim functions (see sdl/shim.c) — gamepad enumeration (wraps
  # SDL_GetGamepads' int*-out-param + malloc'd-array return, which the FFI
  # DSL has no direct spec for) and gamepad event field access.
  ffi_func :sdl_gamepad_count,       [], :int
  ffi_func :sdl_gamepad_id_at,       [:int], :int
  ffi_func :sdl_gamepad_which,       [], :int
  ffi_func :sdl_gamepad_button,      [], :int
  ffi_func :sdl_gamepad_button_down, [], :int
  ffi_func :sdl_gamepad_axis,        [], :int
  ffi_func :sdl_gamepad_axis_value,  [], :int

  # Shim functions (see sdl/shim.c) — touch event fields. Real `float`
  # return type: these are normalized 0..1 / -1..1 values, not integers.
  ffi_func :sdl_touch_x,        [], :float
  ffi_func :sdl_touch_y,        [], :float
  ffi_func :sdl_touch_dx,       [], :float
  ffi_func :sdl_touch_dy,       [], :float
  ffi_func :sdl_touch_pressure, [], :float

  # Shim functions (see sdl/shim.c) — pen event fields.
  ffi_func :sdl_pen_x,            [], :float
  ffi_func :sdl_pen_y,            [], :float
  ffi_func :sdl_pen_down,         [], :int
  ffi_func :sdl_pen_eraser,       [], :int
  ffi_func :sdl_pen_button,       [], :int
  ffi_func :sdl_pen_button_down,  [], :int
  ffi_func :sdl_pen_axis,         [], :int
  ffi_func :sdl_pen_axis_value,   [], :float

  # Shim functions (see sdl/shim.c) — audio. sdl_audio_beep synthesizes and
  # queues a sine-wave tone on a lazily-opened process-lifetime stream (see
  # SDL::Audio.beep); the sdl_wav_* family loads/plays/frees a WAV file on
  # its own dedicated stream (see SDL::Sound).
  ffi_func :sdl_audio_beep,      [:int, :int, :int], :int
  ffi_func :sdl_audio_queued_ms, [], :int
  ffi_func :sdl_load_wav,        [:str], :ptr
  ffi_func :sdl_wav_play,        [:ptr], :int
  ffi_func :sdl_wav_stop,        [:ptr], :int
  ffi_func :sdl_wav_len,         [:ptr], :int
  ffi_func :sdl_wav_free,        [:ptr], :int

  # Shim functions (see sdl/shim.c) — chip synth. A small fixed bank of
  # independently-pitched oscillators (see SDL::Synth), driven by scalar
  # control calls and mixed shim-side for the same reason sdl_audio_beep
  # is (no bulk-PCM FFI type).
  ffi_func :sdl_synth_note_on,      [:int, :double, :int, :double], :int
  ffi_func :sdl_synth_set_flags,    [:int, :int, :int], :int
  ffi_func :sdl_synth_set_envelope, [:int, :double, :double, :double, :double], :int
  ffi_func :sdl_synth_set_freq,     [:int, :double], :int
  ffi_func :sdl_synth_set_volume,   [:int, :double], :int
  ffi_func :sdl_synth_note_off,     [:int], :int
  ffi_func :sdl_synth_pump,         [:int], :int
  ffi_func :sdl_synth_queued_ms,    [], :int

  # SDL_image — IMG_Load returns a Surface (format-neutral, use
  # SDL_CreateTextureFromSurface + sdl_surface_width/height below to turn
  # it into a drawable Texture); IMG_LoadTexture is the one-step shortcut
  # straight to a Renderer-bound Texture, used by SDL::Texture.load.
  ffi_func :IMG_Load,        [:str],        :ptr
  ffi_func :IMG_LoadTexture, [:ptr, :str],  :ptr

  # Shim functions (see sdl/shim.c) — SDL_Surface's w/h field reads.
  ffi_func :sdl_surface_width,  [:ptr], :int
  ffi_func :sdl_surface_height, [:ptr], :int

  # Shim functions (see sdl/shim.c) — test-support synthetic event
  # injection (SDL_PushEvent-backed). Not part of the public binding
  # surface; used only by test/*.rb to exercise the touch/pen/gamepad
  # event-field accessors above (and SDL::Controls) without real hardware.
  ffi_func :sdl_test_push_touch_event, [:float, :float, :float, :float, :float], :int
  ffi_func :sdl_test_push_pen_event,   [:float, :float, :float], :int
  ffi_func :sdl_test_push_gamepad_button_event, [:int, :int], :int
  ffi_func :sdl_test_push_gamepad_axis_event,   [:int, :int], :int
  ffi_func :sdl_test_push_key_event,            [:int, :int], :int
  ffi_func :sdl_test_push_mouse_event,          [:int, :float, :float], :int
  ffi_func :sdl_synth_test_active,              [:int], :int

  # ---- SDL3 GPU API (see sdl/gpu.rb for the Ruby wrapper, and
  # sdl/gpu_shim.c for the struct-building C side). Constant values are
  # SDL 3.4.12's own (printed from SDL_gpu.h, not hand-transcribed); only a
  # curated subset of SDL_GPUTextureFormat is named — pass any other raw
  # SDL_GPUTextureFormat value where an Integer format is accepted.
  ffi_const :GPU_PRIMITIVETYPE_TRIANGLELIST, 0
  ffi_const :GPU_PRIMITIVETYPE_TRIANGLESTRIP, 1
  ffi_const :GPU_PRIMITIVETYPE_LINELIST, 2
  ffi_const :GPU_PRIMITIVETYPE_LINESTRIP, 3
  ffi_const :GPU_PRIMITIVETYPE_POINTLIST, 4
  ffi_const :GPU_LOADOP_LOAD, 0
  ffi_const :GPU_LOADOP_CLEAR, 1
  ffi_const :GPU_LOADOP_DONT_CARE, 2
  ffi_const :GPU_STOREOP_STORE, 0
  ffi_const :GPU_STOREOP_DONT_CARE, 1
  ffi_const :GPU_STOREOP_RESOLVE, 2
  ffi_const :GPU_STOREOP_RESOLVE_AND_STORE, 3
  ffi_const :GPU_INDEXELEMENTSIZE_16BIT, 0
  ffi_const :GPU_INDEXELEMENTSIZE_32BIT, 1
  ffi_const :GPU_TEXTURETYPE_2D, 0
  ffi_const :GPU_TEXTURETYPE_2D_ARRAY, 1
  ffi_const :GPU_TEXTURETYPE_3D, 2
  ffi_const :GPU_TEXTURETYPE_CUBE, 3
  ffi_const :GPU_TEXTURETYPE_CUBE_ARRAY, 4
  ffi_const :GPU_SAMPLECOUNT_1, 0
  ffi_const :GPU_SAMPLECOUNT_2, 1
  ffi_const :GPU_SAMPLECOUNT_4, 2
  ffi_const :GPU_SAMPLECOUNT_8, 3
  ffi_const :GPU_CUBEMAPFACE_POSITIVEX, 0
  ffi_const :GPU_CUBEMAPFACE_NEGATIVEX, 1
  ffi_const :GPU_CUBEMAPFACE_POSITIVEY, 2
  ffi_const :GPU_CUBEMAPFACE_NEGATIVEY, 3
  ffi_const :GPU_CUBEMAPFACE_POSITIVEZ, 4
  ffi_const :GPU_CUBEMAPFACE_NEGATIVEZ, 5
  ffi_const :GPU_TRANSFERBUFFERUSAGE_UPLOAD, 0
  ffi_const :GPU_TRANSFERBUFFERUSAGE_DOWNLOAD, 1
  ffi_const :GPU_SHADERSTAGE_VERTEX, 0
  ffi_const :GPU_SHADERSTAGE_FRAGMENT, 1
  ffi_const :GPU_VERTEXELEMENTFORMAT_INVALID, 0
  ffi_const :GPU_VERTEXELEMENTFORMAT_INT, 1
  ffi_const :GPU_VERTEXELEMENTFORMAT_INT2, 2
  ffi_const :GPU_VERTEXELEMENTFORMAT_INT3, 3
  ffi_const :GPU_VERTEXELEMENTFORMAT_INT4, 4
  ffi_const :GPU_VERTEXELEMENTFORMAT_UINT, 5
  ffi_const :GPU_VERTEXELEMENTFORMAT_UINT2, 6
  ffi_const :GPU_VERTEXELEMENTFORMAT_UINT3, 7
  ffi_const :GPU_VERTEXELEMENTFORMAT_UINT4, 8
  ffi_const :GPU_VERTEXELEMENTFORMAT_FLOAT, 9
  ffi_const :GPU_VERTEXELEMENTFORMAT_FLOAT2, 10
  ffi_const :GPU_VERTEXELEMENTFORMAT_FLOAT3, 11
  ffi_const :GPU_VERTEXELEMENTFORMAT_FLOAT4, 12
  ffi_const :GPU_VERTEXELEMENTFORMAT_BYTE2, 13
  ffi_const :GPU_VERTEXELEMENTFORMAT_BYTE4, 14
  ffi_const :GPU_VERTEXELEMENTFORMAT_UBYTE2, 15
  ffi_const :GPU_VERTEXELEMENTFORMAT_UBYTE4, 16
  ffi_const :GPU_VERTEXELEMENTFORMAT_BYTE2_NORM, 17
  ffi_const :GPU_VERTEXELEMENTFORMAT_BYTE4_NORM, 18
  ffi_const :GPU_VERTEXELEMENTFORMAT_UBYTE2_NORM, 19
  ffi_const :GPU_VERTEXELEMENTFORMAT_UBYTE4_NORM, 20
  ffi_const :GPU_VERTEXELEMENTFORMAT_SHORT2, 21
  ffi_const :GPU_VERTEXELEMENTFORMAT_SHORT4, 22
  ffi_const :GPU_VERTEXELEMENTFORMAT_USHORT2, 23
  ffi_const :GPU_VERTEXELEMENTFORMAT_USHORT4, 24
  ffi_const :GPU_VERTEXELEMENTFORMAT_SHORT2_NORM, 25
  ffi_const :GPU_VERTEXELEMENTFORMAT_SHORT4_NORM, 26
  ffi_const :GPU_VERTEXELEMENTFORMAT_USHORT2_NORM, 27
  ffi_const :GPU_VERTEXELEMENTFORMAT_USHORT4_NORM, 28
  ffi_const :GPU_VERTEXELEMENTFORMAT_HALF2, 29
  ffi_const :GPU_VERTEXELEMENTFORMAT_HALF4, 30
  ffi_const :GPU_VERTEXINPUTRATE_VERTEX, 0
  ffi_const :GPU_VERTEXINPUTRATE_INSTANCE, 1
  ffi_const :GPU_FILLMODE_FILL, 0
  ffi_const :GPU_FILLMODE_LINE, 1
  ffi_const :GPU_CULLMODE_NONE, 0
  ffi_const :GPU_CULLMODE_FRONT, 1
  ffi_const :GPU_CULLMODE_BACK, 2
  ffi_const :GPU_FRONTFACE_COUNTER_CLOCKWISE, 0
  ffi_const :GPU_FRONTFACE_CLOCKWISE, 1
  ffi_const :GPU_COMPAREOP_INVALID, 0
  ffi_const :GPU_COMPAREOP_NEVER, 1
  ffi_const :GPU_COMPAREOP_LESS, 2
  ffi_const :GPU_COMPAREOP_EQUAL, 3
  ffi_const :GPU_COMPAREOP_LESS_OR_EQUAL, 4
  ffi_const :GPU_COMPAREOP_GREATER, 5
  ffi_const :GPU_COMPAREOP_NOT_EQUAL, 6
  ffi_const :GPU_COMPAREOP_GREATER_OR_EQUAL, 7
  ffi_const :GPU_COMPAREOP_ALWAYS, 8
  ffi_const :GPU_STENCILOP_INVALID, 0
  ffi_const :GPU_STENCILOP_KEEP, 1
  ffi_const :GPU_STENCILOP_ZERO, 2
  ffi_const :GPU_STENCILOP_REPLACE, 3
  ffi_const :GPU_STENCILOP_INCREMENT_AND_CLAMP, 4
  ffi_const :GPU_STENCILOP_DECREMENT_AND_CLAMP, 5
  ffi_const :GPU_STENCILOP_INVERT, 6
  ffi_const :GPU_STENCILOP_INCREMENT_AND_WRAP, 7
  ffi_const :GPU_STENCILOP_DECREMENT_AND_WRAP, 8
  ffi_const :GPU_BLENDOP_INVALID, 0
  ffi_const :GPU_BLENDOP_ADD, 1
  ffi_const :GPU_BLENDOP_SUBTRACT, 2
  ffi_const :GPU_BLENDOP_REVERSE_SUBTRACT, 3
  ffi_const :GPU_BLENDOP_MIN, 4
  ffi_const :GPU_BLENDOP_MAX, 5
  ffi_const :GPU_BLENDFACTOR_INVALID, 0
  ffi_const :GPU_BLENDFACTOR_ZERO, 1
  ffi_const :GPU_BLENDFACTOR_ONE, 2
  ffi_const :GPU_BLENDFACTOR_SRC_COLOR, 3
  ffi_const :GPU_BLENDFACTOR_ONE_MINUS_SRC_COLOR, 4
  ffi_const :GPU_BLENDFACTOR_DST_COLOR, 5
  ffi_const :GPU_BLENDFACTOR_ONE_MINUS_DST_COLOR, 6
  ffi_const :GPU_BLENDFACTOR_SRC_ALPHA, 7
  ffi_const :GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA, 8
  ffi_const :GPU_BLENDFACTOR_DST_ALPHA, 9
  ffi_const :GPU_BLENDFACTOR_ONE_MINUS_DST_ALPHA, 10
  ffi_const :GPU_BLENDFACTOR_CONSTANT_COLOR, 11
  ffi_const :GPU_BLENDFACTOR_ONE_MINUS_CONSTANT_COLOR, 12
  ffi_const :GPU_BLENDFACTOR_SRC_ALPHA_SATURATE, 13
  ffi_const :GPU_FILTER_NEAREST, 0
  ffi_const :GPU_FILTER_LINEAR, 1
  ffi_const :GPU_SAMPLERMIPMAPMODE_NEAREST, 0
  ffi_const :GPU_SAMPLERMIPMAPMODE_LINEAR, 1
  ffi_const :GPU_SAMPLERADDRESSMODE_REPEAT, 0
  ffi_const :GPU_SAMPLERADDRESSMODE_MIRRORED_REPEAT, 1
  ffi_const :GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE, 2
  ffi_const :GPU_PRESENTMODE_VSYNC, 0
  ffi_const :GPU_PRESENTMODE_IMMEDIATE, 1
  ffi_const :GPU_PRESENTMODE_MAILBOX, 2
  ffi_const :GPU_SWAPCHAINCOMPOSITION_SDR, 0
  ffi_const :GPU_SWAPCHAINCOMPOSITION_SDR_LINEAR, 1
  ffi_const :GPU_SWAPCHAINCOMPOSITION_HDR_EXTENDED_LINEAR, 2
  ffi_const :GPU_SWAPCHAINCOMPOSITION_HDR10_ST2084, 3
  ffi_const :GPU_TEXTUREUSAGE_SAMPLER, 1
  ffi_const :GPU_TEXTUREUSAGE_COLOR_TARGET, 2
  ffi_const :GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET, 4
  ffi_const :GPU_TEXTUREUSAGE_GRAPHICS_STORAGE_READ, 8
  ffi_const :GPU_TEXTUREUSAGE_COMPUTE_STORAGE_READ, 16
  ffi_const :GPU_TEXTUREUSAGE_COMPUTE_STORAGE_WRITE, 32
  ffi_const :GPU_TEXTUREUSAGE_COMPUTE_STORAGE_SIMULTANEOUS_READ_WRITE, 64
  ffi_const :GPU_BUFFERUSAGE_VERTEX, 1
  ffi_const :GPU_BUFFERUSAGE_INDEX, 2
  ffi_const :GPU_BUFFERUSAGE_INDIRECT, 4
  ffi_const :GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ, 8
  ffi_const :GPU_BUFFERUSAGE_COMPUTE_STORAGE_READ, 16
  ffi_const :GPU_BUFFERUSAGE_COMPUTE_STORAGE_WRITE, 32
  ffi_const :GPU_SHADERFORMAT_INVALID, 0
  ffi_const :GPU_SHADERFORMAT_PRIVATE, 1
  ffi_const :GPU_SHADERFORMAT_SPIRV, 2
  ffi_const :GPU_SHADERFORMAT_DXBC, 4
  ffi_const :GPU_SHADERFORMAT_DXIL, 8
  ffi_const :GPU_SHADERFORMAT_MSL, 16
  ffi_const :GPU_SHADERFORMAT_METALLIB, 32
  ffi_const :GPU_COLORCOMPONENT_R, 1
  ffi_const :GPU_COLORCOMPONENT_G, 2
  ffi_const :GPU_COLORCOMPONENT_B, 4
  ffi_const :GPU_COLORCOMPONENT_A, 8
  ffi_const :GPU_TEXTUREFORMAT_INVALID, 0
  ffi_const :GPU_TEXTUREFORMAT_R8G8B8A8_UNORM, 4
  ffi_const :GPU_TEXTUREFORMAT_R8G8B8A8_UNORM_SRGB, 52
  ffi_const :GPU_TEXTUREFORMAT_B8G8R8A8_UNORM, 12
  ffi_const :GPU_TEXTUREFORMAT_B8G8R8A8_UNORM_SRGB, 53
  ffi_const :GPU_TEXTUREFORMAT_R8_UNORM, 2
  ffi_const :GPU_TEXTUREFORMAT_R8G8_UNORM, 3
  ffi_const :GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT, 29
  ffi_const :GPU_TEXTUREFORMAT_R32_FLOAT, 30
  ffi_const :GPU_TEXTUREFORMAT_R32G32_FLOAT, 31
  ffi_const :GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT, 32
  ffi_const :GPU_TEXTUREFORMAT_R32_UINT, 40
  ffi_const :GPU_TEXTUREFORMAT_R10G10B10A2_UNORM, 8
  ffi_const :GPU_TEXTUREFORMAT_D16_UNORM, 58
  ffi_const :GPU_TEXTUREFORMAT_D24_UNORM, 59
  ffi_const :GPU_TEXTUREFORMAT_D32_FLOAT, 60
  ffi_const :GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT, 61
  ffi_const :GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT, 62

  # Device + swapchain. SDL_CreateGPUDevice's format flags are the
  # GPU_SHADERFORMAT_* bits this program can supply shaders in; SDL picks
  # the first backend (Metal / Vulkan / D3D12) that accepts one of them.
  ffi_func :SDL_CreateGPUDevice,              [:uint32, :bool, :str], :ptr
  ffi_func :SDL_DestroyGPUDevice,             [:ptr], :void
  ffi_func :SDL_GetNumGPUDrivers,             [], :int
  ffi_func :SDL_GetGPUDriver,                 [:int], :str
  ffi_func :SDL_GetGPUDeviceDriver,           [:ptr], :str
  ffi_func :SDL_GetGPUShaderFormats,          [:ptr], :uint32
  ffi_func :SDL_GPUSupportsShaderFormats,     [:uint32, :str], :bool
  ffi_func :SDL_ClaimWindowForGPUDevice,      [:ptr, :ptr], :bool
  ffi_func :SDL_ReleaseWindowFromGPUDevice,   [:ptr, :ptr], :void
  ffi_func :SDL_WindowSupportsGPUPresentMode, [:ptr, :ptr, :int], :bool
  ffi_func :SDL_WindowSupportsGPUSwapchainComposition, [:ptr, :ptr, :int], :bool
  ffi_func :SDL_SetGPUSwapchainParameters,    [:ptr, :ptr, :int, :int], :bool
  ffi_func :SDL_SetGPUAllowedFramesInFlight,  [:ptr, :uint32], :bool
  ffi_func :SDL_GetGPUSwapchainTextureFormat, [:ptr, :ptr], :int
  ffi_func :SDL_WaitForGPUSwapchain,          [:ptr, :ptr], :bool
  ffi_func :SDL_WaitForGPUIdle,               [:ptr], :bool
  ffi_func :SDL_GPUTextureSupportsFormat,     [:ptr, :int, :int, :uint32], :bool
  ffi_func :SDL_GPUTextureSupportsSampleCount, [:ptr, :int, :int], :bool
  ffi_func :SDL_GPUTextureFormatTexelBlockSize, [:int], :uint32
  ffi_func :SDL_CalculateGPUTextureFormatSize, [:int, :uint32, :uint32, :uint32], :uint32

  # Resource release / naming — every SDL_ReleaseGPU* takes (device, object).
  ffi_func :SDL_ReleaseGPUTexture,          [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUSampler,          [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUBuffer,           [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUTransferBuffer,   [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUShader,           [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUGraphicsPipeline, [:ptr, :ptr], :void
  ffi_func :SDL_ReleaseGPUComputePipeline,  [:ptr, :ptr], :void
  ffi_func :SDL_SetGPUBufferName,           [:ptr, :ptr, :str], :void
  ffi_func :SDL_SetGPUTextureName,          [:ptr, :ptr, :str], :void

  # Transfer buffers — map returns the CPU-visible pointer the
  # sdl_gpu_write_*/read_* shims below index into.
  ffi_func :SDL_MapGPUTransferBuffer,   [:ptr, :ptr, :bool], :ptr
  ffi_func :SDL_UnmapGPUTransferBuffer, [:ptr, :ptr], :void

  # Command buffers, fences, debug markers.
  ffi_func :SDL_AcquireGPUCommandBuffer,               [:ptr], :ptr
  ffi_func :SDL_SubmitGPUCommandBuffer,                [:ptr], :bool
  ffi_func :SDL_SubmitGPUCommandBufferAndAcquireFence, [:ptr], :ptr
  ffi_func :SDL_CancelGPUCommandBuffer,                [:ptr], :bool
  ffi_func :SDL_QueryGPUFence,                         [:ptr, :ptr], :bool
  ffi_func :SDL_ReleaseGPUFence,                       [:ptr, :ptr], :void
  ffi_func :SDL_GenerateMipmapsForGPUTexture,          [:ptr, :ptr], :void
  ffi_func :SDL_InsertGPUDebugLabel,                   [:ptr, :str], :void
  ffi_func :SDL_PushGPUDebugGroup,                     [:ptr, :str], :void
  ffi_func :SDL_PopGPUDebugGroup,                      [:ptr], :void
  # Raw uniform bytes (an IO::Buffer) — the *_uniform_floats shims below
  # cover the usual all-float case without building a buffer.
  ffi_func :SDL_PushGPUVertexUniformData,   [:ptr, :uint32, :ptr, :uint32], :void
  ffi_func :SDL_PushGPUFragmentUniformData, [:ptr, :uint32, :ptr, :uint32], :void
  ffi_func :SDL_PushGPUComputeUniformData,  [:ptr, :uint32, :ptr, :uint32], :void

  # Render pass (begun by the sdl_gpu_begin_render_pass shim).
  ffi_func :SDL_BindGPUGraphicsPipeline,          [:ptr, :ptr], :void
  ffi_func :SDL_SetGPUStencilReference,           [:ptr, :uint8], :void
  ffi_func :SDL_DrawGPUPrimitives,                [:ptr, :uint32, :uint32, :uint32, :uint32], :void
  ffi_func :SDL_DrawGPUIndexedPrimitives,         [:ptr, :uint32, :uint32, :uint32, :int32, :uint32], :void
  ffi_func :SDL_DrawGPUPrimitivesIndirect,        [:ptr, :ptr, :uint32, :uint32], :void
  ffi_func :SDL_DrawGPUIndexedPrimitivesIndirect, [:ptr, :ptr, :uint32, :uint32], :void
  ffi_func :SDL_EndGPURenderPass,                 [:ptr], :void

  # Compute pass (begun by the sdl_gpu_begin_compute_pass shim).
  ffi_func :SDL_BindGPUComputePipeline,     [:ptr, :ptr], :void
  ffi_func :SDL_DispatchGPUCompute,         [:ptr, :uint32, :uint32, :uint32], :void
  ffi_func :SDL_DispatchGPUComputeIndirect, [:ptr, :ptr, :uint32], :void
  ffi_func :SDL_EndGPUComputePass,          [:ptr], :void

  # Copy pass.
  ffi_func :SDL_BeginGPUCopyPass, [:ptr], :ptr
  ffi_func :SDL_EndGPUCopyPass,   [:ptr], :void

  # Shim functions (see sdl/gpu_shim.c) — struct-building wrappers.
  # Shader/compute `code` is :binstr so SPIR-V / metallib bytes with
  # embedded NULs pass intact; its length goes in the :size_t after it.
  ffi_func :sdl_gpu_create_shader,
    [:ptr, :binstr, :size_t, :str, :int, :int, :int, :int, :int, :int], :ptr
  ffi_func :sdl_gpu_create_compute_pipeline,
    [:ptr, :binstr, :size_t, :str, :int, :int, :int, :int, :int, :int, :int, :int, :int, :int], :ptr
  ffi_func :sdl_gpu_create_buffer,          [:ptr, :int, :int], :ptr
  ffi_func :sdl_gpu_create_transfer_buffer, [:ptr, :int, :int], :ptr
  ffi_func :sdl_gpu_create_texture,         [:ptr, :int, :int, :int, :int, :int, :int, :int, :int], :ptr
  ffi_func :sdl_gpu_create_sampler,         [:ptr, :int, :int, :int, :int, :int, :int, :double], :ptr
  ffi_func :sdl_gpu_texture_from_surface,   [:ptr, :ptr, :int], :ptr

  # Graphics pipeline descriptor — built one call at a time, then created.
  ffi_func :sdl_gpu_pipeline_desc_new,              [:ptr, :ptr], :ptr
  ffi_func :sdl_gpu_pipeline_desc_free,             [:ptr], :void
  ffi_func :sdl_gpu_pipeline_desc_vertex_buffer,    [:ptr, :int, :int, :int, :int], :int
  ffi_func :sdl_gpu_pipeline_desc_vertex_attribute, [:ptr, :int, :int, :int, :int], :int
  ffi_func :sdl_gpu_pipeline_desc_color_target,     [:ptr, :int], :int
  ffi_func :sdl_gpu_pipeline_desc_color_blend,      [:ptr, :int, :int, :int, :int, :int, :int, :int], :int
  ffi_func :sdl_gpu_pipeline_desc_color_write_mask, [:ptr, :int, :int], :int
  ffi_func :sdl_gpu_pipeline_desc_primitive,        [:ptr, :int], :void
  ffi_func :sdl_gpu_pipeline_desc_rasterizer,       [:ptr, :int, :int, :int], :void
  ffi_func :sdl_gpu_pipeline_desc_depth,            [:ptr, :int, :int, :int, :int], :void
  ffi_func :sdl_gpu_pipeline_desc_sample_count,     [:ptr, :int], :void
  ffi_func :sdl_gpu_create_graphics_pipeline,       [:ptr, :ptr], :ptr

  # Mapped transfer-buffer access: (mapped_ptr, byte_offset, values, count)
  # writes, (mapped_ptr, byte_offset, element_index) reads.
  ffi_func :sdl_gpu_write_f32,   [:ptr, :int, :float_array, :size_t], :void
  ffi_func :sdl_gpu_write_u32,   [:ptr, :int, :int_array, :size_t], :void
  ffi_func :sdl_gpu_write_u16,   [:ptr, :int, :int_array, :size_t], :void
  ffi_func :sdl_gpu_write_u8,    [:ptr, :int, :int_array, :size_t], :void
  ffi_func :sdl_gpu_write_bytes, [:ptr, :int, :binstr, :size_t], :void
  ffi_func :sdl_gpu_read_f32,    [:ptr, :int, :int], :double
  ffi_func :sdl_gpu_read_u32,    [:ptr, :int, :int], :long
  ffi_func :sdl_gpu_read_u16,    [:ptr, :int, :int], :int
  ffi_func :sdl_gpu_read_u8,     [:ptr, :int, :int], :int

  # Copy-pass transfers.
  ffi_func :sdl_gpu_upload_to_buffer,       [:ptr, :ptr, :int, :ptr, :int, :int, :int], :void
  ffi_func :sdl_gpu_download_from_buffer,   [:ptr, :ptr, :int, :int, :ptr, :int], :void
  ffi_func :sdl_gpu_copy_buffer_to_buffer,  [:ptr, :ptr, :int, :ptr, :int, :int, :int], :void
  ffi_func :sdl_gpu_upload_to_texture,
    [:ptr, :ptr, :int, :int, :int, :ptr, :int, :int, :int, :int, :int, :int, :int, :int, :int], :void
  ffi_func :sdl_gpu_download_from_texture,
    [:ptr, :ptr, :int, :int, :int, :int, :int, :int, :int, :int, :ptr, :int, :int, :int], :void

  # Swapchain acquire (blocks until a texture is ready). A nil return is
  # either "nothing to draw into this frame" or a failure;
  # sdl_gpu_swapchain_error tells them apart.
  ffi_func :sdl_gpu_acquire_swapchain_texture, [:ptr, :ptr], :ptr
  ffi_func :sdl_gpu_swapchain_width,           [], :int
  ffi_func :sdl_gpu_swapchain_height,          [], :int
  ffi_func :sdl_gpu_swapchain_error,           [], :int

  # Uniforms as a flat Array<Float> (narrowed to 32-bit floats C-side).
  ffi_func :sdl_gpu_push_vertex_uniform_floats,   [:ptr, :int, :float_array, :size_t], :int
  ffi_func :sdl_gpu_push_fragment_uniform_floats, [:ptr, :int, :float_array, :size_t], :int
  ffi_func :sdl_gpu_push_compute_uniform_floats,  [:ptr, :int, :float_array, :size_t], :int

  # Render pass begin + struct-taking state/binding calls.
  ffi_func :sdl_gpu_begin_render_pass,
    [:ptr, :ptr, :int, :int, :double, :double, :double, :double, :int, :ptr, :int, :int, :double, :int], :ptr
  ffi_func :sdl_gpu_set_viewport,                 [:ptr, :double, :double, :double, :double, :double, :double], :void
  ffi_func :sdl_gpu_set_scissor,                  [:ptr, :int, :int, :int, :int], :void
  ffi_func :sdl_gpu_set_blend_constants,          [:ptr, :double, :double, :double, :double], :void
  ffi_func :sdl_gpu_bind_vertex_buffer,           [:ptr, :int, :ptr, :int], :void
  ffi_func :sdl_gpu_bind_index_buffer,            [:ptr, :ptr, :int, :int], :void
  ffi_func :sdl_gpu_bind_vertex_sampler,          [:ptr, :int, :ptr, :ptr], :void
  ffi_func :sdl_gpu_bind_fragment_sampler,        [:ptr, :int, :ptr, :ptr], :void
  ffi_func :sdl_gpu_bind_vertex_storage_buffer,   [:ptr, :int, :ptr], :void
  ffi_func :sdl_gpu_bind_fragment_storage_buffer, [:ptr, :int, :ptr], :void

  # Compute pass begin + bindings.
  ffi_func :sdl_gpu_begin_compute_pass,           [:ptr, :ptr, :int, :ptr, :int], :ptr
  ffi_func :sdl_gpu_bind_compute_storage_buffer,  [:ptr, :int, :ptr], :void
  ffi_func :sdl_gpu_bind_compute_storage_texture, [:ptr, :int, :ptr], :void
  ffi_func :sdl_gpu_bind_compute_sampler,         [:ptr, :int, :ptr, :ptr], :void

  ffi_func :sdl_gpu_wait_for_fence, [:ptr, :ptr], :int
end
