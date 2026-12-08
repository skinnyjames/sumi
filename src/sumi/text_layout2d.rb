module Sumi
  # Multiline counterpart to TextLayout.
  #
  # Lines are [start, stop) index pairs into the text. stop excludes the
  # "\n" on hard breaks; on soft wraps the trailing space stays on the line.
  class TextLayout2D
    include Calc

    attr_reader :prefix, :lines, :line_height

    def initialize
      @prefix = [0.0]
      @lines = [[0, 0]]
      @line_height = 0.0
    end

    def update(text, font, size, width, leading: 1.3)
      return if @font.equal?(font) && @size == size && @text == text && @width == width
      @text, @font, @size, @width = text.dup, font, size, width
      @line_height = (size * leading).round.to_f

      sum = 0.0
      @prefix = [0.0]
      text.each_char do |c|
        sum += c == "\n" ? 0.0 : (font.measure_char(c, size) || font.measure(c, size)[0])
        @prefix << sum
      end

      @lines = []
      start, space, i, n = 0, nil, 0, text.size

      while i < n
        c = text[i]
        if c == "\n"
          @lines << [start, i]
          start, space = i + 1, nil
        elsif width > 0 && i > start && @prefix[i + 1] - @prefix[start] > width
          brk = space ? space + 1 : i
          @lines << [start, brk]
          start, space = brk, nil
          next                       # re-measure char i on the new line
        elsif c == " "
          space = i
        end
        i += 1
      end

      @lines << [start, n]
    end

    def height = @lines.size * line_height
    def width = @lines.map { |s, e| @prefix[e] - @prefix[s] }.max || 0.0

    def line_index(idx)
      i = @lines.size - 1
      i -= 1 while i > 0 && @lines[i][0] > idx
      i
    end

    def line_range(li) = @lines[clamp(li, 0, @lines.size - 1)]

    def x_for_idx(idx)
      s, e = @lines[line_index(idx)]
      @prefix[clamp(idx, s, e)] - @prefix[s]
    end

    def y_for_idx(idx) = line_index(idx) * line_height

    def idx_for_xy(x, y)
      s, e = line_range((y / line_height).floor)
      target = @prefix[s] + x
      return s if x <= 0
      return e if target >= @prefix[e]

      j = s
      j += 1 while @prefix[j + 1] <= target
      target - @prefix[j] < @prefix[j + 1] - target ? j : j + 1
    end

    # [[x, y, w], ...] one rect per line the range touches
    def selection_rects(range)
      rects = []
      @lines.each_with_index do |(s, e), li|
        a, b = max(range.begin, s), min(range.end, e)
        next if b < a || (a == b && range.end <= e)
        w = @prefix[b] - @prefix[a]
        w += 6.0 if range.end > e && li < @lines.size - 1   # show the newline
        rects << [@prefix[a] - @prefix[s], li * line_height, w]
      end
      rects
    end
  end
end
