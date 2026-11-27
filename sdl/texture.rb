module SDL
  # An image loaded (via SDL_image) straight into a Renderer-bound
  # SDL_Texture*, ready to draw with Renderer#draw_texture. Supports
  # whatever SDL_image was built with (see sdl/native/sdl3_image/build.sh —
  # PNG/JPEG plus the dependency-free formats: BMP, GIF, PNM, XCF, XPM,
  # PCX, LBM, QOI, TGA, SVG).
  class Texture
    attr_reader :ptr

    def initialize(ptr)
      @ptr = ptr
    end

    def self.load(renderer, path)
      ptr = LibSDL.IMG_LoadTexture(renderer.ptr, path)
      Log.write("IMG_LoadTexture(#{path}): #{ptr == nil ? "NULL — #{LibSDL.SDL_GetError}" : "ok"}")
      return nil if ptr == nil
      new(ptr)
    end

    # A texture made from pixels built in Ruby: `pixels` is an IO::Buffer
    # of width * height * 4 bytes, RGBA, row by row from the top-left,
    # straight (not premultiplied) alpha. It draws alpha-blended;
    # smooth: true scales it with linear filtering instead of nearest
    # pixel. Returns nil if SDL couldn't create it.
    def self.from_pixels(renderer, width, height, pixels, smooth: false)
      ptr = LibSDL.SDL_CreateTexture(renderer.ptr, LibSDL::PIXELFORMAT_RGBA32, LibSDL::TEXTUREACCESS_STATIC, width, height)
      if ptr == nil
        Log.write("SDL_CreateTexture(#{width}x#{height}): NULL — #{LibSDL.SDL_GetError}")
        return nil
      end
      LibSDL.SDL_UpdateTexture(ptr, nil, pixels, width * 4)
      texture = new(ptr)
      texture.blend_mode = :blend
      texture.scale_mode = smooth ? :linear : :nearest
      texture
    end

    # How this texture combines with what's under it when drawn: :none,
    # :blend, :add, :mod or :mul (as Renderer#blend_mode=).
    def blend_mode=(mode)
      m = LibSDL::BLENDMODE_NONE
      m = LibSDL::BLENDMODE_BLEND if mode == :blend
      m = LibSDL::BLENDMODE_ADD if mode == :add
      m = LibSDL::BLENDMODE_MOD if mode == :mod
      m = LibSDL::BLENDMODE_MUL if mode == :mul
      LibSDL.SDL_SetTextureBlendMode(@ptr, m)
    end

    # How this texture is filtered when drawn at another size: :nearest
    # (crisp pixels) or :linear (smooth).
    def scale_mode=(mode)
      LibSDL.SDL_SetTextureScaleMode(@ptr, mode == :linear ? LibSDL::SCALEMODE_LINEAR : LibSDL::SCALEMODE_NEAREST)
    end

    def width
      LibSDL.sdl_get_texture_width(@ptr)
    end

    def height
      LibSDL.sdl_get_texture_height(@ptr)
    end

    # Multiplies this texture's pixels by (r, g, b) at draw time — lets one
    # grayscale/white sprite be recolored per draw instead of needing a
    # separate texture file per color variant. Returns whether SDL accepted
    # the call.
    def set_color_mod(r, g, b)
      LibSDL.SDL_SetTextureColorMod(@ptr, r, g, b)
    end

    # Multiplies this texture's alpha by a/255 at draw time. Returns whether
    # SDL accepted the call.
    def set_alpha_mod(a)
      LibSDL.SDL_SetTextureAlphaMod(@ptr, a)
    end

    def close
      LibSDL.SDL_DestroyTexture(@ptr)
      Log.write("SDL_DestroyTexture: done")
    end
  end
end
