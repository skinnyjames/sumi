class RadioSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::RadioGroup) do
          id "group"

          on :change do |value|
            @value = value
          end

          child(Sumi::Radio) do
            id "apples"
            prop(:value) { 1 }
            prop(:label) { "apples" }
          end
          child(Sumi::Radio) do
            id "oranges"
            prop(:value) { 2 }
            prop(:label) { "oranges" }
          end
          child(Sumi::Radio) do
            id "pears"
            prop(:value) { 3 }
            prop(:label) { "pears" }
          end
        end
      end

      attr_reader :value
    end
  end

  test "clicking toggles radio value" do
    with_app(klass) do |client, app|
      client.block("#oranges").click
      expect(app.value).to eql(2)
      client.block("#pears").click
      expect(app.value).to eql(3)
      client.block("#apples").click
      expect(app.value).to eql(1)
    end
  end
end