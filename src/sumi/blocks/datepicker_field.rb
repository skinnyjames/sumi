module Sumi
  class DatepickerField < Hokusai::Block
    include Sumi::Animated
    
    template do
      child(Hokusai::Blocks::Vblock) do
        prop :justify do
          "center"
        end

        prop :gap do
          25.0
        end

        child(Sumi::TextField) do
          prop :value do
            if @value
              case type
              when :single
                "#{@value[1]}/#{@value[2]}/#{@value[0]}"
              when :multiple
                @value.map { |value| "#{value[1]}/#{value[2]}/#{value[0]}" }.join(",")
              when :range
                s = @value[0]
                e = @value[1]
                a = []
                a << "#{s[1]}/#{s[2]}/#{s[0]}" if s
                a << "#{e[1]}/#{e[2]}/#{e[0]}" if e
                a.join("-")
              end
            end
          end

          on :submit do |value|
            parse_value(value)
          end

          on :focus do
            @show_datepicker = true
          end

          on :blur do
            @show_datepicker = false
          end
        end

        child(Hokusai::Blocks::Vblock) do
          show_if do
            focused? || @show_datepicker
          end

          child(Sumi::Datepicker) do
            static :type, "'single'"

            prop(:type) { type }
            prop(:value) { value || @value }
            prop(:size) { size }
            prop(:min_date) { min_date } 
            prop(:max_date) { max_date } 
            prop(:min_year) { min_year } 
            prop(:max_year) { max_year } 
            prop(:z) { 3 }

            on :change do |value|
              @value = value

              emit("change", value)
            end
          end
        end
      end
    end

    animate :toggle_anim, duration: 0.12

    computed :size, default: "sm"
    computed :min_date, default: nil
    computed :max_date, default: nil

    computed :min_year, default: 1950, convert: proc(&:to_i)
    computed :max_year, default: Time.now.year, convert: proc(&:to_i)

    computed :value, default: nil
    computed :type, default: :multiple, convert: proc(&:to_sym)

    SINGLE_REGEX = /(\d{1,2}\/\d{1,2}\/\d{4})/
    RANGE_REGEX = /(\d{1,2}\/\d{1,2}\/\d{4})-(\d{1,2}\/\d{1,2}\/\d{4})/
    MULTI_REGEX = /(\d{1,2}\/\d{1,2}\/\d{4},?)+/

    def parse_value(val)
      case type
      when :single
        if match = SINGLE_REGEX.match(val)
          @value = formalize(match[1].split("/"))
        end
      when :multiple
        if match = MULTI_REGEX.match(val)
          value = match[0].split(",").map {|date| formalize(date.split("/"))}
          @value = value
        end
      when :range
        if match = RANGE_REGEX.match(val)
          value = [formalize(match[1].split("/")), formalize(match[2].split("/"))]
          @value = value
        end
      end
    end

    def formalize(arr)
      narr = [arr[2]&.to_i, arr[0]&.to_i, arr[1]&.to_i].reject(&:nil?)
      narr.empty? ? nil : narr
    end

    def focused?
      focus_within?(children.first)
    end

    def focus_within?(block)
      return false unless block
      return true if block.node&.meta&.focused

      block.children.any? { |child| focus_within?(child) }
    end
  end
end