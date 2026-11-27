module SDL
  # A bitmap in main memory (an SDL_Surface*) that Ruby can read pixel by
  # pixel or save to a file. Font#render rasterizes text into one, and
  # Renderer#read_pixels copies the current frame into one, so a game can
  # bake text into its own pixel art, or take screenshots.
  #
  # Pixels are read through SDL_ReadSurfacePixel, which converts from
  # whatever format the surface is in, so this works the same for any
  # surface. It is one FFI call per pixel: fine for text and the odd
  # screenshot, not for scanning a large image every frame.
  class Surface
    attr_reader :ptr

    def initialize(ptr)
      @ptr = ptr
      @pr = IO::Buffer.new(1)
      @pg = IO::Buffer.new(1)
      @pb = IO::Buffer.new(1)
      @pa = IO::Buffer.new(1)
    end

    def width
      LibSDL.sdl_surface_width(@ptr)
    end

    def height
      LibSDL.sdl_surface_height(@ptr)
    end

    # [r, g, b, a] (each 0..255) of the pixel at (x, y); [0, 0, 0, 0]
    # outside the surface.
    def pixel(x, y)
      return [0, 0, 0, 0] unless LibSDL.SDL_ReadSurfacePixel(@ptr, x, y, @pr, @pg, @pb, @pa)
      [@pr.get_value(:U8, 0), @pg.get_value(:U8, 0), @pb.get_value(:U8, 0), @pa.get_value(:U8, 0)]
    end

    # Just the alpha (0..255) of the pixel at (x, y), which is all text
    # coverage needs; 0 outside the surface.
    def alpha(x, y)
      return 0 unless LibSDL.SDL_ReadSurfacePixel(@ptr, x, y, @pr, @pg, @pb, @pa)
      @pa.get_value(:U8, 0)
    end

    # Writes the surface to `path`: PNG when the name ends in .png
    # (SDL_image), BMP otherwise. Returns whether it was written.
    def save(path)
      if path.downcase.end_with?(".png")
        ok = LibSDL.IMG_SavePNG(@ptr, path)
      else
        ok = LibSDL.SDL_SaveBMP(@ptr, path)
      end
      Log.write("Surface#save(#{path}): #{ok ? "ok" : "failed — #{LibSDL.SDL_GetError}"}")
      ok
    end

    def close
      LibSDL.SDL_DestroySurface(@ptr)
    end
  end
end
