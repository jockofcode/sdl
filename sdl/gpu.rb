module SDL
  # SDL3's GPU API: modern explicit 3D (and compute) on Metal, Vulkan or
  # Direct3D 12, whichever the platform has. A window drawn this way uses a
  # GPU::Device instead of an SDL::Renderer, so don't create both for the
  # same window.
  #
  #   SDL::GPU::Screen.open("Cube", width: 800, height: 600) do |window, device|
  #     vs = SDL::GPU::Shader.new(device, VS_SOURCE, stage: :vertex, format: :msl,
  #                               entrypoint: "vs_main", uniform_buffers: 1)
  #     ...
  #     cmd = device.command_buffer
  #     target = cmd.swapchain_texture(window)
  #     if target
  #       cmd.render_pass(target, clear: [0.1, 0.1, 0.15, 1.0]) do |pass|
  #         pass.bind_pipeline(pipeline)
  #         pass.bind_vertex_buffer(vbuf)
  #         pass.draw(36)
  #       end
  #     end
  #     cmd.submit
  #   end
  #
  # Shaders are not cross-compiled: hand each Shader the code for whichever
  # backend the device picked (device.shader_formats / device.supports?).
  # MSL source text works on macOS with no offline compile step; Vulkan
  # wants SPIR-V bytes, D3D12 DXIL bytes. The resource-binding order each
  # format expects is documented on SDL_CreateGPUShader in SDL_gpu.h.
  #
  # Every enum-like argument is a Symbol from the tables below. Flag
  # arguments (texture/buffer usage, shader formats) take an Array of them.
  # Every float argument must be a Float (1.0, not 1) — see Renderer's
  # draw_point comment for why an Integer there becomes garbage.
  module GPU
    SHADER_FORMATS = {
      spirv: LibSDL::GPU_SHADERFORMAT_SPIRV,
      dxbc: LibSDL::GPU_SHADERFORMAT_DXBC,
      dxil: LibSDL::GPU_SHADERFORMAT_DXIL,
      msl: LibSDL::GPU_SHADERFORMAT_MSL,
      metallib: LibSDL::GPU_SHADERFORMAT_METALLIB,
    }.freeze

    SHADER_STAGES = {
      vertex: LibSDL::GPU_SHADERSTAGE_VERTEX,
      fragment: LibSDL::GPU_SHADERSTAGE_FRAGMENT,
    }.freeze

    TEXTURE_FORMATS = {
      invalid: LibSDL::GPU_TEXTUREFORMAT_INVALID,
      rgba8: LibSDL::GPU_TEXTUREFORMAT_R8G8B8A8_UNORM,
      rgba8_srgb: LibSDL::GPU_TEXTUREFORMAT_R8G8B8A8_UNORM_SRGB,
      bgra8: LibSDL::GPU_TEXTUREFORMAT_B8G8R8A8_UNORM,
      bgra8_srgb: LibSDL::GPU_TEXTUREFORMAT_B8G8R8A8_UNORM_SRGB,
      r8: LibSDL::GPU_TEXTUREFORMAT_R8_UNORM,
      rg8: LibSDL::GPU_TEXTUREFORMAT_R8G8_UNORM,
      rgb10a2: LibSDL::GPU_TEXTUREFORMAT_R10G10B10A2_UNORM,
      rgba16f: LibSDL::GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT,
      r32f: LibSDL::GPU_TEXTUREFORMAT_R32_FLOAT,
      rg32f: LibSDL::GPU_TEXTUREFORMAT_R32G32_FLOAT,
      rgba32f: LibSDL::GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT,
      r32u: LibSDL::GPU_TEXTUREFORMAT_R32_UINT,
      d16: LibSDL::GPU_TEXTUREFORMAT_D16_UNORM,
      d24: LibSDL::GPU_TEXTUREFORMAT_D24_UNORM,
      d32f: LibSDL::GPU_TEXTUREFORMAT_D32_FLOAT,
      d24s8: LibSDL::GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT,
      d32fs8: LibSDL::GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT,
    }.freeze

    TEXTURE_TYPES = {
      texture_2d: LibSDL::GPU_TEXTURETYPE_2D,
      texture_2d_array: LibSDL::GPU_TEXTURETYPE_2D_ARRAY,
      texture_3d: LibSDL::GPU_TEXTURETYPE_3D,
      cube: LibSDL::GPU_TEXTURETYPE_CUBE,
      cube_array: LibSDL::GPU_TEXTURETYPE_CUBE_ARRAY,
    }.freeze

    TEXTURE_USAGE = {
      sampler: LibSDL::GPU_TEXTUREUSAGE_SAMPLER,
      color_target: LibSDL::GPU_TEXTUREUSAGE_COLOR_TARGET,
      depth_stencil_target: LibSDL::GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET,
      graphics_storage_read: LibSDL::GPU_TEXTUREUSAGE_GRAPHICS_STORAGE_READ,
      compute_storage_read: LibSDL::GPU_TEXTUREUSAGE_COMPUTE_STORAGE_READ,
      compute_storage_write: LibSDL::GPU_TEXTUREUSAGE_COMPUTE_STORAGE_WRITE,
      compute_storage_read_write: LibSDL::GPU_TEXTUREUSAGE_COMPUTE_STORAGE_SIMULTANEOUS_READ_WRITE,
    }.freeze

    BUFFER_USAGE = {
      vertex: LibSDL::GPU_BUFFERUSAGE_VERTEX,
      index: LibSDL::GPU_BUFFERUSAGE_INDEX,
      indirect: LibSDL::GPU_BUFFERUSAGE_INDIRECT,
      graphics_storage_read: LibSDL::GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ,
      compute_storage_read: LibSDL::GPU_BUFFERUSAGE_COMPUTE_STORAGE_READ,
      compute_storage_write: LibSDL::GPU_BUFFERUSAGE_COMPUTE_STORAGE_WRITE,
    }.freeze

    VERTEX_FORMATS = {
      int: LibSDL::GPU_VERTEXELEMENTFORMAT_INT,
      int2: LibSDL::GPU_VERTEXELEMENTFORMAT_INT2,
      int3: LibSDL::GPU_VERTEXELEMENTFORMAT_INT3,
      int4: LibSDL::GPU_VERTEXELEMENTFORMAT_INT4,
      uint: LibSDL::GPU_VERTEXELEMENTFORMAT_UINT,
      uint2: LibSDL::GPU_VERTEXELEMENTFORMAT_UINT2,
      uint3: LibSDL::GPU_VERTEXELEMENTFORMAT_UINT3,
      uint4: LibSDL::GPU_VERTEXELEMENTFORMAT_UINT4,
      float: LibSDL::GPU_VERTEXELEMENTFORMAT_FLOAT,
      float2: LibSDL::GPU_VERTEXELEMENTFORMAT_FLOAT2,
      float3: LibSDL::GPU_VERTEXELEMENTFORMAT_FLOAT3,
      float4: LibSDL::GPU_VERTEXELEMENTFORMAT_FLOAT4,
      byte2: LibSDL::GPU_VERTEXELEMENTFORMAT_BYTE2,
      byte4: LibSDL::GPU_VERTEXELEMENTFORMAT_BYTE4,
      ubyte2: LibSDL::GPU_VERTEXELEMENTFORMAT_UBYTE2,
      ubyte4: LibSDL::GPU_VERTEXELEMENTFORMAT_UBYTE4,
      byte2_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_BYTE2_NORM,
      byte4_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_BYTE4_NORM,
      ubyte2_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_UBYTE2_NORM,
      ubyte4_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_UBYTE4_NORM,
      short2: LibSDL::GPU_VERTEXELEMENTFORMAT_SHORT2,
      short4: LibSDL::GPU_VERTEXELEMENTFORMAT_SHORT4,
      ushort2: LibSDL::GPU_VERTEXELEMENTFORMAT_USHORT2,
      ushort4: LibSDL::GPU_VERTEXELEMENTFORMAT_USHORT4,
      short2_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_SHORT2_NORM,
      short4_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_SHORT4_NORM,
      ushort2_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_USHORT2_NORM,
      ushort4_norm: LibSDL::GPU_VERTEXELEMENTFORMAT_USHORT4_NORM,
      half2: LibSDL::GPU_VERTEXELEMENTFORMAT_HALF2,
      half4: LibSDL::GPU_VERTEXELEMENTFORMAT_HALF4,
    }.freeze

    PRIMITIVES = {
      triangle_list: LibSDL::GPU_PRIMITIVETYPE_TRIANGLELIST,
      triangle_strip: LibSDL::GPU_PRIMITIVETYPE_TRIANGLESTRIP,
      line_list: LibSDL::GPU_PRIMITIVETYPE_LINELIST,
      line_strip: LibSDL::GPU_PRIMITIVETYPE_LINESTRIP,
      point_list: LibSDL::GPU_PRIMITIVETYPE_POINTLIST,
    }.freeze

    FILL_MODES = {fill: LibSDL::GPU_FILLMODE_FILL, line: LibSDL::GPU_FILLMODE_LINE}.freeze

    CULL_MODES = {
      none: LibSDL::GPU_CULLMODE_NONE,
      front: LibSDL::GPU_CULLMODE_FRONT,
      back: LibSDL::GPU_CULLMODE_BACK,
    }.freeze

    FRONT_FACES = {
      ccw: LibSDL::GPU_FRONTFACE_COUNTER_CLOCKWISE,
      cw: LibSDL::GPU_FRONTFACE_CLOCKWISE,
    }.freeze

    COMPARE_OPS = {
      never: LibSDL::GPU_COMPAREOP_NEVER,
      less: LibSDL::GPU_COMPAREOP_LESS,
      equal: LibSDL::GPU_COMPAREOP_EQUAL,
      less_or_equal: LibSDL::GPU_COMPAREOP_LESS_OR_EQUAL,
      greater: LibSDL::GPU_COMPAREOP_GREATER,
      not_equal: LibSDL::GPU_COMPAREOP_NOT_EQUAL,
      greater_or_equal: LibSDL::GPU_COMPAREOP_GREATER_OR_EQUAL,
      always: LibSDL::GPU_COMPAREOP_ALWAYS,
    }.freeze

    FILTERS = {nearest: LibSDL::GPU_FILTER_NEAREST, linear: LibSDL::GPU_FILTER_LINEAR}.freeze

    MIPMAP_MODES = {
      nearest: LibSDL::GPU_SAMPLERMIPMAPMODE_NEAREST,
      linear: LibSDL::GPU_SAMPLERMIPMAPMODE_LINEAR,
    }.freeze

    ADDRESS_MODES = {
      repeat: LibSDL::GPU_SAMPLERADDRESSMODE_REPEAT,
      mirrored_repeat: LibSDL::GPU_SAMPLERADDRESSMODE_MIRRORED_REPEAT,
      clamp: LibSDL::GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE,
    }.freeze

    PRESENT_MODES = {
      vsync: LibSDL::GPU_PRESENTMODE_VSYNC,
      immediate: LibSDL::GPU_PRESENTMODE_IMMEDIATE,
      mailbox: LibSDL::GPU_PRESENTMODE_MAILBOX,
    }.freeze

    SWAPCHAIN_COMPOSITIONS = {
      sdr: LibSDL::GPU_SWAPCHAINCOMPOSITION_SDR,
      sdr_linear: LibSDL::GPU_SWAPCHAINCOMPOSITION_SDR_LINEAR,
      hdr_extended_linear: LibSDL::GPU_SWAPCHAINCOMPOSITION_HDR_EXTENDED_LINEAR,
      hdr10: LibSDL::GPU_SWAPCHAINCOMPOSITION_HDR10_ST2084,
    }.freeze

    LOAD_OPS = {
      load: LibSDL::GPU_LOADOP_LOAD,
      clear: LibSDL::GPU_LOADOP_CLEAR,
      dont_care: LibSDL::GPU_LOADOP_DONT_CARE,
    }.freeze

    STORE_OPS = {
      store: LibSDL::GPU_STOREOP_STORE,
      dont_care: LibSDL::GPU_STOREOP_DONT_CARE,
    }.freeze

    INDEX_SIZES = {
      uint16: LibSDL::GPU_INDEXELEMENTSIZE_16BIT,
      uint32: LibSDL::GPU_INDEXELEMENTSIZE_32BIT,
    }.freeze

    # Name of every GPU driver compiled into SDL ("metal", "vulkan", ...).
    def self.drivers
      names = []
      i = 0
      n = LibSDL.SDL_GetNumGPUDrivers
      while i < n
        names << LibSDL.SDL_GetGPUDriver(i)
        i += 1
      end
      names
    end

    # ORs a list of flag symbols together through one of the tables above.
    def self.flags(table, names)
      bits = 0
      names.each { |name| bits |= table.fetch(name) }
      bits
    end

    # TEXTURE_FORMATS' symbol for a raw SDL_GPUTextureFormat value, or
    # :unknown for a format outside the curated table.
    def self.texture_format_name(value)
      found = :unknown
      TEXTURE_FORMATS.each { |name, v| found = name if v == value }
      found
    end

    # Opens a window with a GPU device claimed for it, yields both, then
    # tears everything down — the GPU counterpart of SDL::Screen.open.
    # Yields nothing (returns nil) if no device could be created for any of
    # the given shader formats; SDL::Log says why.
    class Screen
      def self.open(title, width: 800, height: 600, flags: LibSDL::WINDOW_RESIZABLE,
                    shader_formats: [:msl, :spirv, :dxil], debug: false,
                    present_mode: :vsync)
        init_flags = LibSDL::INIT_VIDEO | LibSDL::INIT_GAMEPAD | LibSDL::INIT_AUDIO
        unless LibSDL.SDL_Init(init_flags)
          Log.write("SDL_Init failed: #{LibSDL.SDL_GetError}")
          return
        end

        device = Device.new(shader_formats: shader_formats, debug: debug)
        unless device.ok?
          LibSDL.SDL_Quit
          return
        end

        window = Window.new(title, width: width, height: height, flags: flags)
        device.claim_window(window)
        device.set_swapchain(window, present_mode: present_mode) if present_mode != :vsync

        begin
          yield window, device
        ensure
          device.wait_idle
          device.release_window(window)
          window.close
          device.close
          LibSDL.SDL_Quit
          Log.write("SDL_Quit: done")
          Log.close
        end
      end
    end

    class Device
      attr_reader :ptr

      # shader_formats: the formats this program can hand Shader.new —
      # SDL picks the first backend that takes one of them. debug: turns
      # on the backend's validation layer (slow; development only).
      # name: force a driver ("metal", "vulkan", "direct3d12"); nil picks.
      def initialize(shader_formats: [:msl, :spirv, :dxil], debug: false, name: nil)
        bits = GPU.flags(SHADER_FORMATS, shader_formats)
        @ptr = LibSDL.SDL_CreateGPUDevice(bits, debug, name)
        Log.write("SDL_CreateGPUDevice: #{@ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : driver}")
      end

      def ok?
        @ptr != nil
      end

      # "metal", "vulkan", "direct3d12", ...
      def driver
        LibSDL.SDL_GetGPUDeviceDriver(@ptr)
      end

      # The SHADER_FORMATS symbols this device accepts.
      def shader_formats
        bits = LibSDL.SDL_GetGPUShaderFormats(@ptr)
        list = []
        SHADER_FORMATS.each { |name, bit| list << name if bits & bit != 0 }
        list
      end

      def supports?(shader_format)
        shader_formats.include?(shader_format)
      end

      def texture_format_supported?(format, usage: [:sampler], type: :texture_2d)
        LibSDL.SDL_GPUTextureSupportsFormat(@ptr, TEXTURE_FORMATS.fetch(format),
          TEXTURE_TYPES.fetch(type), GPU.flags(TEXTURE_USAGE, usage))
      end

      # Hands the window's surface to this device; it then presents
      # through swapchain textures acquired from command buffers.
      def claim_window(window)
        ok = LibSDL.SDL_ClaimWindowForGPUDevice(@ptr, window.ptr)
        Log.write("SDL_ClaimWindowForGPUDevice: #{ok ? "ok" : LibSDL.SDL_GetError}")
        ok
      end

      def release_window(window)
        LibSDL.SDL_ReleaseWindowFromGPUDevice(@ptr, window.ptr)
      end

      # The format a pipeline drawing into this window's swapchain must
      # declare for its color target (a TEXTURE_FORMATS symbol).
      def swapchain_format(window)
        GPU.texture_format_name(LibSDL.SDL_GetGPUSwapchainTextureFormat(@ptr, window.ptr))
      end

      # present_mode: :vsync (always available), :immediate or :mailbox.
      # composition: :sdr (default), :sdr_linear, :hdr_extended_linear, :hdr10.
      def set_swapchain(window, present_mode: :vsync, composition: :sdr)
        LibSDL.SDL_SetGPUSwapchainParameters(@ptr, window.ptr,
          SWAPCHAIN_COMPOSITIONS.fetch(composition), PRESENT_MODES.fetch(present_mode))
      end

      def present_mode_supported?(window, mode)
        LibSDL.SDL_WindowSupportsGPUPresentMode(@ptr, window.ptr, PRESENT_MODES.fetch(mode))
      end

      def frames_in_flight=(n)
        LibSDL.SDL_SetGPUAllowedFramesInFlight(@ptr, n)
      end

      def wait_idle
        LibSDL.SDL_WaitForGPUIdle(@ptr)
      end

      # A new command buffer to record this frame's passes into. Every one
      # acquired must be submitted (or canceled).
      def command_buffer
        CommandBuffer.new(self, LibSDL.SDL_AcquireGPUCommandBuffer(@ptr))
      end

      def close
        LibSDL.SDL_DestroyGPUDevice(@ptr)
        Log.write("SDL_DestroyGPUDevice: done")
      end
    end

    # A vertex or fragment shader. `code` is MSL source text, or SPIR-V /
    # DXIL / metallib bytes (a binary String, e.g. File.binread). The
    # counts must match the resources the shader actually declares.
    class Shader
      attr_reader :ptr

      def initialize(device, code, stage:, format: :msl, entrypoint: "main",
                     samplers: 0, storage_textures: 0, storage_buffers: 0, uniform_buffers: 0)
        @device = device
        @ptr = LibSDL.sdl_gpu_create_shader(device.ptr, code, code.bytesize, entrypoint,
          SHADER_FORMATS.fetch(format), SHADER_STAGES.fetch(stage),
          samplers, storage_textures, storage_buffers, uniform_buffers)
        Log.write("SDL_CreateGPUShader(#{entrypoint}): #{@ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
      end

      def ok?
        @ptr != nil
      end

      # Shaders may be released as soon as every pipeline using them exists.
      def close
        LibSDL.SDL_ReleaseGPUShader(@device.ptr, @ptr)
      end
    end

    # Accumulates a graphics pipeline's fixed-function state; see
    # GraphicsPipeline.build. Defaults: triangle list, filled, no culling,
    # counter-clockwise front faces, no depth target.
    class PipelineDescriptor
      attr_reader :ptr

      def initialize(vertex_shader, fragment_shader)
        @ptr = LibSDL.sdl_gpu_pipeline_desc_new(vertex_shader.ptr, fragment_shader.ptr)
        @fill = :fill
        @cull = :none
        @front_face = :ccw
      end

      # Declares vertex buffer `slot`: `pitch` bytes per vertex (or per
      # instance, with per_instance: true).
      def vertex_buffer(slot = 0, pitch:, per_instance: false)
        rate = per_instance ? LibSDL::GPU_VERTEXINPUTRATE_INSTANCE : LibSDL::GPU_VERTEXINPUTRATE_VERTEX
        LibSDL.sdl_gpu_pipeline_desc_vertex_buffer(@ptr, slot, pitch, rate, 0) == 1
      end

      # Shader input `location` reads `format` (a VERTEX_FORMATS symbol)
      # at `offset` bytes into each element of vertex buffer `buffer`.
      def attribute(location, format, offset: 0, buffer: 0)
        LibSDL.sdl_gpu_pipeline_desc_vertex_attribute(@ptr, location, buffer,
          VERTEX_FORMATS.fetch(format), offset) == 1
      end

      # Adds a color target of `format` (usually device.swapchain_format(window)).
      # blend: :none, :alpha (straight alpha), :premultiplied or :additive.
      # Returns the target's index.
      def color_target(format, blend: :none)
        index = LibSDL.sdl_gpu_pipeline_desc_color_target(@ptr, TEXTURE_FORMATS.fetch(format))
        if blend == :alpha
          blend_target(index, :src_alpha, :one_minus_src_alpha, :one, :one_minus_src_alpha)
        elsif blend == :premultiplied
          blend_target(index, :one, :one_minus_src_alpha, :one, :one_minus_src_alpha)
        elsif blend == :additive
          blend_target(index, :src_alpha, :one, :one, :one)
        end
        index
      end

      BLEND_FACTORS = {
        zero: LibSDL::GPU_BLENDFACTOR_ZERO,
        one: LibSDL::GPU_BLENDFACTOR_ONE,
        src_color: LibSDL::GPU_BLENDFACTOR_SRC_COLOR,
        one_minus_src_color: LibSDL::GPU_BLENDFACTOR_ONE_MINUS_SRC_COLOR,
        dst_color: LibSDL::GPU_BLENDFACTOR_DST_COLOR,
        one_minus_dst_color: LibSDL::GPU_BLENDFACTOR_ONE_MINUS_DST_COLOR,
        src_alpha: LibSDL::GPU_BLENDFACTOR_SRC_ALPHA,
        one_minus_src_alpha: LibSDL::GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA,
        dst_alpha: LibSDL::GPU_BLENDFACTOR_DST_ALPHA,
        one_minus_dst_alpha: LibSDL::GPU_BLENDFACTOR_ONE_MINUS_DST_ALPHA,
        constant_color: LibSDL::GPU_BLENDFACTOR_CONSTANT_COLOR,
        one_minus_constant_color: LibSDL::GPU_BLENDFACTOR_ONE_MINUS_CONSTANT_COLOR,
        src_alpha_saturate: LibSDL::GPU_BLENDFACTOR_SRC_ALPHA_SATURATE,
      }.freeze

      BLEND_OPS = {
        add: LibSDL::GPU_BLENDOP_ADD,
        subtract: LibSDL::GPU_BLENDOP_SUBTRACT,
        reverse_subtract: LibSDL::GPU_BLENDOP_REVERSE_SUBTRACT,
        min: LibSDL::GPU_BLENDOP_MIN,
        max: LibSDL::GPU_BLENDOP_MAX,
      }.freeze

      # Full control over color target `index`'s blend equation.
      def blend_target(index, src_color, dst_color, src_alpha, dst_alpha,
                       color_op: :add, alpha_op: :add)
        LibSDL.sdl_gpu_pipeline_desc_color_blend(@ptr, index,
          BLEND_FACTORS.fetch(src_color), BLEND_FACTORS.fetch(dst_color), BLEND_OPS.fetch(color_op),
          BLEND_FACTORS.fetch(src_alpha), BLEND_FACTORS.fetch(dst_alpha), BLEND_OPS.fetch(alpha_op)) == 1
      end

      # Restricts which channels target `index` writes: any of :r, :g, :b, :a.
      def write_mask(index, channels)
        mask = 0
        channels.each do |c|
          mask |= LibSDL::GPU_COLORCOMPONENT_R if c == :r
          mask |= LibSDL::GPU_COLORCOMPONENT_G if c == :g
          mask |= LibSDL::GPU_COLORCOMPONENT_B if c == :b
          mask |= LibSDL::GPU_COLORCOMPONENT_A if c == :a
        end
        LibSDL.sdl_gpu_pipeline_desc_color_write_mask(@ptr, index, mask) == 1
      end

      def primitive(type)
        LibSDL.sdl_gpu_pipeline_desc_primitive(@ptr, PRIMITIVES.fetch(type))
      end

      # :none, :front or :back; front_face: :ccw (default) or :cw.
      def cull(mode, front_face: :ccw)
        @cull = mode
        @front_face = front_face
        apply_rasterizer
      end

      # :fill (default) or :line (wireframe).
      def fill(mode)
        @fill = mode
        apply_rasterizer
      end

      # Adds a depth target of `format` (:d16, :d24, :d32f, ...). The
      # render pass must then be given a depth texture of the same format.
      def depth(format, test: true, write: true, compare: :less)
        LibSDL.sdl_gpu_pipeline_desc_depth(@ptr, TEXTURE_FORMATS.fetch(format),
          test ? 1 : 0, write ? 1 : 0, COMPARE_OPS.fetch(compare))
      end

      # MSAA sample count: 1, 2, 4 or 8.
      def samples(count)
        LibSDL.sdl_gpu_pipeline_desc_sample_count(@ptr, GPU.sample_count(count))
      end

      def close
        LibSDL.sdl_gpu_pipeline_desc_free(@ptr)
      end

      private

      def apply_rasterizer
        LibSDL.sdl_gpu_pipeline_desc_rasterizer(@ptr, FILL_MODES.fetch(@fill),
          CULL_MODES.fetch(@cull), FRONT_FACES.fetch(@front_face))
      end
    end

    def self.sample_count(count)
      return LibSDL::GPU_SAMPLECOUNT_2 if count == 2
      return LibSDL::GPU_SAMPLECOUNT_4 if count == 4
      return LibSDL::GPU_SAMPLECOUNT_8 if count == 8
      LibSDL::GPU_SAMPLECOUNT_1
    end

    class GraphicsPipeline
      attr_reader :ptr

      # Yields a PipelineDescriptor to configure, then creates the pipeline:
      #
      #   pipeline = SDL::GPU::GraphicsPipeline.build(device, vs, fs) do |p|
      #     p.vertex_buffer(0, pitch: 24)
      #     p.attribute(0, :float3, offset: 0)
      #     p.attribute(1, :float3, offset: 12)
      #     p.color_target(device.swapchain_format(window))
      #     p.depth(:d16)
      #     p.cull(:back)
      #   end
      def self.build(device, vertex_shader, fragment_shader)
        desc = PipelineDescriptor.new(vertex_shader, fragment_shader)
        yield desc
        ptr = LibSDL.sdl_gpu_create_graphics_pipeline(device.ptr, desc.ptr)
        Log.write("SDL_CreateGPUGraphicsPipeline: #{ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
        desc.close
        new(device, ptr)
      end

      def initialize(device, ptr)
        @device = device
        @ptr = ptr
      end

      def ok?
        @ptr != nil
      end

      def close
        LibSDL.SDL_ReleaseGPUGraphicsPipeline(@device.ptr, @ptr)
      end
    end

    # A compute shader plus its resource layout. `threads` is the
    # threadgroup size the shader declares ([x, y, z]).
    class ComputePipeline
      attr_reader :ptr

      def initialize(device, code, format: :msl, entrypoint: "main", threads: [1, 1, 1],
                     samplers: 0, readonly_storage_textures: 0, readonly_storage_buffers: 0,
                     readwrite_storage_textures: 0, readwrite_storage_buffers: 0, uniform_buffers: 0)
        @device = device
        @ptr = LibSDL.sdl_gpu_create_compute_pipeline(device.ptr, code, code.bytesize, entrypoint,
          SHADER_FORMATS.fetch(format), samplers,
          readonly_storage_textures, readonly_storage_buffers,
          readwrite_storage_textures, readwrite_storage_buffers, uniform_buffers,
          threads[0], threads[1], threads[2])
        Log.write("SDL_CreateGPUComputePipeline(#{entrypoint}): #{@ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
      end

      def ok?
        @ptr != nil
      end

      def close
        LibSDL.SDL_ReleaseGPUComputePipeline(@device.ptr, @ptr)
      end
    end

    # GPU-resident memory: vertices, indices, storage data. Filled via a
    # TransferBuffer + copy pass, or in one step with Buffer.from_floats /
    # Buffer.from_indices.
    class Buffer
      attr_reader :ptr, :size

      def initialize(device, size, usage: [:vertex])
        @device = device
        @size = size
        @ptr = LibSDL.sdl_gpu_create_buffer(device.ptr, GPU.flags(BUFFER_USAGE, usage), size)
        Log.write("SDL_CreateGPUBuffer(#{size}): #{@ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
      end

      # A buffer holding `values` as 32-bit floats, uploaded and submitted
      # immediately (the upload finishes before any later submit runs).
      def self.from_floats(device, values, usage: [:vertex])
        size = values.length * 4
        buffer = new(device, size, usage: usage)
        staging = TransferBuffer.new(device, size)
        staging.write_floats(values)
        buffer.upload_from(staging)
        staging.close
        buffer
      end

      # An index buffer: `values` as uint16 (or uint32 with size: :uint32).
      def self.from_indices(device, values, size: :uint16)
        width = size == :uint32 ? 4 : 2
        bytes = values.length * width
        buffer = new(device, bytes, usage: [:index])
        staging = TransferBuffer.new(device, bytes)
        if width == 4
          staging.write_u32(values)
        else
          staging.write_u16(values)
        end
        buffer.upload_from(staging)
        staging.close
        buffer
      end

      # Copies all of `staging` (an upload TransferBuffer at least this
      # buffer's size) into this buffer on its own submitted command buffer.
      def upload_from(staging)
        cmd = @device.command_buffer
        cmd.copy_pass { |copy| copy.upload_buffer(staging, self) }
        cmd.submit
      end

      def name=(text)
        LibSDL.SDL_SetGPUBufferName(@device.ptr, @ptr, text)
      end

      def close
        LibSDL.SDL_ReleaseGPUBuffer(@device.ptr, @ptr)
      end
    end

    # CPU-visible staging memory for moving data to (upload) or from
    # (download: true) the GPU. The write_*/read_* helpers map, copy and
    # unmap in one call; offsets are in bytes.
    class TransferBuffer
      attr_reader :ptr, :size

      def initialize(device, size, download: false)
        @device = device
        @size = size
        usage = download ? LibSDL::GPU_TRANSFERBUFFERUSAGE_DOWNLOAD : LibSDL::GPU_TRANSFERBUFFERUSAGE_UPLOAD
        @ptr = LibSDL.sdl_gpu_create_transfer_buffer(device.ptr, usage, size)
      end

      # cycle: true lets SDL hand back fresh memory if the GPU is still
      # reading the previous contents (for per-frame re-uploads).
      def map(cycle: false)
        LibSDL.SDL_MapGPUTransferBuffer(@device.ptr, @ptr, cycle)
      end

      def unmap
        LibSDL.SDL_UnmapGPUTransferBuffer(@device.ptr, @ptr)
      end

      def write_floats(values, offset: 0, cycle: false)
        floats = values.map { |v| v.to_f }
        mapped = map(cycle: cycle)
        LibSDL.sdl_gpu_write_f32(mapped, offset, floats, floats.length)
        unmap
      end

      def write_u32(values, offset: 0, cycle: false)
        mapped = map(cycle: cycle)
        LibSDL.sdl_gpu_write_u32(mapped, offset, values, values.length)
        unmap
      end

      def write_u16(values, offset: 0, cycle: false)
        mapped = map(cycle: cycle)
        LibSDL.sdl_gpu_write_u16(mapped, offset, values, values.length)
        unmap
      end

      def write_u8(values, offset: 0, cycle: false)
        mapped = map(cycle: cycle)
        LibSDL.sdl_gpu_write_u8(mapped, offset, values, values.length)
        unmap
      end

      # Raw bytes from a (binary) String, e.g. packed pixel data.
      def write_bytes(data, offset: 0, cycle: false)
        mapped = map(cycle: cycle)
        LibSDL.sdl_gpu_write_bytes(mapped, offset, data, data.bytesize)
        unmap
      end

      def read_floats(count, offset: 0)
        mapped = map
        out = []
        i = 0
        while i < count
          out << LibSDL.sdl_gpu_read_f32(mapped, offset, i)
          i += 1
        end
        unmap
        out
      end

      def read_u32(count, offset: 0)
        mapped = map
        out = []
        i = 0
        while i < count
          out << LibSDL.sdl_gpu_read_u32(mapped, offset, i)
          i += 1
        end
        unmap
        out
      end

      def read_u8(count, offset: 0)
        mapped = map
        out = []
        i = 0
        while i < count
          out << LibSDL.sdl_gpu_read_u8(mapped, offset, i)
          i += 1
        end
        unmap
        out
      end

      def close
        LibSDL.SDL_ReleaseGPUTransferBuffer(@device.ptr, @ptr)
      end
    end

    class Texture
      attr_reader :ptr, :width, :height, :format

      # usage: any of :sampler, :color_target, :depth_stencil_target,
      # :graphics_storage_read, :compute_storage_read, :compute_storage_write,
      # :compute_storage_read_write. layers is the array-layer count (or
      # depth, for :texture_3d); levels the mip count.
      def self.create(device, width, height, format: :rgba8, usage: [:sampler],
                      type: :texture_2d, layers: 1, levels: 1, samples: 1)
        ptr = LibSDL.sdl_gpu_create_texture(device.ptr, TEXTURE_TYPES.fetch(type),
          TEXTURE_FORMATS.fetch(format), GPU.flags(TEXTURE_USAGE, usage),
          width, height, layers, levels, GPU.sample_count(samples))
        Log.write("SDL_CreateGPUTexture(#{width}x#{height}): #{ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
        new(device, ptr, width, height, format)
      end

      # A depth texture sized to match a render target, for render_pass's depth:.
      def self.depth(device, width, height, format: :d16)
        create(device, width, height, format: format, usage: [:depth_stencil_target])
      end

      # An image file (any format SDL_image decodes) as a sampled :rgba8
      # texture, already uploaded. mipmaps: true builds the full mip chain.
      # nil if the file can't be loaded.
      def self.load(device, path, mipmaps: false)
        surface = LibSDL.IMG_Load(path)
        if surface == nil
          Log.write("IMG_Load(#{path}): NULL — #{LibSDL.SDL_GetError}")
          return nil
        end
        w = LibSDL.sdl_surface_width(surface)
        h = LibSDL.sdl_surface_height(surface)
        ptr = LibSDL.sdl_gpu_texture_from_surface(device.ptr, surface, mipmaps ? 1 : 0)
        LibSDL.SDL_DestroySurface(surface)
        Log.write("GPU::Texture.load(#{path}): #{ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
        return nil if ptr == nil
        new(device, ptr, w, h, :rgba8)
      end

      def initialize(device, ptr, width, height, format)
        @device = device
        @ptr = ptr
        @width = width
        @height = height
        @format = format
        @owned = true
      end

      def ok?
        @ptr != nil
      end

      # Marks a texture SDL owns (a swapchain image) so close leaves it alone.
      def borrowed!
        @owned = false
        self
      end

      def name=(text)
        LibSDL.SDL_SetGPUTextureName(@device.ptr, @ptr, text)
      end

      def close
        LibSDL.SDL_ReleaseGPUTexture(@device.ptr, @ptr) if @owned
      end
    end

    class Sampler
      attr_reader :ptr

      # filter: :linear / :nearest (min and mag); mipmap: :linear / :nearest;
      # address: :repeat, :mirrored_repeat or :clamp (all three axes);
      # anisotropy > 1.0 turns anisotropic filtering on.
      def initialize(device, filter: :linear, mipmap: :linear, address: :repeat, anisotropy: 1.0)
        @device = device
        f = FILTERS.fetch(filter)
        a = ADDRESS_MODES.fetch(address)
        @ptr = LibSDL.sdl_gpu_create_sampler(device.ptr, f, f, MIPMAP_MODES.fetch(mipmap),
          a, a, a, anisotropy.to_f)
      end

      def ok?
        @ptr != nil
      end

      def close
        LibSDL.SDL_ReleaseGPUSampler(@device.ptr, @ptr)
      end
    end

    class Fence
      attr_reader :ptr

      def initialize(device, ptr)
        @device = device
        @ptr = ptr
      end

      def done?
        LibSDL.SDL_QueryGPUFence(@device.ptr, @ptr)
      end

      def wait
        LibSDL.sdl_gpu_wait_for_fence(@device.ptr, @ptr) == 1
      end

      def close
        LibSDL.SDL_ReleaseGPUFence(@device.ptr, @ptr)
      end
    end

    class CommandBuffer
      attr_reader :ptr

      def initialize(device, ptr)
        @device = device
        @ptr = ptr
      end

      # This frame's image for `window` (claimed by the device), or nil
      # when there is nothing to draw into this frame (window minimized,
      # ...) — still submit the command buffer either way.
      def swapchain_texture(window)
        tex = LibSDL.sdl_gpu_acquire_swapchain_texture(@ptr, window.ptr)
        if LibSDL.sdl_gpu_swapchain_error != 0
          Log.write("SDL_WaitAndAcquireGPUSwapchainTexture failed: #{LibSDL.SDL_GetError}")
        end
        return nil if tex == nil
        Texture.new(@device, tex, LibSDL.sdl_gpu_swapchain_width, LibSDL.sdl_gpu_swapchain_height,
          @device.swapchain_format(window)).borrowed!
      end

      # Uniform data for the next draws/dispatches: a flat Array<Float>
      # (e.g. a Mat4) for the shader's uniform buffer `slot`. Laid out as
      # tightly packed 32-bit floats — mind std140-style padding in the
      # shader (a float3 still takes 16 bytes there).
      def push_vertex_uniforms(slot, floats)
        LibSDL.sdl_gpu_push_vertex_uniform_floats(@ptr, slot, floats, floats.length) == 1
      end

      def push_fragment_uniforms(slot, floats)
        LibSDL.sdl_gpu_push_fragment_uniform_floats(@ptr, slot, floats, floats.length) == 1
      end

      def push_compute_uniforms(slot, floats)
        LibSDL.sdl_gpu_push_compute_uniform_floats(@ptr, slot, floats, floats.length) == 1
      end

      # Records a render pass into `color` (a Texture — usually
      # swapchain_texture's — or nil for depth-only), yields a RenderPass,
      # and ends it after the block.
      #   clear:       [r, g, b, a] Floats to clear to; nil keeps (loads)
      #                the existing contents.
      #   depth:       a depth Texture, or nil for none.
      #   clear_depth: what depth is cleared to (1.0 = far plane).
      def render_pass(color, clear: nil, depth: nil, clear_depth: 1.0)
        color_ptr = color ? color.ptr : nil
        depth_ptr = depth ? depth.ptr : nil
        load = clear ? LibSDL::GPU_LOADOP_CLEAR : LibSDL::GPU_LOADOP_LOAD
        rgba = clear || [0.0, 0.0, 0.0, 0.0]
        pass_ptr = LibSDL.sdl_gpu_begin_render_pass(@ptr,
          color_ptr, load, LibSDL::GPU_STOREOP_STORE,
          rgba[0].to_f, rgba[1].to_f, rgba[2].to_f, rgba[3].to_f, 0,
          depth_ptr, LibSDL::GPU_LOADOP_CLEAR, LibSDL::GPU_STOREOP_DONT_CARE,
          clear_depth.to_f, 1)
        pass = RenderPass.new(self, pass_ptr)
        yield pass
        pass.finish
      end

      # Records a copy pass (uploads/downloads/copies), ending it after the block.
      def copy_pass
        pass = CopyPass.new(LibSDL.SDL_BeginGPUCopyPass(@ptr))
        yield pass
        pass.finish
      end

      # Records a compute pass. rw_buffer / rw_texture are the (up to one
      # each) read-write storage resources the pipeline writes; read-only
      # storage is bound inside the block.
      def compute_pass(rw_buffer: nil, rw_texture: nil)
        buf_ptr = rw_buffer ? rw_buffer.ptr : nil
        tex_ptr = rw_texture ? rw_texture.ptr : nil
        pass = ComputePass.new(self, LibSDL.sdl_gpu_begin_compute_pass(@ptr, tex_ptr, 0, buf_ptr, 0))
        yield pass
        pass.finish
      end

      # Builds texture's mip levels 1..n from level 0 (texture needs
      # levels > 1 and :sampler + :color_target usage). Outside any pass.
      def generate_mipmaps(texture)
        LibSDL.SDL_GenerateMipmapsForGPUTexture(@ptr, texture.ptr)
      end

      def debug_group(name)
        LibSDL.SDL_PushGPUDebugGroup(@ptr, name)
        yield
        LibSDL.SDL_PopGPUDebugGroup(@ptr)
      end

      def submit
        LibSDL.SDL_SubmitGPUCommandBuffer(@ptr)
      end

      # Submits and returns a Fence to wait on (e.g. before reading back a
      # download). Close the fence when done with it.
      def submit_with_fence
        Fence.new(@device, LibSDL.SDL_SubmitGPUCommandBufferAndAcquireFence(@ptr))
      end

      def cancel
        LibSDL.SDL_CancelGPUCommandBuffer(@ptr)
      end
    end

    class RenderPass
      attr_reader :ptr

      def initialize(command_buffer, ptr)
        @command_buffer = command_buffer
        @ptr = ptr
      end

      def bind_pipeline(pipeline)
        LibSDL.SDL_BindGPUGraphicsPipeline(@ptr, pipeline.ptr)
      end

      def bind_vertex_buffer(buffer, slot: 0, offset: 0)
        LibSDL.sdl_gpu_bind_vertex_buffer(@ptr, slot, buffer.ptr, offset)
      end

      # size: :uint16 (default) or :uint32 — must match the index data.
      def bind_index_buffer(buffer, size: :uint16, offset: 0)
        LibSDL.sdl_gpu_bind_index_buffer(@ptr, buffer.ptr, offset, INDEX_SIZES.fetch(size))
      end

      def bind_fragment_sampler(texture, sampler, slot: 0)
        LibSDL.sdl_gpu_bind_fragment_sampler(@ptr, slot, texture.ptr, sampler.ptr)
      end

      def bind_vertex_sampler(texture, sampler, slot: 0)
        LibSDL.sdl_gpu_bind_vertex_sampler(@ptr, slot, texture.ptr, sampler.ptr)
      end

      def bind_vertex_storage_buffer(buffer, slot: 0)
        LibSDL.sdl_gpu_bind_vertex_storage_buffer(@ptr, slot, buffer.ptr)
      end

      def bind_fragment_storage_buffer(buffer, slot: 0)
        LibSDL.sdl_gpu_bind_fragment_storage_buffer(@ptr, slot, buffer.ptr)
      end

      def viewport(x, y, w, h, min_depth: 0.0, max_depth: 1.0)
        LibSDL.sdl_gpu_set_viewport(@ptr, x.to_f, y.to_f, w.to_f, h.to_f, min_depth.to_f, max_depth.to_f)
      end

      def scissor(x, y, w, h)
        LibSDL.sdl_gpu_set_scissor(@ptr, x, y, w, h)
      end

      def blend_constants(r, g, b, a)
        LibSDL.sdl_gpu_set_blend_constants(@ptr, r.to_f, g.to_f, b.to_f, a.to_f)
      end

      def stencil_reference(value)
        LibSDL.SDL_SetGPUStencilReference(@ptr, value)
      end

      def draw(vertices, instances: 1, first_vertex: 0, first_instance: 0)
        LibSDL.SDL_DrawGPUPrimitives(@ptr, vertices, instances, first_vertex, first_instance)
      end

      def draw_indexed(indices, instances: 1, first_index: 0, vertex_offset: 0, first_instance: 0)
        LibSDL.SDL_DrawGPUIndexedPrimitives(@ptr, indices, instances, first_index, vertex_offset, first_instance)
      end

      # Draw parameters read from an :indirect buffer on the GPU.
      def draw_indirect(buffer, offset: 0, count: 1)
        LibSDL.SDL_DrawGPUPrimitivesIndirect(@ptr, buffer.ptr, offset, count)
      end

      def draw_indexed_indirect(buffer, offset: 0, count: 1)
        LibSDL.SDL_DrawGPUIndexedPrimitivesIndirect(@ptr, buffer.ptr, offset, count)
      end

      def finish
        LibSDL.SDL_EndGPURenderPass(@ptr)
      end
    end

    class CopyPass
      attr_reader :ptr

      def initialize(ptr)
        @ptr = ptr
      end

      # Upload `size` bytes (default: all of `buffer`) from a TransferBuffer.
      def upload_buffer(transfer, buffer, size: nil, src_offset: 0, dst_offset: 0, cycle: false)
        n = size || buffer.size
        LibSDL.sdl_gpu_upload_to_buffer(@ptr, transfer.ptr, src_offset, buffer.ptr, dst_offset, n, cycle ? 1 : 0)
      end

      def download_buffer(buffer, transfer, size: nil, src_offset: 0, dst_offset: 0)
        n = size || buffer.size
        LibSDL.sdl_gpu_download_from_buffer(@ptr, buffer.ptr, src_offset, n, transfer.ptr, dst_offset)
      end

      def copy_buffer(src, dst, size: nil, src_offset: 0, dst_offset: 0, cycle: false)
        n = size || src.size
        LibSDL.sdl_gpu_copy_buffer_to_buffer(@ptr, src.ptr, src_offset, dst.ptr, dst_offset, n, cycle ? 1 : 0)
      end

      # Upload tightly packed pixels from `transfer` into `texture` (the
      # whole of mip `mip`, layer `layer`, unless x/y/w/h narrow it).
      def upload_texture(transfer, texture, x: 0, y: 0, w: nil, h: nil, mip: 0, layer: 0,
                         src_offset: 0, cycle: false)
        rw = w || texture.width
        rh = h || texture.height
        LibSDL.sdl_gpu_upload_to_texture(@ptr, transfer.ptr, src_offset, 0, 0,
          texture.ptr, mip, layer, x, y, 0, rw, rh, 1, cycle ? 1 : 0)
      end

      def download_texture(texture, transfer, x: 0, y: 0, w: nil, h: nil, mip: 0, layer: 0, dst_offset: 0)
        rw = w || texture.width
        rh = h || texture.height
        LibSDL.sdl_gpu_download_from_texture(@ptr, texture.ptr, mip, layer, x, y, 0, rw, rh, 1,
          transfer.ptr, dst_offset, 0, 0)
      end

      def finish
        LibSDL.SDL_EndGPUCopyPass(@ptr)
      end
    end

    class ComputePass
      attr_reader :ptr

      def initialize(command_buffer, ptr)
        @command_buffer = command_buffer
        @ptr = ptr
      end

      def bind_pipeline(pipeline)
        LibSDL.SDL_BindGPUComputePipeline(@ptr, pipeline.ptr)
      end

      def bind_storage_buffer(buffer, slot: 0)
        LibSDL.sdl_gpu_bind_compute_storage_buffer(@ptr, slot, buffer.ptr)
      end

      def bind_storage_texture(texture, slot: 0)
        LibSDL.sdl_gpu_bind_compute_storage_texture(@ptr, slot, texture.ptr)
      end

      def bind_sampler(texture, sampler, slot: 0)
        LibSDL.sdl_gpu_bind_compute_sampler(@ptr, slot, texture.ptr, sampler.ptr)
      end

      def dispatch(x, y = 1, z = 1)
        LibSDL.SDL_DispatchGPUCompute(@ptr, x, y, z)
      end

      def dispatch_indirect(buffer, offset: 0)
        LibSDL.SDL_DispatchGPUComputeIndirect(@ptr, buffer.ptr, offset)
      end

      def finish
        LibSDL.SDL_EndGPUComputePass(@ptr)
      end
    end
  end
end
