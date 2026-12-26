module Sumi
  class DatePickerDay < Hokusai::Block
    extend Sumi::Themed
    include Sumi::Animated

    template do
      child(Hokusai::Blocks::Empty) do
        static :cursor, "'pointer'"
        on :hover do
          @hover = true

          date_model.hover_date(value[:year], value[:month], value[:day])
        end

        on :mouseout do
          @hover = false
        end

        on :click do
          @toggled = !@toggled
          date_model.select(value[:year], value[:month], value[:day])
          emit("change", date_model.value)
        end

        on :tap do
          @toggled = !@toggled

          emit("change", date_model.value)
        end
      end
    end

    inject :theme
    inject :date_model

    computed! :value

    animate :hover_anim, duration: 0.15
    animate :toggle_anim, duration: 0.15

    def render(canvas)
      hov = date_model.hovered?(value[:year], value[:month], value[:day])
      toggled = date_model.selected?([value[:year], value[:month], value[:day]])


      ha = hover_anim(hov ? 1 : 0)
      ta = toggle_anim(toggled ? 1 : ha)
      amount = [ha * 0.5, ta].max

      if amount > 0.01
        size = [canvas.width, canvas.height].min - 6.0
        x = canvas.x + (canvas.width - size) / 2.0
        y = canvas.y + (canvas.height - size) / 2.0

        draw do
          rect(x, y, size, size) do |command|
            command.color = Sumi.mix(sumi_theme.surface_field, sumi_theme.fill, amount)
            command.round = size / 2.0
          end
        end
      elsif hov
        draw do
          rect(x, y, size, size) do |command|
            command.color = sumi_theme.fill
          end
        end
      end

      label = value[:day].to_s
      size = (canvas.height * 0.4).round

      width, height = Hokusai.fonts.active.measure(label, size)
      draw do
        text(label, canvas.x + (canvas.width - width) / 2.0, canvas.y + (canvas.height - height) / 2.0) do |command|
          command.size = size
          command.color = value[:outside] ? Sumi.mix(sumi_theme.text, sumi_theme.surface, 0.6) : sumi_theme.text
        end
      end


      yield canvas
    end
  end

  class DatePickerWeek < Hokusai::Block
    extend Sumi::Themed

    template do
      child(Hokusai::Blocks::Hblock) do
        each_child(Sumi::DatePickerDay, :days) do |day|
          id "sumi_datepicker_day"

          prop :key do
            "#{day.value[:day]}-#{day.value[:month]}"
          end

          prop :value do
            day.value
          end

          on :change do |value|
            emit("change", value)
          end
        end
      end
    end

    computed! :days
  end
end