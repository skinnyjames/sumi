module Sumi
  class DateModel
    # Each trip of the Earth around the Sun takes about 365.2422 days
    EVERY_4_YEARS = 4 # 1460.9688 (add a day)
    EVERY_100_YEARS = 100 # 36524.22 (subtract a day)
    EVERY_400_YEARS = 400 # 146096.88 (add a day)
    
    attr_accessor :date

    DAYS = %w[sun mon tue wed thu fr sat]
    DAYS_PRETTY = %w[Sunday Monday Tuesday Wednesday Thursday Friday Saturday]
    
    MONTH_DAYS_MAP = {
      jan: 31,
      feb: 28,
      mar: 31,
      apr: 30,
      may: 31,
      jun: 30,
      jul: 31,
      aug: 31,
      sep: 30,
      oct: 31,
      nov: 30,
      dec: 31
    }

    MONTH_PRETTY = {
      jan: "January",
      feb: "February",
      mar: "March",
      apr: "April",
      may: "May",
      jun: "June",
      jul: "July",
      aug: "August",
      sep: "September",
      oct: "October",
      nov: "November",
      dec: "December",
    }

    MONTHS = MONTH_DAYS_MAP.keys
    MONTH_DAYS = MONTH_DAYS_MAP.values

    attr_accessor :month, :year, :day, :current, :from, :to, :type

    def month_pretty
      MONTH_PRETTY[MONTHS[@month - 1]]
    end

    def days_in_month(year, month)
      return 29 if month == 2 && leap?(year)
      MONTH_DAYS[month - 1]
    end

    def prev_month_of(year, month)
      month == 1 ? [year - 1, 12] : [year, month - 1]
    end

    def next_month_of(year, month)
      month == 12 ? [year + 1, 1] : [year, month + 1]
    end

    def wday(year, month, day)
      (days_before_month(year, month) + day) % 7
    end

    def initialize(value, max: nil, min: nil, type: :single)
      @selected = nil
      @selected_multi = []
      @selected_range_start = nil
      @selected_range_stop = nil
      @selected_range_hover = nil
      @selecting = false

      if value
        case type
        when :single
          @year = value[0]
          @month = value[1]
          @day = value[2]
          @selected = value
        when :range
          @year = value.last[0]
          @month = value.last[1]
          @day = value.last[2]
          @selected_range_start = value.first
          @selected_range_stop = value.last
        when :multiple
          @year = value.last[0]
          @month = value.last[1]
          @day = value.last[2]
          @selected_multi = value
        end
      else
        current = Time.now
        @month = current.month
        @year = current.year
        @day = current.wday
      end

      @max = max
      @min = min
      @type = type

      @error = nil
    end

    def value=(arr)
      case type
      when :single
        @year = arr[0]
        @month = arr[1]
        @day = arr[2]
        @selected = arr
      when :multiple
        @year = arr.last[0]
        @month = arr.last[1]
        @day = arr.last[2]
        @selected_multi = arr
      when :range
        if last = arr.last
          @year = last[0]
          @month = last[1]
          @day = last[2]
        end
        if last && after(last, arr[0])
          @selected_range_stop = last
          @selected_range_start = arr[0]
        elsif last
          @selected_range_stop = arr[0]
          @selected_range_start = last
        else
          @selected_range_start = arr[0]
        end
      end
    end

    def value
      case type
      when :single
        @selected
      when :multiple
        @selected_multi
      when :range
        [@selected_range_start, @selected_range_stop]
      end
    end

    def selecting?
      @selecting
    end

    def selected?(value)
      case type
      when :single
        value == @selected
      when :multiple
        @selected_multi.include?(value)
      when :range
        if @selected_range_stop.nil?
          return value == @selected_range_start
        end
        between(value, @selected_range_start, @selected_range_stop) || value == @selected_range_start || value == @selected_range_stop
      else
        false
      end
    end

    def hovered?(year, month, day)
      return unless type == :range && @selecting && !@selected_range_hover.nil?

      return true if [year, month, day] == @selected_range_hover

      if after(@selected_range_hover, @selected_range_start)
        between([year, month, day], @selected_range_start, @selected_range_hover)
      else
        between([year, month, day], @selected_range_hover, @selected_range_start)
      end
    end

    def hover_date(year, month, day)
      return unless type == :range && @selecting && !@selected_range_start.nil?

      @selected_range_hover = [year, month, day]
    end

    def select(year, month, day)
      case type
      when :single
        if @selected == [year, month, day]
          @selected = nil
          return
        end

        @selected = [year, month, day]
      when :multiple
        if @selected_multi.include?([year, month, day])
          @selected_multi.reject! { |arr| arr == [year, month, day] }
          return
        end
        @selected_multi << [year, month, day]
      when :range
        unless @selecting
          @selected_range_start = [year, month, day]
          @selected_range_stop = nil
          @selecting = true
          return
        end

        if [year, month, day] == @selected_range_start
          @selected_range_start = nil
          @selected_range_hover = nil
          @selecting = false
          return
        end
        
        if after(@selected_range_start, [year, month, day])
          @selected_range_stop = @selected_range_start.dup
          @selected_range_start = [year, month, day]
        else
          @selected_range_stop = [year, month, day]
        end

        @selected_range_hover = nil
        @selecting = false
      end
    end

    def between(current, from, to)
      after(current, from) && before(current, to)
    end

    def before(from, to)
      from[0] < to[0] || (from[0] == to[0] && from[1] < to[1]) || (from[0] == to[0] && from[1] == to[1] && from[2] < to[2])
    end

    def after(from, to)
      before(to, from)
    end

    def month_next
      if month >= 12
        self.month = 1
        self.year += 1
      else
        self.month += 1
      end
    end

    def month_prev
      if month <= 1
        self.month = 12
        self.year -= 1
      else
        self.month -= 1
      end
    end

    def year_next
      self.year += 1
    end

    def year_prev
      self.year -= 1
    end

    def wday(year, month, day)
      (days_before_month(year, month) + day) % 7
    end

    private

    def month_start(year, month)
      num = wday(year, month, 1)
      {
        day: num,
        short: DAYS[num],
        pretty: DAYS_PRETTY[num]
      }
    end

    def days_elapsed(year)
      last = year - 1
      (last * 365) + (last / EVERY_4_YEARS) - (last / EVERY_100_YEARS) + (last / EVERY_400_YEARS)
    end

    def days_before_month(year, month)
      days = days_elapsed(year)
      days += 1 if leap?(year) && month > 2
      days += MONTH_DAYS[0...(month - 1)].sum
      days
    end

    def leap?(year)
      ((year % EVERY_4_YEARS).zero? && !(year % EVERY_100_YEARS).zero?) || (year % EVERY_400_YEARS).zero?
    end
  end
end