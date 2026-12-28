module Sumi
  class ListState
    attr_accessor :value
    attr_accessor :reveal
    attr_accessor :moved

    def initialize(on_select, on_activate, on_move = on_select)
      @value = nil
      @items = []
      @on_select = on_select
      @on_activate = on_activate
      @on_move = on_move
    end

    def register(item) = (@items << item unless @items.include?(item))
    def unregister(item) = @items.delete(item)
    def selected?(v) = @value == v
    def clear_items = @items.clear

    def select(v)
      @value = v
      @moved = false
      @on_select.call(v)
    end

    def activate(v) = @on_activate.call(v)   # double-click / enter

    def move(delta)
      i = @items.index { |it| it.value == @value } || -1
      move_to(clamp(i + delta, 0, @items.size - 1))
    end

    def move_to(i)
      return if @items.empty?
      @value = @reveal = @items[i].value
      @moved = true
      @on_move.call(@value)
    end

    private

    def clamp(v, lo, hi) = v < lo ? lo : (v > hi ? hi : v)
  end

  class List < Hokusai::Block
    extend Sumi::Themed

    template <<-EOF
    [template]
      slot
    EOF

    uses(panel: Hokusai::Blocks::Panel)

    inject :form_item
    inject :list

    computed :value, default: nil
    provide :list, :list_state

    attr_reader :list_state

    def initialize(**args)
      super

      @list_state = list || ListState.new(
        ->(v) { form_item&.select(v); emit("change", v) },
        ->(v) { emit("activate", v)}
      )
    end

    def before_render(canvas)
      list_state.clear_items

      if value != @last_prop
        @last_prop = value
        @list_state.value = value
      end

      height = children.sum do |child|
        child.node.meta.get_prop(:height) || 0.0
      end

      node.meta.set_prop(:height, height)
    end
  end

  class ListItem < Hokusai::Block
    include Sumi::Animated
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
        static :cursor, "'pointer'"
        id "sumi_list_item"

        on :click do |event|
          next unless @visible
          next unless in_panel?(event.pos)
          list&.select(value)
          list&.activate(value) if event.left.click_count == 2
        end

        on :tap do |_| 
          next unless @visible
          next unless in_panel?(event.pos)
          list&.select(value) 
        end

        on :hover do |event| @hovered = in_panel?(event.pos) end
        on :mouseout do |_| @hovered = false end
        on :keypress do |event|
          case event.symbol
          when :up    then list.move(-1)
          when :down  then list.move(1)
          when :home  then list.move_to(0)
          when :end   then list.move_to(-1)
          when :enter
            event.stop
            list.activate(list.value)
          end
        end
      end
    end

    inject :theme
    inject :list
    inject :panel_bounds
    inject :panel_offset
    inject :panel_control
    
    computed! :value
    computed :title, default: nil
    computed :subtitle, default: nil
    computed :icon, default: nil
    computed :padding, default: [8.0, 14.0, 8.0, 14.0], convert: Hokusai::Padding

    themed :font_size, :size_text

    animate :hover_anim, duration: 0.12
    animate :select_anim, duration: 0.12

    SUB_SIZE = 12
    ICON = 18.0

    def visible?(canvas)
      return true unless panel_bounds
      y, h = panel_bounds
      canvas.y + canvas.height > y && canvas.y < y + h
    end

    def in_panel?(pos)
      return true unless panel_bounds
      y, h = panel_bounds
      pos.y >= y && pos.y < y + h
    end

    def selected? = !!list&.selected?(value)

    def before_layout(canvas)
      list&.register(self)
      h = padding.height + font_size + (subtitle ? SUB_SIZE + 4 : 0)
      node.meta.set_prop(:height, h.to_f)
    end

    def render(canvas)
      @visible = visible?(canvas)
  
      if list&.reveal == value
        panel_control&.scroll_into_view(canvas.y, canvas.y + canvas.height)
        list.reveal = nil
      end

      unless @visible
        @hovered = false
        return
      end

      t = sumi_theme
      ha = hover_anim(@hovered ? 1 : 0)
      sa = select_anim(selected? ? 1 : 0)

      bg = Sumi.mix(Sumi.mix(t.surface_field, t.fill, ha), t.surface, sa)
      x = canvas.x + padding.left
      x += ICON + 10.0 if icon
      ty = canvas.y + padding.top

      draw do
        a = (255 * max(ha, sa)).round
        if a > 2
          sumi_rect(canvas.x + 4.0, canvas.y + 2.0, canvas.width - 8.0, canvas.height - 4.0) do |c|
            c.color = Sumi.color(t.fill, a)
            c.radius = 8.0
          end
        end

        if sa > 0.01
          sumi_pill(canvas.x + 8.0, canvas.y + 8.0, 3.0, (canvas.height - 16.0) * sa) { |c| c.color = t.accent }
        end

        if icon && (font = Hokusai.fonts.get("Sumi/icons"))
          text(Icons::PHOSPHOR[icon.to_sym], canvas.x + padding.left, canvas.y + (canvas.height - ICON) / 2.0) do |c|
            c.font = font
            c.size = ICON
            c.color = t.text_muted
          end
        end

        text(title.to_s, x, ty) { |c| c.size = font_size; c.color = t.text }

        if subtitle
          text(subtitle.to_s, x, ty + font_size + 4) { |c| c.size = SUB_SIZE; c.color = t.text_muted }
        end

        # hairline between rows
        rect(canvas.x + padding.left, canvas.y + canvas.height - 1.0, canvas.width - padding.width, 1.0) { |c| c.color = t.divider }
      end

      yield canvas
    end
  end
end
