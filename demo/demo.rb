require_relative "../src/sumi"

# A campsite reservation form: the whole Sumi kit, in Trailhead.

# Raised card with a title. Children go in the slot.
class Card < Hokusai::Block
  extend Sumi::Themed

  style <<~EOF
  [style]
  body {
    padding: padding(18.0, 22.0, 20.0, 22.0);
    gap: 14.0;
  }

  heading {
    size: 29.0;
    height: 34.0;
  }
  EOF

  template <<~EOF
  [template]
    vblock { ...body }
      text { ...heading :content="title" :color="title_color" :font="heading_font" :padding="title_pad" }
      slot
  EOF

  uses(
    vblock: Hokusai::Blocks::Vblock,
    text: Hokusai::Blocks::Text
  )

  inject :theme

  computed! :title
  computed :icon, default: nil

  ICON = 20.0
  ICON_GAP = 10.0

  def title_color = sumi_theme.text
  def heading_font = sumi_theme.font_heading
  def title_pad = Hokusai::Padding.new(0.0, 0.0, 0.0, icon ? ICON + ICON_GAP : 0.0)

  def render(canvas)
    t = sumi_theme
    x, y = canvas.x.round.to_f, canvas.y.round.to_f
    w, h = canvas.width.round.to_f, canvas.height.round.to_f
    lift = t.shape_lift
    r = t.shape_radius_card
    bw = t.shape_border
    sh, bg, bc = t.shadow, t.surface, t.border_strong
    glyph = icon && Sumi::Icons::PHOSPHOR[icon.to_sym]
    ifont = Hokusai.fonts.get("Sumi/icons")
    ic = t.accent
    ix = x + 22.0
    iy = y + 18.0 + 2.0

    draw do
      sumi_rect(x, y + lift, w, h) do |c|
        c.color = sh
        c.radius = r
      end

      sumi_bordered(x, y, w, h) do |c|
        c.radius = r
        c.color = bg
        c.border_color = bc
        c.border_width = bw
      end

      if glyph && ifont
        text(glyph, ix, iy) do |c|
          c.font = ifont
          c.size = ICON
          c.color = ic
        end
      end
    end

    yield canvas
  end
end

# Sunset stripes badge for the header.
class Sunset < Hokusai::Block
  extend Sumi::Themed

  template <<~EOF
  [template]
    empty
  EOF

  uses(empty: Hokusai::Blocks::Empty)

  inject :theme

  def before_layout(canvas)
    node.meta.set_prop(:width, 56.0)
  end

  def render(canvas)
    t = sumi_theme
    x = canvas.x.round.to_f
    cy = (canvas.y + canvas.height / 2.0).round.to_f
    colors = [t.warning, t.accent, t.danger]

    draw do
      colors.each_with_index do |color, i|
        sumi_pill(x, cy - 16.0 + i * 12.0, 56.0 - i * 10.0, 8.0) { |c| c.color = color }
      end
    end

    yield canvas
  end
end

