module Sumi
  class RadioState
    attr_accessor :value

    def initialize(on_select)
      @value = nil
      @on_select = on_select
    end

    def selected?(v) = @value == v
    def select(v)
      return if @value == v
      @value = v
      @on_select.call(v)
    end
  end

  class Radio < Hokusai::Block
    include Sumi::Calc
    include Sumi::Animated
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
        static :cursor, "'pointer'"
        on :click do
          radio_group.select(value)
        end

        on :tap do
          radio_group.select(value)
        end

        on :hover do
          @hovered = true
        end

        on :mouseout do
          @hovered = false
        end
      end
    end

    inject :theme
    inject :radio_group
    themed :font_size, :size_text
    themed :border, :shape_border

    computed! :value
    computed :radius, default: 10.0, convert: proc(&:to_f)
    computed :label, default: nil
    computed :padding, default: [0.0, 15.0, 0.0, 15.0], convert: Hokusai::Padding

    animate :select_anim, duration: 0.15
    animate :hover_anim, duration: 0.15

    def selected? = radio_group.selected?(value)
    def ensure_label = label || value
    def midpoint(canvas) = canvas.y + (canvas.height / 2.0)

    def before_layout(canvas)
      w, _ = Hokusai.fonts.active.measure(ensure_label, font_size)

      node.meta.set_prop(:width, (radius / 2.0) + w.round.to_f + padding.width + 10.0)
      node.meta.set_prop(:height, sumi_theme.size_control)
    end

    def render(canvas)
      sa = select_anim(selected? ? 1 : 0)
      ha = hover_anim(@hovered ? 1 : 0)

      bclr = Sumi.mix(sumi_theme.border, sumi_theme.text, ha)
      bfclr = Sumi.mix(sumi_theme.surface, sumi_theme.bg, ha)
      tclr = Sumi.mix(sumi_theme.text_muted, sumi_theme.text, sa)
      fclr = Sumi.mix(bfclr, sumi_theme.text_muted, sa)
      sclr = Sumi.mix(fclr, sumi_theme.surface, sa)

      draw do
        circle(canvas.x + radius, midpoint(canvas), radius) do |command|
          command.color = bclr
        end

        circle(canvas.x + radius, midpoint(canvas), radius - border) do |command|
          command.color = fclr
        end

        circle(canvas.x + radius, midpoint(canvas), radius / 2.0) do |command|
          command.color = sclr
        end

        text(ensure_label, canvas.x + radius * 2.5, midpoint(canvas) - radius) do |command|
          command.color = tclr
          command.size = font_size
        end
      end

      yield canvas
    end
  end

  class RadioGroup < Hokusai::Block
    extend Sumi::Themed
    template <<-EOF
    [template]
      dynamic { :vertical="false" @size_updated="on_size" :align="align" :gap="gap" :justify="justify" }
        slot
    EOF

    uses(hblock: Hokusai::Blocks::Hblock, dynamic: Hokusai::Blocks::Dynamic)
    
    inject :theme
    inject :form_item
    provide :radio_group, :radio_group
    computed :justify, default: nil, convert: proc(&:to_sym)
    computed :align, default: nil, convert: proc(&:to_sym)
    computed :gap, default: 10.0, convert: proc(&:to_f)

    attr_reader :radio_group

    def on_size(w, h)
      node.meta.set_prop(:width, w)
    end

    def before_layout(canvas)
      node.meta.set_prop(:height, sumi_theme.size_control)
    end

    def initialize(**args)
      super

      on_select = ->(value) do
        form_item&.commit(value)

        emit("change", value)
      end
      
      @radio_group = RadioState.new(on_select)
    end
  end
end
