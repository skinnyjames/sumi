module Sumi
  class DatePickerNav < Hokusai::Block
    extend Sumi::Themed
    include Sumi::Animated

    template do
      child(Hokusai::Blocks::Empty) do
        on :hover do
          @hover = true
        end

        on :mouseout do
          @hover = false
        end

        on :click do
          emit(:press)
        end

        on :tap do
          emit(:press)
        end
      end
    end

    inject :theme
    computed! :direction
    animate :hover_anim, duration: 0.15

    def render(canvas)
      ha = hover_anim(@hover ? 1 : 0)
      size = [canvas.width, canvas.height].min - 6.0
      x = canvas.x + (canvas.width - size) / 2.0
      y = canvas.y + (canvas.height - size) / 2.0
      label = direction == :prev ? "<" : ">"
      font_size = (size * 0.6).round
      width, height = Hokusai.fonts.active.measure(label, font_size)

      draw do
        if ha > 0.01
          rect(x, y, size, size) do |command|
            command.color = Sumi.mix(sumi_theme.surface_field, sumi_theme.fill, ha * 0.5)
            command.round = size / 2.0
          end
        end

        text(label, canvas.x + (canvas.width - width) / 2.0, canvas.y + (canvas.height - height) / 2.0) do |command|
          command.size = font_size
          command.color = sumi_theme.text
        end
      end

      yield canvas
    end
  end

  class DatePickerTitle < Hokusai::Block
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Empty) do
      end
    end

    inject :theme
    computed! :label

    def render(canvas)
      size = (canvas.height * 0.45).round
      width, height = Hokusai.fonts.active.measure(label, size)

      draw do
        text(label, canvas.x + (canvas.width - width) / 2.0, canvas.y + (canvas.height - height) / 2.0) do |command|
          command.size = size
          command.color = sumi_theme.text
        end
      end

      yield canvas
    end
  end

  class DatePickerNavbar < Hokusai::Block
    
  end
end