class Demo < Hokusai::Block
  style <<~EOF
  [style]
  page {
    padding: padding(28.0, 36.0, 28.0, 36.0);
    gap: 24.0;
    height: 1010.0;
  }

  header {
    height: 64.0;
    gap: 18.0;
    align: "center";
  }

  titles {
    gap: 2.0;
  }

  title {
    content: "Book a campsite";
    size: 30;
    height: 38.0;
  }

  subtitle {
    content: "Hocking Hills to Lake Erie. Pick a spot, we'll hold it.";
    size: 15;
    height: 20.0;
  }

  columns {
    gap: 24.0;
    height: 800.0;
  }

  column {
    gap: 24.0;
  }

  whoCard {
    title: "Who's coming";
    icon: "user";
    height: 300.0;
  }

  whereCard {
    title: "Where";
    icon: "map_pin";
    height: 452.0;
  }

  tripCard {
    title: "Your trip";
    icon: "tent";
    height: 300.0;
  }

  notesCard {
    title: "Anything else?";
    icon: "note_pencil";
    height: 452.0;
  }

  parkItem {
    icon: "tree";
  }

  rowIcon {
    width: 22.0;
    size: 20.0;
  }

  nameField {
    label_text: "Name";
    helper: "As it appears on your ID";
  }

  name {
    placeholder: "Ada Lovelace";
  }

  emailField {
    label_text: "Email";
    helper: "We'll send the permit here";
  }

  email {
    placeholder: "you@example.com";
  }

  parkField {
    label_text: "Park";
    helper: "Type to filter";
  }

  park {
    placeholder: "Choose a park";
  }

  siteField {
    label_text: "Site type";
    helper: "Cabins sell out first";
  }

  sites {
    align: "start";
  }

  nightsRow {
    height: 24.0;
    justify: "between";
  }

  label {
    size: 15;
  }

  nightsLabel {
    content: "Nights";
    size: 15;
  }

  nights {
    min: 1;
    max: 14;
    step: 1;
  }

  toggleRow {
    height: 40.0;
    gap: 12.0;
    align: "center";
  }

  dogTip {
    label: "Leashes required on trails";
    direction: "right";
  }

  dogLabel {
    content: "Bringing a dog";
    size: 15;
  }

  fireLabel {
    content: "Campfire permit";
    size: 15;
  }

  notes {
    placeholder: "Accessibility needs, late arrival, the name of your dog...";
    rows: 9;
  }

  footer {
    height: 56.0;
    gap: 14.0;
    align: "center";
  }

  summary {
    size: 15;
  }

  cancel {
    content: "Start over";
    variant: "other";
    width: 140.0;
  }

  reserve {
    content: "Reserve";
    width: 140.0;
  }
  EOF

  template <<~EOF
  [template]
    provider
      panel
        vblock { ...page }
          hblock { ...header }
            sunset
            vblock { ...titles }
              text { ...title :color="ink" :font="heading_font" }
              text { ...subtitle :color="muted" }

          hblock { ...columns }
            vblock { ...column }
              card { ...whoCard }
                field { ...nameField :rule="required" }
                  text_field { ...name :value="name" @change="set_name" }
                field { ...emailField :rule="email_rule" }
                  text_field { ...email :value="email" @change="set_email" }

              card { ...whereCard }
                field { ...parkField :rule="required" }
                  dropdown { :format="park_label" @query="filter_parks" @change="set_park" }
                    [for="park in parks"]
                      list_item { ...parkItem :key="park_key(park)" :value="park" :title="park_name(park)" :subtitle="park_region(park)" }
                field { ...siteField }
                  radio_group { ...sites @change="set_site" }
                    radio { value="Tent" }
                    radio { value="RV" }
                    radio { value="Cabin" }

            vblock { ...column }
              card { ...tripCard }
                hblock { ...nightsRow }
                  text { ...nightsLabel :color="ink" }
                  text { ...label :content="nights_label" :color="accent" }
                slider { ...nights :value="nights" @change="set_nights" }
                hblock { ...toggleRow }
                  tooltip { ...dogTip }
                    checkbox { :checked="dog" @change="set_dog" }
                  icon { ...rowIcon :type="dog_icon" }
                  text { ...dogLabel :color="ink" }
                hblock { ...toggleRow }
                  switch { @change="set_fire" }
                  icon { ...rowIcon :type="fire_icon" }
                  text { ...fireLabel :color="ink" }

              card { ...notesCard }
                text_area { ...notes :value="notes" @change="set_notes" }

          hblock { ...footer }
            text { ...summary :content="summary" :color="muted" }
            button { ...cancel @click="reset" }
            button { ...reserve @click="reserve" }
  EOF

  uses(
    provider: Sumi::Provider,
    panel: Sumi::Panel,
    vblock: Hokusai::Blocks::Vblock,
    hblock: Hokusai::Blocks::Hblock,
    text: Hokusai::Blocks::Text,
    sunset: Sunset,
    card: Card,
    field: Sumi::Field,
    text_field: Sumi::TextField,
    text_area: Sumi::TextArea,
    dropdown: Sumi::Dropdown,
    list_item: Sumi::ListItem,
    radio_group: Sumi::RadioGroup,
    radio: Sumi::Radio,
    slider: Sumi::Slider,
    checkbox: Sumi::Checkbox,
    switch: Sumi::Switch,
    tooltip: Sumi::Tooltip,
    button: Sumi::Button,
    icon: Sumi::Icon
  )

  PARKS = [
    ["Hocking Hills", "Logan, Hocking County"],
    ["Mohican", "Loudonville, Ashland County"],
    ["Salt Fork", "Lore City, Guernsey County"],
    ["Burr Oak", "Glouster, Athens County"],
    ["East Harbor", "Marblehead, Lake Erie"],
    ["Shawnee", "Portsmouth, Scioto County"],
    ["Alum Creek", "Delaware, Delaware County"],
    ["Pymatuning", "Andover, Ashtabula County"],
    ["Lake Hope", "McArthur, Vinton County"]
  ]

  attr_reader :name, :email, :nights, :dog, :notes

  def initialize(**args)
    reset
    super
  end

  # --- theme ---

  def theme = @theme ||= Sumi::Theme.default
  def ink = theme.text
  def muted = theme.text_muted
  def accent = theme.accent
  def heading_font = theme.font_heading
  def dog_icon = :dog
  def fire_icon = :campfire

  # --- parks ---

  def parks
    return PARKS if @query.nil? || @query.empty?
    q = @query.downcase
    PARKS.select { |n, r| n.downcase.include?(q) || r.downcase.include?(q) }
  end

  def park_key(park) = "park-#{park[0]}"
  def park_name(park) = park[0]
  def park_region(park) = park[1]
  def park_label = ->(park) { park ? park[0] : "" }

  # --- rules ---

  def required = ->(v) { "Required" if v.nil? || v.to_s.strip.empty? }
  def email_rule = ->(v) { "That doesn't look like an email" unless v.to_s =~ /.+@.+\..+/ }

  # --- events ---

  def set_name(v) = @name = v
  def set_email(v) = @email = v
  def filter_parks(q) = @query = q
  def set_park(p) = @park = p
  def set_site(s) = @site = s
  def set_nights(n) = @nights = n.to_i
  def set_dog(v) = @dog = v
  def set_fire(v) = @fire = v
  def set_notes(v) = @notes = v

  def reset(*)
    @name = ""
    @email = ""
    @query = nil
    @park = nil
    @site = nil
    @nights = 2
    @dog = false
    @fire = false
    @notes = ""
    @reserved = false
  end

  def reserve(*)
    @reserved = !@name.strip.empty? && @park
  end

  # --- labels ---

  def nights_label = "#{@nights} #{@nights == 1 ? "night" : "nights"}"

  def summary
    return "Reserved. See you at #{@park[0]}!" if @reserved

    parts = []
    parts << (@name.strip.empty? ? "Someone" : @name.strip)
    parts << (@park ? @park[0] : "somewhere nice")
    parts << @site.downcase if @site
    parts << nights_label
    parts << "with a dog" if @dog
    parts << "fire permit" if @fire
    parts.join("  ·  ")
  end

  def render(canvas)
    bg = theme.bg
    draw do
      rect(canvas.x, canvas.y, canvas.width, canvas.height) { |c| c.color = bg }
    end

    yield canvas
  end
end

Hokusai::Backend.run(Demo) do |config|
  config.width = 1040
  config.height = 860
  config.config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_WINDOW_HIGHDPI | HP_FLAG_MSAA_4X_HINT
  config.after_load do
    Hokusai.fonts.register "icons", Hokusai::Backend::Font.from_ext("assets/Phosphor.ttf", 126, Sumi::Icons::PHOSPHOR.values.join(""))
    Hokusai.fonts.register "default", Hokusai::Backend::Font.from_ext("assets/Rubik-Medium.ttf", 126)
    Hokusai.fonts.register Sumi::Theme.default.font_heading, Hokusai::Backend::Font.from_ext("assets/Arvo-Bold.ttf", 126)
    Hokusai.fonts.activate "default"
  end
end