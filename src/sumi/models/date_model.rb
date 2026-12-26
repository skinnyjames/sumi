module Sumi
  # Public: A model to track a calendar
  # 
  # Examples
  # 
  #   model = Sumi::DateModel.new([2026, 12, 10], type: range)
  #   model.days_in_month(2026, 12) => 31
  #
  class DateModel
    # Each trip of the Earth around the Sun takes about 365.2422 days
    # https://www.britannica.com/place/How-long-does-Earth-take-to-orbit-the-Sun
    # 
    # Over time we need to account for this extra time via leap years
    EVERY_4_YEARS = 4 # 1460.9688 (add a day)
    EVERY_100_YEARS = 100 # 36524.22 (subtract a day)
    EVERY_400_YEARS = 400 # 146096.88 (add a day)
    
    attr_accessor :date

    DAYS = %w[sun mon tue wed thu fri sat]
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

    # Public: A pretty version of current month
    def month_pretty
      MONTH_PRETTY[MONTHS[@month - 1]]
    end

    # Public: Returns the number of days in a given month
    # 
    # year - the 4 digit year that the month exists in
    # month - the month (1-12)
    # 
    # Returns count of days in the month (Integer)
    def days_in_month(year, month)
      return 29 if month == 2 && leap?(year)
      MONTH_DAYS[month - 1]
    end

    # Public: Clamps previous month to the last year
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # 
    # Returns the previous month if in the same year, or the previous month in the last year
    def prev_month_of(year, month)
      month == 1 ? [year - 1, 12] : [year, month - 1]
    end

    # Public: Clamps next month to the next year
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # 
    # Returns the next month if in the same year, or the next month in the next year
    def next_month_of(year, month)
      month == 12 ? [year + 1, 1] : [year, month + 1]
    end

    # Public: Returns the weekday index for a given day
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # day - the day as an integer
    # 
    # Returns a value between 0 and 6
    def wday(year, month, day)
      (days_before_month(year, month) + day) % 7
    end

    def initialize(value, max: nil, min: nil, type: :single)
      @selected = nil
      @max = max
      @min = min
      @error = nil
      @type = type
      @max = max
      @min = min
      @selected_multi = []
      @selecting = false

      today = Time.now
      @year, @month, @day = today.year, today.month, today.day
    
      self.value = value if value
    end

    # Public: Change the selected / calendar date. Behavior changes by type
    # 
    # Examples
    # 
    #   model = Sumi::DateModel.new([2026, 12, 10], type: single)
    #   model.value = [2025, 10, 12]
    #   model.selected #=> [2025, 10, 12]
    #   #
    #   model.type = :range
    #   model.value = [[2026, 10, 20], [2014, 3, 2]]
    #   model.selected_range_start #=> [2014, 3, 2]
    #   model.selected_range_stop #=> [2026, 10, 20]
    def value=(arr)
      case type
      when :single
        @selected = arr
        show(arr)
      when :multiple
        @selected_multi = arr || []
        show(@selected_multi.last)
      when :range
        start, stop = arr
        start, stop = stop, start if start && stop && after(start, stop)

        @selected_range_start = start
        @selected_range_stop = stop
        show(stop || start)
      end
    end

    # Public: Returns the selected date value.  Changes by type
    # 
    # Returns [year, month, day] (:single), [[year, month, day], [...]] (:multiple), [[start_year, start_month, start_day], [stop_year, stop_month, stop_day]] (:range)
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

    # Public: Is the consumer currently selecting?
    # 
    # Returns Boolean
    def selecting?
      @selecting
    end

    # Public: check if a date is selected
    # 
    # value - an array of [year, month, day]
    # 
    # Returns Boolean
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

    # Public: check if a date is hovered (for ranges)
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # day - the day
    # 
    # Returns true date is between the start and hovered range
    def hovered?(year, month, day)
      return unless type == :range && @selecting && !@selected_range_hover.nil?

      return true if [year, month, day] == @selected_range_hover

      if after(@selected_range_hover, @selected_range_start)
        between([year, month, day], @selected_range_start, @selected_range_hover)
      else
        between([year, month, day], @selected_range_hover, @selected_range_start)
      end
    end

    # Public: sets the currently hovered date
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # day - the day
    # 
    # Returns nothing
    def hover_date(year, month, day)
      return unless type == :range && @selecting && !@selected_range_start.nil?

      @selected_range_hover = [year, month, day]
    end

    # Public: Selects the date. If is a range, starts the selection.
    # 
    # year - the 4 digit year
    # month - the 2 digit month
    # day - the day
    # 
    # Returns nothing
    def select(year, month, day)
      case type
      when :single
        if @selected == [year, month, day]
          @selected = nil
          return
        end

        @selected = [year, month, day]
      when :multiple
        date = [year, month, day]
        if @selected_multi.include?(date)
          @selected_multi -= [date]
        else
          @selected_multi += [date]
        end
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

    # Public: Is the date between the other provided dates?
    # 
    # current - the date to check
    # from - is current after this date?
    # to - is current before this date?
    # 
    # Returns true if current is between from and to
    def between(current, from, to)
      after(current, from) && before(current, to)
    end

    # Public: Does a date occur before another one?
    # 
    # from - the date to check
    # to - is from before this date?
    # 
    # Returns true if from is before to
    def before(from, to)
      from[0] < to[0] || (from[0] == to[0] && from[1] < to[1]) || (from[0] == to[0] && from[1] == to[1] && from[2] < to[2])
    end

    # Public: Does a date occur after another one?
    # 
    # from - the date to check
    # to - is from after this date?
    # 
    # Returns true if from is after to
    def after(from, to)
      before(to, from)
    end

    # Public: Move the calendar to the next month, and update the year if needed
    # 
    # Returns nothing
    def month_next
      if month >= 12
        self.month = 1
        self.year += 1
      else
        self.month += 1
      end
    end

    # Public: Move the calendar to the previous month, and update the year if needed
    # 
    # Returns nothing
    def month_prev
      if month <= 1
        self.month = 12
        self.year -= 1
      else
        self.month -= 1
      end
    end

    # Public: Move the calendar to the next year
    def year_next
      self.year += 1
    end

    # Public: Move the calendar to the previous year
    def year_prev
      self.year -= 1
    end

    private

    # Internal: Moves the calendar to a date
    def show(date)
      return unless date

      @year, @month, @day = date
    end

    def month_start(year, month)
      num = wday(year, month, 1)
      {
        day: num,
        short: DAYS[num],
        pretty: DAYS_PRETTY[num]
      }
    end

    # Internal: Return the number of days since Monday, 0(A.D) for the year
    # 
    # year - the year to check
    # 
    # Returns a count of days with leap years included
    def days_elapsed(year)
      last = year - 1
      (last * 365) + (last / EVERY_4_YEARS) - (last / EVERY_100_YEARS) + (last / EVERY_400_YEARS)
    end

    # Internal: Return the number of days before the start of a month
    # 
    # year - the year of the month
    # month - the month
    # 
    # Returns a count of days with leap years included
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