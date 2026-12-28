module Sumi
  # Consumers must:
  #
  #   * call `editable_setup` in #initialize
  #   * call `track_focus(focused?)` in #render, or @focus/@blur never trigger
  #   * call `super` if they override #before_render, or `value` stops syncing
  #   * call `changed!` after editing the model themselves (e.g. in #on_enter)
  #
  module Editable
    REPEAT_DELAY = 0.4
    REPEAT_RATE = 0.035
    GLAZE = 3.0

    def self.included(base)
      base.extend Sumi::Themed

      make_template(base)
      make_props(base)
    end

    # Internal: Generates editable template with event handlers
    def self.make_template(base)
      base.template <<-EOF
      [template]
        empty#sumi_editable {
          @mousedown="editable_mousedown"
          @mousemove="editable_mousemove"
          @mouseup="editable_mouseup"
          @tap="editable_tap"
          @doubletap="editable_doubletap"
          @taphold="editable_taphold"
          @taprelease="editable_taprelease"
          @drag="editable_drag"
          @keypress="editable_keypress"
          @keydown="editable_keydown"
        }
      EOF

      base.uses(empty: Hokusai::Blocks::Empty)
    end

    # Internal: Declares computed/themed props and injections
    def self.make_props(base)
      base.inject :theme
      base.inject :form_item
      base.inject :keyboard

      base.themed :color,             :text,              convert: Hokusai::Color
      base.themed :placeholder_color, :text_faint,        convert: Hokusai::Color
      base.themed :caret_color,       :accent,            convert: Hokusai::Color
      base.themed :border_color,      :border,            convert: Hokusai::Color
      base.themed :focus_color,       :border_strong,     convert: Hokusai::Color
      base.themed :glaze_color,       :border_focus,      convert: Hokusai::Color
      base.themed :background,        :surface_field,     convert: Hokusai::Color
      base.themed :size,              :size_text,         convert: proc(&:to_i)
      base.themed :padding,           :size_control_pad,  convert: Hokusai::Padding
      base.themed :font,              :font_body,         convert: proc(&:to_s)
      base.themed :rounding,          :shape_radius,      convert: proc(&:to_f)

      base.computed :readonly, default: false
      base.computed :value, default: nil
      base.computed :placeholder, default: nil

      base.animate :focus_anim, duration: 0.14
    end
    
    attr_reader :model
    attr_accessor :editable_was_focused, :editable_blink, :editable_held, :editable_goal_x

    # Public: Entrypoint to setup the editable block.  
    #         Instantiates the model and any instance vars
    #
    # Returns nothing
    def editable_setup
      @model = TextModel.new("")
    
      @editable_was_focused = false

      @editable_blink = Hokusai::Util::Timer.new
      @editable_held = nil
    end

    # ---
    # Hooks that need to be implemented in consumer
    # ---
    
    # Public: Should determine the caret index given a Hokusai::Vec2 of x/y coords
    # 
    # pos - Coords (Hokusai::Vec2)
    # 
    # Returns the caret index (Integer)
    def caret_index_at(pos) = raise NotImplementedError.new("Not implemented")
    

    # Public: Should determine the character index given a Hokusai::Vec2 of x/y coords
    # 
    # pos - Coords (Hokusai::Vec2)
    # 
    # Returns the char index (Integer)
    def char_index_at(pos) = raise NotImplementedError.new("Not implemented")

    # Public:  Should handle scroll logic given x/y coordinates
    # 
    # dx - scroll delta x
    # dy - scroll delta y
    # 
    # Returns nothing
    def scroll_by(dx, dy) = raise NotImplementedError.new("Not implemented")

    # Public: Should handle moving the cursor vertically
    # 
    # dir - -1 for up, 1 for down (Integer)
    # shift - is the shift key held? (Boolean)
    # 
    # Returns nothing
    def move_vertical(dir, shift) = raise NotImplementedError.new("Not implemented")

    # Public: Should return the caret index of the line start
    # 
    # Returns index (Integer)
    def line_home() = raise NotImplementedError.new("Not implemented")

    # Public: Should return the caret index of the line end
    # 
    # Returns index (Integer)
    def line_end() = raise NotImplementedError.new("Not implemented")
    
    # Public: Should handle behavior when :enter is pressed
    # 
    # Returns nothing
    def on_enter() = raise NotImplementedError.new("Not implemented")

    # Public: Should transform pasted content into a string represenation.
    #         Used to inform different layouts where newlines might not exist.
    #
    # Returns transformed string
    def clean_paste(pasted) = raise NotImplementedError.new("Not implemented")

    # Public: Is this block copyable?
    def copyable? = true

    # ---
    # Helpers
    # ---
    
    # Public: does this form field have an error?
    # 
    # Returns Boolean
    def error? = !!form_item&.error?

    # Public: Is this block focused?
    # 
    # Returns Boolean
    def focused? = !!editable_first_node&.meta&.focused
    
    # Public: Focus this block
    # 
    # Returns Nothing
    def focus! = editable_first_node&.meta&.focus

    # Public: Convienence method for the attached font
    # 
    # Returns Hokusai::Font
    def user_font = Hokusai.fonts.get(font) || Hokusai.fonts.active

    # Public: Convienence method for the text that is rendered
    # 
    # Returns String
    def display_text = model.text

    # Public: Select the word at the x/y coordinates
    # 
    # pos - a Hokusai::Vec2
    # 
    # returns Nothing
    def select_word(pos) = model.select_word_at(char_index_at(pos))

    # Public: Extend selection to the char at x/y
    # 
    # pos - a Hokusai::Vec2
    # 
    # Returns nothing
    def extend_to(pos) = model.move(caret_index_at(pos), extend: true)

    # Public: Resets the blink timer
    def reset_blink = @editable_blink.reset

    # Public: Should we show a placeholder for this text?
    def show_placeholder? = placeholder && model.text.empty?

    # Public: Convienence method for the selection rect color
    def selection_color = sumi_theme.alpha(:selection, sumi_theme.selection_alpha)
    
    # Public: Should the blinking caret show this frame?
    def caret_visible? = ((Hokusai.monotonic - @editable_blink.start) % 1.0) < 0.55
    
    # Public: moves caret to x/y
    # 
    # pos - a Hokusai::Vec2
    # 
    # Returns nothing
    def place_caret(pos, extend: false)
      self.editable_goal_x = nil
      model.move(caret_index_at(pos), extend: extend)
    end

    def changed!
      @editable_goal_x = nil
      form_item&.change(model.text)
      emit("change", model.text.dup)
    end

    def sync_value
      current = value.to_s
      return if current == @editable_last_prop

      @editable_last_prop = current
      model.set(current) unless current == model.text
    end

    def before_render(canvas)
      sync_value
    end
    
    def track_focus(focus)
      return if focus == @editable_was_focused
      
      focus ? keyboard&.show(self) : keyboard&.hide(self)
      
      emit(focus ? "focus" : "blur")
      form_item&.blur(model.text) if @editable_was_focused
      
      @editable_was_focused = focus
    end

    # Public: Draws the box that the text lives in with focus animation.
    #         Call in consumers #render method
    # 
    # canvas - A Hokusai::Canvas
    # focus - is the block focused?
    # 
    # Returns nothing
    def draw_textbox(canvas, focus)
      x = canvas.x.round.to_f
      y = canvas.y.round.to_f
      w = canvas.width.round.to_f
      h = canvas.height.round.to_f

      fa = focus_anim(focus ? 1.0 : 0.0)
      bw = sumi_theme.shape_border

      border = error? ? sumi_theme.danger : Sumi.mix(border_color, focus_color, fa)
      line = error? ? sumi_theme.danger : glaze_color
      line_alpha = error? ? 255 : (255 * fa).round

      inset = min(rounding, h / 2.0)

      draw do
        sumi_bordered(x, y, w, h) do |command|
          command.radius = rounding
          command.color = background
          command.border_color = border
          command.border_width = sumi_theme.shape_border
        end

        if line_alpha > 2
          sumi_line(x + inset, y + h - bw - GLAZE - 1.0, w - inset * 2, GLAZE) do |command|
            command.color = line
            command.alpha = line_alpha
            command.radius = rounding
          end
        end
      end
    end

    def editable_first_node
      children?&.first&.node
    end

    # ----
    # Mouse Handlers
    # ----
    
    # Internal: Handler for mousedown/click events.
    #           Places caret under cursor
    #           If double clicked, select word under cursor.
    #           If triple clicked, select all the text.
    # 
    def editable_mousedown(event)
      return if @editable_mouse_down || !event.left.clicked

      focus!

      @editable_mouse_down = true
      @editable_granularity = case event.left.click_count
        when 2 then select_word(event.pos); :word
        when 3 then model.select_all; :all
        else place_caret(event.pos, extend: event.input.keyboard.shift); :char
        end
    end

    # Internal: Handler for mousemove events
    #           If mouse is down while moving, extend the selection
    # 
    def editable_mousemove(event)
      extend_to(event.pos) if @editable_mouse_down && @editable_granularity == :char
      @editable_mouse_down = false if event.left.up
    end
    
    def editable_mouseup(event)
      @editable_mouse_down = false if event.left.up
    end

    # ----
    # Touch Handlers
    # ----
    def editable_tap(event)
      keyboard&.show(self)
      place_caret(event.pos)
      focus!
    end

    def editable_doubletap(event)
      select_word(event.pos)
      @editable_touch_selecting = true
    end

    def editable_taphold(event)
      select_word(event.pos)
      @editable_touch_selecting = true
    end

    def editable_taprelease(event)
      @editable_touch_selecting = false
      @editable_drag = nil
    end

    def editable_drag(event)
      last = @editable_drag || event.pos
      dx, dy = event.pos.x - last.x, event.pos.y - last.y
      @editable_drag = event.pos
      @editable_touch_selecting ? extend_to(event.pos) : scroll_by(dx, dy)
    end

    # ---
    # Keyboard Handlers
    # ---
    def editable_keypress(event)
      return unless focused?

      editable_handle_key(event, :pressed)
      @editable_held = event.symbol
      @editable_held_timer = Hokusai::Util::Timer.new
      @editable_repeat_timer = Hokusai::Util::Timer.new
    end

    def editable_keydown(event)
      return unless focused? && @editable_held && event.symbol == @editable_held
      return unless @editable_held_timer.elapsed(REPEAT_DELAY) && @editable_repeat_timer.elapsed(REPEAT_RATE)

      editable_handle_key(event, :down)
      @editable_repeat_timer.reset
    end

    def editable_handle_key(event, type)
      modifier = event.ctrl || event.super
      alt = event.respond_to?(:alt) && event.alt
      shift = event.shift
      word = event.ctrl || alt
      sym = event.symbol

      if readonly
        emit("key", event)

        case event.symbol
        when :a then model.select_all if modifier
        when :c then return Hokusai.copy(model.selected_text) if modifier && model.selection && copyable?
        end
  
        return
      end

      @editable_goal_x = nil unless sym == :up || sym == :down

      case event.symbol
      when :a then return model.select_all if modifier
      when :c then return Hokusai.copy(model.selected_text) if modifier && model.selection && copyable?
      when :x
        if modifier && model.selection && copyable?
          Hokusai.copy(model.selected_text)
          model.delete_selection
          return changed!
        end
      when :v
        if modifier
          if (pasted = Hokusai.paste)
            model.insert(clean_paste(pasted))
            changed!
          end
          return
        end
      when :z
        if modifier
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
        move_vertical(event.symbol == :up ? -1 : 1, shift)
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

      if event.printable?(type) && !modifier
        model.insert(event.char)
        changed!
        reset_blink
      end
    end
  end
end