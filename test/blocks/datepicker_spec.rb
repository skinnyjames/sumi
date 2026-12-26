class DatepickerSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Datepicker) do
          prop(:type) { @type }
          prop(:value) { @value }
          prop(:min_date) { @min_date }
          prop(:max_date) { @max_date }
          prop(:min_year) { @min_year }
          prop(:max_year) { @max_year }

          on(:change) { |value| @date = value }
        end
      end

      attr_accessor :type, :value, :min_date, :max_date, :min_year,
                    :max_year, :date

      def initialize(**args)
        super

        @type = "single"
      end
    end
  end

  test "navigation works over months" do
    with_app(klass) do |client, app|
      app.value = [2026, 12, 01]
      expect(client.block("#sumi_datepicker_title").prop("label")).to eql("December 2026")
      client.block("#sumi_datepicker_nav_left").click
      expect(client.block("#sumi_datepicker_title").prop("label")).to eql("November 2026")
      2.times { client.block("#sumi_datepicker_nav_right").click }
      expect(client.block("#sumi_datepicker_title").prop("label")).to eql("January 2027")
    end
  end

  test "year/month dropdowns work" do
    with_app(klass, height: 500.0) do |client, app|
      app.value = [2026, 12, 01]
      app.min_year = 1980
      client.block("#sumi_datepicker_title").click

      march = client.blocks("#sumi_datepicker_month_list_item").find do |block|
        block.prop("title") == "March"
      end

      year = nil
      y = 0.0
      client.blocks("#sumi_datepicker_year_list_item").each do |block|
        y += block.prop("height") || 0.0
        if block.prop("title") == "1985"
          year = block
          break
        end
      end

      expect(year).not_to be(nil)
      client.block("#sumi_datepicker_year_panel").invoke("scroll_to", y - 100.0)

      march.click
      year.click

      expect(client.block("#sumi_datepicker_title").prop("label")).to eql("March 1985")      
    end
  end

  test "min/max date prevents selection" do
    
  end

  test "min/max year filters dropdowns" do
    
  end

  def select_date(client, year, month, day)
    day = client.blocks("#sumi_datepicker_day").find do |block|
      value =  block.prop("value")

      arr = [value["year"], value["month"], value["day"]] 
      arr == [year, month, day]
    end

    expect(day).not_to be(nil), "day is nil"
    day.click
  end

  test "single picker picks the date" do
    with_app(klass) do |client, app|
      app.value = [2026, 12, 01]
      select_date(client, 2026, 12, 20)
      expect(app.date).to eql([2026, 12, 20])

      select_date(client, 2026, 12, 02)
      expect(app.date).to eql([2026, 12, 02])
    end
  end

  test "multi pickers picks multiple dates" do
    with_app(klass) do |client, app|
      app.type = "multiple"
      app.value = [[2026, 12, 01]]
      select_date(client, 2026, 12, 20)
      select_date(client, 2026, 12, 02)
      expect(app.date).to eql([[2026, 12, 01], [2026, 12, 20], [2026, 12, 02]])
      select_date(client, 2026, 12, 20)
      expect(app.date).to eql([[2026, 12, 01], [2026, 12, 02]])
    end
  end

  test "range picker picks date ranges" do
    with_app(klass) do |client, app|
      app.type = "range"
      app.value = [[2026, 12, 01], [2026, 12, 01]]
      select_date(client, 2026, 12, 20)
      select_date(client, 2026, 12, 02)
      expect(app.date).to eql([[2026, 12, 02], [2026, 12, 20]])
      select_date(client, 2026, 12, 20)
      expect(app.date).to eql([[2026, 12, 20], nil])
      select_date(client, 2026, 12, 25)
      expect(app.date).to eql([[2026, 12, 20], [2026, 12, 25]])
    end
  end
end