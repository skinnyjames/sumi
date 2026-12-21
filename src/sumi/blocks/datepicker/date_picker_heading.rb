module Sumi
  class DatePickerHeading < Hokusai::Block
    extend Sumi::Themed

    LABELS = %w[S M T W T F S]

    template do
      child(Hokusai::Blocks::Empty) do
      end
    end

    inject :theme

    def render(canvas)
      cell = canvas.width / 7.0
      size = (canvas.height * 0.5).round
      color = Sumi.mix(sumi_theme.text, sumi_theme.surface, 0.5)

      draw do
        LABELS.each_with_index do |label, i|
          width, height = Hokusai.fonts.active.measure(label, size)
          text(label, canvas.x + cell * i + (cell - width) / 2.0, canvas.y + (canvas.height - height) / 2.0) do |command|
            command.size = size
            command.color = color
          end
        end
      end

      yield canvas
    end
  end
end