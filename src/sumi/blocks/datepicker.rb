require_relative "./datepicker/date_picker_day"
require_relative "./datepicker/date_picker_heading"
require_relative "./datepicker/date_picker_nav"

module Sumi
  class Datepicker < Hokusai::Block
    extend Sumi::Themed
    include Sumi::Animated

    HEADER_HEIGHT = 30.0
    HEADERS_HEIGHT = HEADER_HEIGHT * 2
    SIZE = 90

    attr_reader :date_model

    template do
      child(Hokusai::Blocks::Vblock) do
        prop :z do
          3
        end

        prop :padding do
          Hokusai::Padding.new(6.0, 6.0, 6.0, 6.0)
        end

        child(Hokusai::Blocks::Hblock) do
          prop :height do
            HEADER_HEIGHT
          end

          prop :outline do
            Hokusai::Outline.new(0.0, 0.0, 1.0, 0.0)
          end

          prop :outline_color do
            sumi_theme.border
          end

          child(Sumi::DatePickerNav) do
            id "sumi_datepicker_nav_left"
            static :cursor, "'pointer'"

            prop :direction do
              :prev
            end

            on :click do
              @date_model.month_prev

              compute_rows
            end
          end

          child(Sumi::DatePickerTitle) do
            id "sumi_datepicker_title"
            static :cursor, "'pointer'"

            prop :label do
              "#{@date_model.month_pretty} #{@date_model.year}"
            end

            on :click do
              @toggle_date = !@toggle_date
            end
          end

          child(Sumi::DatePickerNav) do
            id "sumi_datepicker_nav_right"
            static :cursor, "'pointer'"

            prop :direction do
              :next
            end

            on :click do
              @date_model.month_next

              compute_rows
            end
          end
        end

        child(Hokusai::Blocks::Vblock) do
          prop :background do
            sumi_theme.surface_field
          end
  
          prop :z do
            2
          end

          on :click do |event|
            event.stop
          end

          prop :height do
            ya = year_anim(@toggle_date ? 1 : 0)

            ((node.meta.get_prop(:height) - HEADER_HEIGHT) - 10.0) * ya
          end

          child(Hokusai::Blocks::Hblock) do
            show_if do
              @toggle_date
            end

            child(Sumi::Panel) do
              id "sumi_datepicker_month_panel"

              prop :scroll_width do
                3.0
              end

              child(Sumi::List) do
                id "sumi_datepicker_month_list"
                prop :value do
                  date_model.month
                end

                on :change do |month|
                  date_model.month = month
                  compute_rows
                end

                each_child(Sumi::ListItem, :months) do |month|
                  id "sumi_datepicker_month_list_item"

                  prop :key do
                    month.value[:month] 
                  end

                  prop :font_size do
                    14.0
                  end
          
                  prop :value do
                    month.value[:index] + 1
                  end

                  prop :title do
                    month.value[:month]
                  end
                end
              end
            end

            child(Sumi::Panel) do
              id "sumi_datepicker_year_panel"

              prop :scroll_width do
                3.0
              end
              
              child(Sumi::List) do
                id "sumi_datepicker_year_list"

                prop :value do
                  date_model.year
                end

                on :change do |year|
                  date_model.year = year
                  compute_rows

                  @toggle_date = false
                end
    
                each_child(ListItem, :years) do |year| 
                  id "sumi_datepicker_year_list_item"

                  prop :font_size do
                    14.0
                  end
            
                  prop :key do
                    year.value
                  end

                  prop :value do
                    year.value
                  end

                  prop "title" do
                    year.value.to_s
                  end
                end
              end
            end
          end
        end

        child(DatePickerHeading) do
          prop :height do
            HEADER_HEIGHT
          end
        end

        each_child(DatePickerWeek, :rows) do |row|
          prop :key do
            value = row.value
            key = "key-#{value.first[:view]}-#{value.first[:year]}-#{value.first[:month]}-#{value.first[:day]}"
            key
          end

          on :change do |value|
            emit("change", value)
          end

          prop :width do
            node.meta.get_prop(:width) - 12.0
          end

          prop :height do
            ((node.meta.get_prop(:height) - HEADERS_HEIGHT) / 6.0) - 2.0
          end

          prop :days do
            row.value
          end
        end
      end
    end

    inject :theme
    provide :date_model, :date_model

    computed :size, default: "sm"
    computed :min_date, default: nil
    computed :max_date, default: nil

    computed :min_year, default: 1950, convert: proc(&:to_i)
    computed :max_year, default: Time.now.year, convert: proc(&:to_i)

    computed :value, default: nil
    computed :type, default: :multiple, convert: proc(&:to_sym)

    animate :year_anim, duration: 0.15

    themed :border_color, :border_strong, convert: Hokusai::Color

    attr_reader :rows, :date_model

    def initialize(**args)
      super

      unless %w[single multiple range].include?(type.to_s)
        raise Hokusai::Error.new("Invalid datepicker type: #{type}") 
      end

      @date_model = DateModel.new(value, max: max_date, min: min_date, type: type)
      @last = value
      @last_type = type
      compute_rows
      compute_size
    end

    def months
      @months ||= begin
        months = []
        DateModel::MONTH_PRETTY.each_with_index do |(k, m), i|
          months << { month: m, index: i}
        end

        months
      end
    end

    def years
      @years ||= (min_year..max_year).to_a
    end

    def gen_key(value)
      "key-#{value.first[:year]}-#{value.first[:month]}-#{value.first[:day]}"
    end

    def render(canvas)
      if @last_type != type
        unless %w[single multiple range].include?(type.to_s)
          raise Hokusai::Error.new("Invalid datepicker type: #{type}") 
        end
        @date_model.type = type
        @last_type = type
      end

      if @last != value
        date_model.value = value
        compute_rows
        @last = value
        emit("change", date_model.value)
      end

      draw do
        sumi_raised(canvas.x - 2, canvas.y - 2, canvas.width + 4, canvas.height + 4) do |command|
          command.color = sumi_theme.surface_field
          command.radius = 20.0
          command.border_width = 2.0
          command.border_color = sumi_theme.border_strong
        end
      end

      yield canvas
    end

    private

    def compute_size
      case size
      when "sm" then square = 35.0
      when "md" then square = 50.0
      when "lg" then square = 100.0
      else 
        raise Hokusai::Error.new("Unsupported size #{size} for datepicker")
      end

      node.meta.set_prop(:width, square * 7)
      node.meta.set_prop(:height, square * 6 + HEADERS_HEIGHT)
    end

    def compute_rows
      m = date_model
      start = m.wday(m.year, m.month, 1)
      py, pm = m.prev_month_of(m.year, m.month)
      ny, nm = m.next_month_of(m.year, m.month)
      prev_len = m.days_in_month(py, pm)
      len = m.days_in_month(m.year, m.month)
      view = "#{m.year}-#{m.month}"

      cells = []

      i = 0
      while i < start
        cells << { year: py, month: pm, day: prev_len - start + 1 + i, outside: true, view: view }
        i += 1
      end

      d = 1
      while d <= len
        cells << { year: m.year, month: m.month, day: d, outside: false, view: view }
        d += 1
      end

      d = 1
      while cells.size < 42
        cells << { year: ny, month: nm, day: d, outside: true, view: view }
        d += 1
      end

      weeks = []
      i = 0
      while i < 42
        weeks << cells[i, 7]
        i += 7
      end

      @rows = weeks
      weeks
    end
  end
end
