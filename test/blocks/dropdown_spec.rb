class DropdownSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::Dropdown) do
          id "dropdown"

          on(:change) {|value| @value = value }
          on(:query) { |value| @filter = value }

          each_child(Sumi::ListItem, :list) do |item|
            id "list_item"
            
            prop(:key) { item.value[:value] }
            prop(:title) { item.value[:label] }
            prop(:value) { item.value[:value] }
          end
        end
      end

      attr_accessor :filter, :value

      def list
        @list ||= [
          {label: "Pears", value: 1},
          {label: "Apples", value: 2},
          {label: "Oranges", value: 3},
          {label: "Plums", value: 4}
        ]

        if @filter.nil?
          @list
        else
          @list.select { |item| item[:label] =~ /#{@filter}/ }
        end
      end
    end
  end

  test "dropdown items can be filtered" do
    with_app(klass) do |client, app|
      client.block(".sumi_dropdown_textfield #sumi_editable") do |block|
        block.mousedown
        block.send_keys(["P", :enter])
      end

      list = client.blocks("#list_item")
      expect(list).not_to eql([]), "list is empty"

      labels = list.map do |block|
        block.prop("title")
      end

      expect(labels).to eql(["Pears", "Plums"])
    end
  end

  test "dropdown items can be picked" do
    with_app(klass) do |client, app|
      client.block(".sumi_dropdown_textfield").mousedown

      list = client.blocks("#list_item")
      expect(list).not_to eql([]), "list is empty"

      plums = list.find do |block|
        block.prop("title") == "Plums"
      end

      expect(plums).not_to be(nil), "list item isn't found"
      plums.click
      expect(app.value).to eql(4)
    end
  end
end