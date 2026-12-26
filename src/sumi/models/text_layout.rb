module Sumi
  # Public: Transforms text positions to coordinates and coordinates to text position
  #
  # Examples
  #
  #   layout = TextLayout.new
  #   # populates an array of increasing character widths.
  #   layout.update("foo", monospace_font, 12)
  #   layout.prefix #=> [0.0, 8.0, 16.0, 24.0]
  #   layout.width #=> 24.0
  #   layout.x_for_idx(2) # => 16.0
  #   layout.idx_for_x(19.0) # => 2
  #
  class TextLayout
    include Calc

    attr_reader :prefix
  
    def initialize
      @text = nil
      @size = nil
      @font = nil
      @prefix = [0.0]
    end

    # Public: The total width of this text
    def width = prefix.last

    # Public: Updates the text prefixes with new measurements
    #
    # text - the new text
    # font - a Hokusai::Backend::Font
    # size - the font size
    #
    # Returns nothing
    def update(text, font, size)
      return if @font.equal?(font) && @size == size && @text == text

      @text = text.dup
      @size = size
      @font = font

      sum = 0.0
      @prefix = [0.0]

      text.size.times do |i|
        char = text[i]
        width = font.measure_char(char, size) || font.measure(char, size)[0]
        sum += width
        @prefix << sum
      end
    end

    # Public: Gets the x coordinate for the caret index
    #
    # idx - a caret index
    #
    # Returns the coordinate (Float)
    def x_for_idx(idx)
      idx = clamp(idx, 0, prefix.size - 1)

      prefix[idx]
    end

    # Public: Gets the caret index for the x coordinate
    #
    # x - the x coordinate
    #
    # Returns the caret index
    def idx_for_x(x)
      len = prefix.size - 1
      return 0 if x <= 0 || len.zero?
      return len if x >= prefix[len]

      hi = prefix.bsearch_index { |px| px > x }
      lo = hi - 1
      x - prefix[lo] < prefix[hi] - x ? lo : hi
    end

    # Public: Gets the char index for the x coordinate
    # 
    # x - the x coordinate
    #
    # Returns the char index
    def char_at_x(x)
      len = prefix.size - 1
      return 0 if x <= 0 || len.zero?
      return len - 1 if x >= prefix[len]

      prefix.bsearch_index { |px| px > x } - 1
    end
  end
end
