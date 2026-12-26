class TooltipSpec < Sumi::Test
  let(:klass) do
    Class.new(Hokusai::Block) do
      template do
        child(Sumi::RadioGroup) do
          id "group"
          prop(:gap) { 50.0}
          child(Sumi::Tooltip) do
            prop(:label) { "Okay orange" }
            child(Sumi::Radio) do
              id "oranges"
              prop(:value) { 1 }
              prop(:label) { "oranges" }
            end
          end
          child(Sumi::Tooltip) do
            prop(:label) { "Okay pear" }
            child(Sumi::Radio) do
              id "pears"
              prop(:value) { 2 }
              prop(:label) { "pears" }
            end
          end
        end
      end
    end
  end

  test "tooltip is visible on hover" do
    with_app(klass) do |client, app|
      client.block("#pears").hover
      expect(client.block("#group .sumi_tooltip_bubble").prop("label")).to eql("Okay pear")
    end
  end
end