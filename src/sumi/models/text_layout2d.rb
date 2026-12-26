module Sumi
  # Public: Multiline counterpart to TextLayout.
  # 
  # Examples
  # 
  # layout = Sumi::TextLayout2D
  # layout.update("foo", monospace_font, 12, 20.0)
  # layout.prefix #=> [0.0, 8.0, 16.0, 24.0]
  # layout.lines #=> [[0, 2], [2,3]] 
  # layout.x_for_idx(2) #=> 0.0
  # layout.y_for_idx(2) #=> 16.0
  # layout.idx_for_xy(9.0, 2.0) #=> 1
  #
  class TextLayout2D
    include Calc

    attr_reader :prefix, :lines, :line_height

    def initialize
      @prefix = [0.0]
      @lines = [[0, 0]]
      @line_height = 0.0
    end

    # Public: Updates the text prefixes with new measurements
    #         wraps if needed
    #
    # text - the new text
    # font - a Hokusai::Backend::Font
    # size - the font size
    # width - width where text should wrap
    # kwargs - hash args
    #          leading: line height multiplier
    #
    # Returns nothing
    def update(text, font, size, width, leading: 1.3)
      return if @font.equal?(font) && @size == size && @text == text && @width == width && @leading == leading

      @leading = leading
      @text = text.dup
      @font = font
      @size = size
      @width = width
      @line_height = (size * leading).round.to_f

      sum = 0.0
      @prefix = [0.0]
      
      # populate the prefixes with increasing character widths
      text.each_char do |char|
        sum += (char == "\n" ? 0.0 : (font.measure_char(char, size) || font.measure(char, size)[0]))
        @prefix << sum
      end

      @lines = []
      start = 0
      space = nil
      i = 0
      max = text.size

      # populates @lines with character ranges
      while i < max
        char = text[i]

        # if this char is a newline, append this range to a new line
        if char == "\n"
          @lines << [start, i]
          start = i + 1
          space = nil
        # break on the last space encountered
        elsif width > 0 && i > start && @prefix[i + 1] - @prefix[start] > width
          brk = space ? space + 1 : i
          
          @lines << [start, brk]

          start = brk
          space = nil
          next
        # re-measure char i on the new line
        elsif char == " "
          space = i
        end

        i += 1
      end

      # add rest of chars
      @lines << [start, max]
    end

    # Public: Total height of this text
    #
    # Returns float
    def height = @lines.size * line_height

    # Public: Largest width of all lines
    # 
    # Returns float
    def width
      max_width = 0.0

      @lines.each do |start, stop|
        line_width = @prefix[stop] - @prefix[start] 
        max_width = max(line_width, max_width)
      end

      max_width
    end

    # Public: Returns the row index for the character offset
    # 
    # idx - the character index
    # 
    # Returns row (Integer)
    def line_index(idx)
      rows = @lines.size - 1
      while rows > 0 && @lines[rows][0] > idx
        rows -= 1
      end

      rows
    end

    # Public: the row clamped this model
    # 
    # row - the row to query
    # 
    # Returns an array of [start, stop]
    def line_range(row)
      @lines[clamp(row, 0, @lines.size - 1)]
    end

    # Public: the X coordinate for a character offset
    # 
    # offset - the character index to find the x coord for
    # 
    # Returns a float
    def x_for_idx(offset)
      row = line_index(offset)
      start, stop = @lines[row]

      offset = clamp(offset, start, stop)

      @prefix[offset] - @prefix[start]
    end

    # Public: the Y coordinate for a character offset
    # 
    # offset - the character index to find the y coord for
    # 
    # Returns a float
    def y_for_idx(offset)
      line_index(offset) * line_height
    end

    # Public: Returns a character index for a pair of coordinates
    # 
    # x - the x coordinate
    # y - the y coordinate
    # 
    # Returns a character offset
    def idx_for_xy(x, y)
      row = (y / line_height).floor
      start, stop = line_range(row)

      target = @prefix[start] + x

      # clamp to start and end to line
      return start if x <= 0
      return stop if target >= @prefix[stop]

      n = start
      while @prefix[n + 1] <= target
        n += 1
      end

      # if X is closer to N return that
      # otherwise we'll return the next character index
      if (target - @prefix[n]) < (@prefix[n + 1] - target)
        return n
      end

      n + 1
    end

    # Public: Array of rect coords to draw for a given range
    # 
    # range - a range of character offsets
    #
    # Returns Array [[x, y, width], [...]]
    def selection_rects(range)
      rects = []

      @lines.each_with_index do |(start, stop), row|
        a = max(range.begin, start)
        b = min(range.end, stop)
        newline = (range.end > stop) && (row < @lines.size - 1) && (@lines[row + 1][0] > stop)

        next if b < a || (a == b && !newline)

        width = @prefix[b] - @prefix[a]
        # add some space for newline
        width += 6.0 if newline

        rects << [@prefix[a] - @prefix[start], row * line_height, width]
      end

      rects
    end
  end
end
