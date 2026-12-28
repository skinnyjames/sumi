class ListSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::List) do
          on(:change) { |value| @value = value }
          on(:activate) { |value| @activated = value }

          each_child(Sumi::ListItem, :list) do |item|
            id "list_item"

            prop(:key) { item.value }
            prop(:title) { "Item #{item.value}" }
            prop(:value) { item.value }
          end
        end
      end

      attr_reader :value, :activated

      def list
        @list ||= [1, 2, 3, 4]
      end
    end
  end

  test "list items can be keyed up/down" do
    with_app(klass) do |client, app|
      client.block("#list_item").send_keys([:down, :down, :down, :up, :enter])

      expect(app.value).to eql(3)
      expect(app.activated).to eql(3)
    end
  end
end