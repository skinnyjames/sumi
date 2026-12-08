module Sumi
  class TextField < Hokusai::Block
    include Sumi::Editable

    template do
      child(Hokusai::Blocks::Empty, &Sumi::Editable::HANDLERS)
    end

    themed :rounding, :shape_radius, convert: proc(&:to_f)

    computed :password, default: false
    computed :mask, default: "*"

    def initialize(**args)
      setup_editable(TextLayout.new)
      @scroll_x = 0.0
      super
    end

    # hooks
    def caret_index_at(pos) = @layout.idx_for_x(pos.x - @tx + @scroll_x)
    def char_index_at(pos) = @layout.char_at_x(pos.x - @tx + @scroll_x)
    def scroll_by(dx, _dy) = @scroll_x -= dx
    def move_vertical(_dir, _shift) = nil
    def line_home = 0
    def line_end = model.text.size
    def on_enter = emit("submit", model.text.dup)
    def clean_paste(t) = t.split("\n").join(" ")
    def copyable? = !password

    def display_text
      return model.text unless password
      @masked = nil if @masked && @masked.size != model.text.size
      @masked ||= mask * model.text.size
    end

    def before_layout(canvas)
      @auto_h = node.meta.get_prop?(:height).nil? if @auto_h.nil?
      node.meta.set_prop(:height, sumi_theme.size_control) if @auto_h
    end

    def render(canvas)
      inset = canvas.dup
      inset.inset(padding)
      @tx = inset.x

      f = user_font
      @layout.update(display_text, f, size)

      caret_x = @layout.x_for_idx(model.caret)
      if model.caret != @last_caret
        @last_caret = model.caret
        @scroll_x = caret_x - inset.width + 2 if (caret_x - @scroll_x) > (inset.width - 2)
        @scroll_x = caret_x if caret_x - @scroll_x < 0
      end

      @scroll_x = clamp(@scroll_x, 0.0, max(@layout.width - inset.width + 2, 0.0))

      ty = (inset.y + (inset.height - size) / 2).round.to_f
      ox = inset.x - @scroll_x
      focus = focused?
      track_focus(focus)

      draw_box(canvas, focus)

      range = model.selection
      sel = selection_color
      ph = show_placeholder?
      str = ph ? placeholder.to_s : display_text
      tx = ph ? inset.x : ox.round.to_f
      tc = ph ? placeholder_color : color
      cc = caret_color
      sz = size
      show_caret = focus && caret_visible?
      layout = @layout

      draw do
        scissor_begin(inset.x, inset.y, inset.width, inset.height)

        if focus && range
          sx = (ox + layout.x_for_idx(range.begin)).round.to_f
          ex = (ox + layout.x_for_idx(range.end)).round.to_f
          rect(sx, ty - 2, ex - sx, sz + 4) { |c| c.color = sel }
        end

        text(str, tx, ty) do |c|
          c.color = tc
          c.size = sz
          c.font = f
        end

        if show_caret
          rect((ox + caret_x).round.to_f, ty - 2, 2.0, sz + 4) { |c| c.color = cc }
        end

        scissor_end
      end

      yield canvas
    end
  end
end
