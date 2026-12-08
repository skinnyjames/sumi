module Sumi
  # Shared editing core for TextField and TextArea.
  #
  # Including classes provide the layout-specific hooks:
  #
  #   caret_index_at(pos)        caret index for a pointer position
  #   char_index_at(pos)         char index for word selection
  #   scroll_by(dx, dy)          touch drag scrolling
  #   move_vertical(dir, shift)  up/down (-1 / 1)
  #   line_home / line_end       caret index for start/end of the current line
  #   on_enter                   enter key
  #   clean_paste(str)           normalize pasted text
  #   display_text               text as drawn (defaults to model.text)
  module Editable
    REPEAT_DELAY = 0.4
    REPEAT_RATE = 0.035
    GLAZE = 3.0

    HANDLERS = proc do
      static "cursor", "'ibeam'"

      on :mousedown do |event|
        next if @mouse_down || !event.left.down

        @mouse_down = true
        @granularity = case event.left.click_count
          when 2 then select_word(event.pos); :word
          when 3 then model.select_all; :all
          else place_caret(event.pos, extend: event.input.keyboard.shift); :char
          end
      end

      on :mousemove do |event|
        extend_to(event.pos) if @mouse_down && @granularity == :char
        @mouse_down = false if event.left.up
      end

      on :mouseup do |event|
        @mouse_down = false if event.left.up
      end

      on :tap do |event|
        place_caret(event.pos)
        focus!
      end

      on :doubletap do |event|
        select_word(event.pos)
        @touch_selecting = true
      end

      on :taphold do |event|
        select_word(event.pos)
        @touch_selecting = true
      end

      on :taprelease do |_|
        @touch_selecting = false
        @drag = nil
      end

      on :drag do |event|
        last = @drag || event.pos
        dx, dy = event.pos.x - last.x, event.pos.y - last.y
        @drag = event.pos
        @touch_selecting ? extend_to(event.pos) : scroll_by(dx, dy)
      end

      on :keypress do |event|
        next unless focused?

        handle_key(event, :pressed)
        @held = event.symbol
        @held_timer = Hokusai::Util::Timer.new
        @repeat_timer = Hokusai::Util::Timer.new
      end

      on :keydown do |event|
        next unless focused? && @held && event.symbol == @held
        next unless @held_timer.elapsed(REPEAT_DELAY) && @repeat_timer.elapsed(REPEAT_RATE)

        handle_key(event, :down)
        @repeat_timer.reset
      end
    end

    def self.included(base)
      base.include Sumi::Calc
      base.include Sumi::Animated
      base.extend Sumi::Themed

      base.inject :theme
      base.inject :form_item

      base.themed :color,             :text,             convert: Hokusai::Color
      base.themed :placeholder_color, :text_faint,       convert: Hokusai::Color
      base.themed :caret_color,       :accent,           convert: Hokusai::Color
      base.themed :border_color,      :border,           convert: Hokusai::Color
      base.themed :focus_color,       :border_strong,    convert: Hokusai::Color
      base.themed :glaze_color,       :border_focus,     convert: Hokusai::Color
      base.themed :background,        :surface_field,    convert: Hokusai::Color
      base.themed :size,              :size_text,        convert: proc(&:to_i)
      base.themed :padding,           :size_control_pad, convert: Hokusai::Padding

      base.computed :readonly, default: false
      base.computed :font, default: nil
      base.computed :value, default: nil
      base.computed :placeholder, default: nil

      base.animate :focus_anim, duration: 0.14

      base.attr_reader :model
    end

    def setup_editable(layout)
      @model = TextModel.new("")
      @layout = layout
      @was_focused = false
      @blink = Hokusai::Util::Timer.new
      @held = nil
    end

    def error? = !!form_item&.error?
    def focused? = !!children?&.first&.node&.meta&.focused
    def focus! = children?&.first&.node&.meta&.focus
    def user_font = Hokusai.fonts.get(sumi_theme.font_body) || Hokusai.fonts.active
    def display_text = model.text

    def select_word(pos) = model.select_word_at(char_index_at(pos))
    def place_caret(pos, extend: false) = model.move(caret_index_at(pos), extend: extend)
    def extend_to(pos) = model.move(caret_index_at(pos), extend: true)
    def reset_blink = @blink.reset
    def show_placeholder? = placeholder && model.text.empty?
    def selection_color = sumi_theme.alpha(:selection, sumi_theme.selection_alpha)
    def caret_visible? = ((Hokusai.monotonic - @blink.start) % 1.0) < 0.55

    def changed!
      @goal_x = nil
      form_item&.change(model.text)
      emit("change", model.text.dup)
    end

    def sync_value
      current = value.to_s
      return if current == @last_prop
      @last_prop = current
      model.set(current) unless current == model.text
    end

    def before_render(canvas)
      sync_value
    end

    def track_focus(focus)
      return if focus == @was_focused
      emit(focus ? "focus" : "blur")
      form_item&.blur(model.text) if @was_focused
      @was_focused = focus
    end

    def handle_key(event, type)
      if readonly
        emit("key", event)
        return
      end

      mod = event.ctrl || event.super
      alt = event.respond_to?(:alt) && event.alt
      shift = event.shift
      word = event.ctrl || alt
      sym = event.symbol

      @goal_x = nil unless sym == :up || sym == :down

      case sym
      when :a then return model.select_all if mod
      when :c then return Hokusai.copy(model.selected_text) if mod && model.selection && copyable?
      when :x
        if mod && model.selection && copyable?
          Hokusai.copy(model.selected_text)
          model.delete_selection
          return changed!
        end
      when :v
        if mod
          if (t = Hokusai.paste)
            model.insert(clean_paste(t))
            changed!
          end
          return
        end
      when :z
        if mod
          (shift ? model.redo : model.undo) && changed!
          return
        end
      when :backspace
        (word ? model.delete_word_backward : model.backspace) && changed!
        return reset_blink
      when :delete
        model.delete_forward && changed!
        return reset_blink
      when :left
        model.move(event.super ? line_home : (word ? :word_left : :left), extend: shift)
        return reset_blink
      when :right
        model.move(event.super ? line_end : (word ? :word_right : :right), extend: shift)
        return reset_blink
      when :up, :down
        move_vertical(sym == :up ? -1 : 1, shift)
        return reset_blink
      when :home
        model.move(line_home, extend: shift)
        return reset_blink
      when :end
        model.move(line_end, extend: shift)
        return reset_blink
      when :enter
        return on_enter
      end

      if event.printable?(type) && !mod
        model.insert(event.char)
        changed!
        reset_blink
      end
    end

    def copyable? = true

    # Rounded box with a sand border that darkens to umber on focus, and an
    # orange glaze line inside the bottom edge. Errors turn both rust-red.
    def draw_box(canvas, focus)
      fa = focus_anim(focus ? 1.0 : 0.0)
      err = error?
      x, y = canvas.x.round.to_f, canvas.y.round.to_f
      w, h = canvas.width.round.to_f, canvas.height.round.to_f
      bw = sumi_theme.shape_border

      border = err ? sumi_theme.danger : Sumi.mix(border_color, focus_color, fa)
      line = err ? sumi_theme.danger : glaze_color
      line_alpha = err ? 255 : (255 * fa).round
      inset = min(rounding, h / 2.0)
      fill = background
      r = rounding
      lr = sumi_theme.shape_radius

      draw do
        sumi_bordered(x, y, w, h) do |c|
          c.radius = r
          c.color = fill
          c.border_color = border
          c.border_width = bw
        end

        if line_alpha > 2
          sumi_line(x + inset, y + h - bw - GLAZE - 1.0, w - inset * 2, GLAZE) do |c|
            c.color = line
            c.alpha = line_alpha
            c.radius = lr
          end
        end
      end
    end
  end
end
