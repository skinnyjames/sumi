module Sumi
  class DropdownPanel < Hokusai::Block
    extend Sumi::Themed

    template <<-EOF
    [template]
    panel {
      :radius="sumi_theme.shape_radius_card"
      :border_width="sumi_theme.shape_border"
      :border_color="sumi_theme.border_strong"
      :background="sumi_theme.surface_field"
      :padding="pad"
      :reserve_scroll="false"
      @click="prevent"
      @content_height="emit_content_height"
    }
      list.sumi_dropdown_list
        slot
    EOF

    uses(
      panel: Sumi::Panel,
      list: Sumi::List
    )

    inject :theme

    computed :show, default: false
    computed :pad, default: Hokusai::Padding.new(8.0,8.0,8.0,8.0), convert: Hokusai::Padding

    def emit_content_height(height) = emit("content_height", height)
    def prevent(event) = event.stop
  
    def render(canvas)
      return unless show

      yield canvas
    end
  end

  class Dropdown < Hokusai::Block
    include Sumi::Animated
    extend Sumi::Themed
    style <<-EOF
    [style]
    panel {
      rounding: 0.3;
      outline: outline(2.0, 2.0, 2.0, 2.0);
      outline_color: rgb(22,22,22);
    }

    clipped { 
      z: 2;
      ztarget: "parent";
    }
    EOF

    template <<-EOF
    [template]
    vblock { :gap="10.0" }
      text_field.sumi_dropdown_textfield { 
        :value="field_value"
        :placeholder="placeholder" 
        @click="prevent" 
        @change="on_type"
        @submit="on_submit"
        @mousedown="on_press"
        @focus="open_panel" 
        @blur="close_panel" 
        @move="on_move"
      }
      dropdown_panel { @content_height="set_content_height" :show="panel_visible" z="2" :height="dheight" }
        slot
    EOF

    uses(
      vblock: Hokusai::Blocks::Vblock,
      dropdown_panel: Sumi::DropdownPanel,
      text_field: Sumi::TextField,
    )

    inject :theme
    inject :form_item
    provide :list, :list_state

    animate :panel_anim, duration: 0.15

    computed :value, default: nil
    computed :format, default: ->(v) { v.to_s }
    computed :empty, default: false
    computed :placeholder, default: "Choose an option", convert: proc(&:to_s)
    computed :trigger, default: "submit", convert: proc(&:to_s)
    computed :dropdown_height, default: 160.0, convert: proc(&:to_f)
    
    attr_reader :list_state, :show_panel

    def prevent(event) = event.stop
    def set_content_height(height) = @content_height = height

    def dheight
      pa = panel_anim(panel_visible ? 1 : 0)
      min(@content_height || dropdown_height, dropdown_height) * pa
    end

    def panel_visible = @show_panel && !empty

    def on_type(v)
      @field_value = v
      emit("query", v) if trigger == "change"
    end

    def on_press(event)
      return unless event.left.clicked

      event.stop
      open_panel
    end

    def on_move(dir)
      return open_panel unless @show_panel

      list_state.move(dir)
    end

    def on_submit(v)
      return list_state.select(list_state.value) if list_state.moved

      emit("query", v) if trigger == "submit"
    end

    def field_value
      @field_value
    end

    def initialize(**args)
      super

      @field_value = value && format.call(value)
      @show_panel = false
      @list_state = ListState.new(
        ->(v) do
          @field_value = format.call(v)
          emit("query", nil) unless filtering?
          close_panel
          form_item&.commit(v)
          emit("change", v)
        end,
        ->(v) do
          list_state.select(v) if list_state.moved
          emit("activate", v)
        end,
        ->(v) {}
      )
    end
    
    def filtering? = @field_value != format.call(list_state.value)
    def below_field = Hokusai::Boundary.new(sumi_theme.size_control, 0.0, 0.0, 0.0)

    def open_panel(*args)
      @show_panel = true
    end

    def close_panel
      @show_panel = false
    end
  end
end