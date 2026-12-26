module Sumi
  class Switch < Hokusai::Block
    include Sumi::Animated
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
        prop :cursor do
          "pointer"
        end

        on :click do |event|
          @toggled = value.nil? ? !@toggled : !value

          form_item&.change(@toggled)
          emit("change", @toggled)
        end

        on :tap do
          @toggled = value.nil? ? !@toggled : !value

          @toggled = !@toggled

          form_item&.change(@toggled)
          emit("change", @toggled)
        end

        on :hover do |event|
          @hovered = true
        end

        on :mouseout do |event|
          @hovered = false
        end
      end
    end

    inject :theme
    inject :form_item

    themed :color, :text

    animate :hover_anim, duration: 0.15
    animate :toggle_anim, duration: 0.15
    
    computed :value, default: false
    computed :disabled, default: false
    computed :rounding, default: 4.0, convert: proc(&:to_f)
    computed :size, default: nil

    def initialize(**args)
      super

      @hovered = false
      @toggled = !!value
    end

    def compute_size
      case size
      when "sm"  then w, h = 36.0, 18.0
      when "lg"  then w, h = 56.0, 28.0
      else            w, h = 44.0, 22.0
      end

      @w, @h = w, h
      node.meta.set_prop(:width, w)
      node.meta.set_prop(:height, sumi_theme.size_control)
    end

    def before_layout(canvas)
      compute_size
    end

    def render(canvas)
      x, w = canvas.x.round.to_f, canvas.width.round.to_f
      h = @h
      y = (canvas.y + (canvas.height - h) / 2.0).round.to_f
      roundness = rounding * 2.0 / min(w, h)
      ta = toggle_anim(@toggled ? 1 : 0)
      ha = hover_anim(@hovered ? 1 : 0)
      
    
      clr = Sumi.mix(sumi_theme.text_muted, sumi_theme.surface, ta)
      hbg = Sumi.mix(sumi_theme.surface_field, sumi_theme.fill, ha)
      oclr = Sumi.mix(sumi_theme.border, sumi_theme.border_strong, ha)
      # oclr = Sumi.mix(oclr, sumi_theme.border_strong, ta)
      bg = Sumi.mix(hbg, Hokusai::Color.new(0,0,0,0), ta)
    
      pos = x + (w - h) * ta
      @content_texture ||= begin
        mask = Hokusai::Texture.init(w.to_i, h.to_i)
        mask.clear

        commands = Hokusai::Commands.new
        commands.rect(0.0, 0.0, w, h) do |command|
          command.color = Hokusai::Color.new(255, 255, 255, 255)
          command.round = 1.0
        end
        mask.apply(commands.queue)

        tex = Hokusai::Texture.init(w.to_i, h.to_i)
        tex.clear
        acommands = Hokusai::Commands.new

        stripes = sumi_theme.pattern_stripes
        stripe_height = h / stripes.size
        i = 0.0
        stripes.each do |color|
          acommands.rect(0.0, i, w.to_f, stripe_height.to_f) do |command|
            command.color = Hokusai::Color.convert(color)
          end
          i += stripe_height
        end

        acommands.blend_mode_begin("mask")
          acommands.texture(mask, 0.0, 0.0) do |f|
            f.width = w.to_f
            f.height = h.to_f
          end
        acommands.blend_mode_end
        
        tex.apply(acommands.queue)
        tex
      end

      draw do
        bw = sumi_theme.shape_border
        sumi_pill(x,y,w,h) do |command|
          command.color = oclr
        end

        texture(@content_texture, x + 2, y + 2) do |command|
          command.width = w - 4
          command.height = h - 4
        end


        sumi_pill(x + 2.0, y + 2.0, w - 4, h - 4) do |command|
          command.color = bg
        end

        circle((pos + h / 2.0), y + h / 2.0, h / 2.0 - 5.0) do |command|
          command.color = sumi_theme.border_strong
        end
        circle((pos + h / 2.0), y + h / 2.0, h / 2.0 - 7.0) do |command|
          command.color = clr
        end

      end

      yield canvas
    end
  end
end
