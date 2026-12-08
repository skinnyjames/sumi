module Sumi
  # Editing surface inside the TextArea's panel. Grows to fit its text;
  # the panel does the scrolling and clipping.
  class TextAreaBody < Hokusai::Block
    include Sumi::Editable

    template do
      child(Hokusai::Blocks::Empty, &Sumi::Editable::HANDLERS)
    end

    inject :panel_control
    inject :panel_height

    computed :min_height, default: 0.0, convert: proc(&:to_f)

    def initialize(**args)
      setup_editable(TextLayout2D.new)
      @cx = @cy = 0.0
      super
    end

    # hooks
    def caret_index_at(pos) = @layout.idx_for_xy(pos.x - @cx, pos.y - @cy)
    def char_index_at(pos) = caret_index_at(pos)
    def scroll_by(_dx, dy) = panel_control&.scroll_by(-dy)
    def line_home = @layout.line_range(@layout.line_index(model.caret))[0]
    def line_end = @layout.line_range(@layout.line_index(model.caret))[1]
    def clean_paste(t) = t

    def on_enter
      model.insert("\n")
      changed!
      reset_blink
    end

    # Keeps the caret's x across consecutive up/down presses.
    def move_vertical(dir, shift)
      @goal_x ||= @layout.x_for_idx(model.caret)
      li = @layout.line_index(model.caret) + dir
      idx = if li < 0 then 0
            elsif li >= @layout.lines.size then model.text.size
            else @layout.idx_for_xy(@goal_x, li * @layout.line_height + 1.0)
            end
      model.move(idx, extend: shift)
    end

    def before_layout(canvas)
      @layout.update(model.text, user_font, size, canvas.width - 2.0)
      node.meta.set_prop(:height, max(@layout.height, min_height))
    end

    def render(canvas)
      @cx, @cy = canvas.x, canvas.y

      f = user_font
      @layout.update(model.text, f, size, canvas.width - 2.0)
      lh = @layout.line_height

      caret_x = @layout.x_for_idx(model.caret)
      caret_y = @layout.y_for_idx(model.caret)
      if model.caret != @last_caret
        @last_caret = model.caret
        panel_control&.scroll_into_view(canvas.y + caret_y, canvas.y + caret_y + lh)
      end

      focus = focused?
      track_focus(focus)

      pad = ((lh - size) / 2.0).round.to_f
      ix, oy = canvas.x, canvas.y
      text_str = model.text
      layout = @layout

      range = model.selection
      sel = selection_color
      ph = show_placeholder?
      ph_str = placeholder.to_s
      tc, pc, cc = color, placeholder_color, caret_color
      sz = size
      show_caret = focus && caret_visible?

      draw do
        if focus && range
          layout.selection_rects(range).each do |rx, ry, rw|
            rect((ix + rx).round.to_f, (oy + ry).round.to_f, rw.round.to_f, lh) { |c| c.color = sel }
          end
        end

        if ph
          text(ph_str, ix, (oy + pad).round.to_f) do |c|
            c.color = pc
            c.size = sz
            c.font = f
          end
        else
          layout.lines.each_with_index do |(s, e), li|
            next if e <= s
            text(text_str[s...e], ix, (oy + li * lh + pad).round.to_f) do |c|
              c.color = tc
              c.size = sz
              c.font = f
            end
          end
        end

        if show_caret
          rect((ix + caret_x).round.to_f, (oy + caret_y + pad - 2).round.to_f, 2.0, sz + 4) { |c| c.color = cc }
        end
      end

      yield canvas
    end
  end

  # Box (border + glaze) that stays put, with a scrolling body inside.
  class TextArea < Hokusai::Block
    include Sumi::Editable   # for props, form_item and draw_box; no handlers here

    style <<~EOF
    [style]
    area {
      padding: padding(10.0, 4.0, 10.0, 14.0);
    }
    EOF

    template <<~EOF
    [template]
      panel { ...area }
        body {
          :value="value"
          :placeholder="placeholder"
          :readonly="readonly"
          :font="font"
          :min_height="body_height"
          @focus="on_focus"
          @blur="on_blur"
          @change="relay_change"
        }
    EOF

    uses(
      panel: Sumi::Panel,
      body: Sumi::TextAreaBody
    )

    themed :rounding, :shape_radius_card, convert: proc(&:to_f)

    computed :rows, default: 4, convert: proc(&:to_i)

    def initialize(**args)
      setup_editable(nil)
      @focused = false
      super
    end

    def line_height = (size * 1.3).round.to_f
    def body_height = rows * line_height
    def edge = sumi_theme.shape_border + 2.0

    def on_focus(*) = @focused = true
    def on_blur(*) = @focused = false
    def relay_change(v) = emit("change", v)

    def before_layout(canvas)
      @auto_h = node.meta.get_prop?(:height).nil? if @auto_h.nil?
      return unless @auto_h
      node.meta.set_prop(:height, body_height + 20.0 + edge * 2 + Editable::GLAZE + 2.0)
    end

    def render(canvas)
      draw_box(canvas, @focused)

      inner = canvas.dup
      e = edge
      inner.inset(Hokusai::Padding.new(e, e, e + Editable::GLAZE + 2.0, e))

      yield inner
    end
  end
end
