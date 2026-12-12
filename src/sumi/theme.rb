module Sumi
  # Trailhead: park-tee stripes, speckled stoneware, streamline pills.
  #
  # Naming:
  #   colors          role[_variant][_state]   text_muted, border_focus
  #   everything else category_name            size_control, shape_lift, style_fill
  class Theme
    TYPES = {
      color:   [->(v) { Hokusai::Color.convert(v) },
                ->(c) { c.a == 255 ? [c.r, c.g, c.b] : [c.r, c.g, c.b, c.a] }],
      colors:  [->(v) { v.map { |c| Hokusai::Color.convert(c) } },
                ->(v) { v.map { |c| c.a == 255 ? [c.r, c.g, c.b] : [c.r, c.g, c.b, c.a] } }],
      padding: [->(v) { Hokusai::Padding.convert(v) },
                ->(p) { [p.top, p.right, p.bottom, p.left] }],
      float:   [->(v) { v.to_f }, ->(v) { v }],
      int:     [->(v) { v.to_i }, ->(v) { v }],
      string:  [->(v) { v.to_s }, ->(v) { v }],
      symbol:  [->(v) { v.to_sym }, ->(v) { v.to_s }],
      any:     [->(v) { v }, ->(v) { v }]
    }

    SCHEMA = {}

    def self.field(name, type, default)
      SCHEMA[name] = [type, default]
      attr_reader name
      define_method(:"#{name}=") { |v| set(name, v) }
    end

    # -- color roles ----------------------------------------------------------
    field :bg,              :color, [239, 228, 207]   # oatmeal
    field :surface,         :color, [250, 243, 227]   # cream: cards, sheets
    field :surface_field,   :color, [255, 251, 242]   # input fill
    field :text,            :color, [58, 42, 31]      # umber
    field :text_muted,      :color, [110, 88, 71]
    field :text_faint,      :color, [150, 130, 108]
    field :border,          :color, [205, 185, 154]   # sand, at rest
    field :border_strong,   :color, [58, 42, 31]      # umber, hover / raised
    field :border_focus,    :color, [216, 130, 46]    # orange glaze line
    field :divider,         :color, [228, 213, 187]
    field :fill,            :color, [243, 226, 196]   # selected / hovered rows
    field :selection,       :color, [221, 167, 58]    # mustard text selection
    field :shadow,          :color, [58, 42, 31]      # printed lift shadow
    field :accent,          :color, [180, 83, 42]     # rust
    field :on_accent,       :color, [250, 243, 227]
    field :danger,          :color, [158, 52, 36]
    field :success,         :color, [127, 143, 94]    # sage
    field :warning,         :color, [221, 167, 58]    # mustard
    field :pattern_stripes, :colors, [[180, 83, 42], [216, 130, 46], [221, 167, 58], [127, 143, 94]]

    # -- type -----------------------------------------------------------------
    field :font_body,       :string, "Sumi/default"           # registered font names
    field :font_heading,    :string, "Sumi/heading"
    field :size_text,       :int, 16
    field :size_text_sm,    :int, 13
    field :size_heading,    :int, 24

    # -- size / shape ---------------------------------------------------------
    field :size_control,     :float, 46.0
    field :size_control_pad, :padding, [0.0, 20.0, 0.0, 20.0]
    field :shape_radius,     :float, 999.0            # fraction of the short side: 1.0 = pill
    field :shape_radius_card,:float, 18.0             # px, for cards and sheets
    field :shape_border,     :float, 2.0
    field :shape_lift,       :float, 4.0

    # -- motion ---------------------------------------------------------------
    field :motion_duration, :float, 0.14
    field :motion_ease,     :symbol, :out_cubic

    # -- alpha ----------------------------------------------------------------
    field :selection_alpha, :int, 110

    attr_reader :name

    def self.default = (@default ||= new)
    def self.from_json(str) = from_h(JSON.parse(str))

    def self.from_h(hash)
      opts = { name: hash["name"] || "trailhead" }
      SCHEMA.each_key do |key|
        value = hash[key.to_s]
        opts[key] = value unless value.nil?
      end
      new(**opts)
    end

    def initialize(name: "trailhead", **values)
      @name = name
      @alphas = {}
      SCHEMA.each do |key, (_type, default)|
        set(key, values.key?(key) ? values[key] : default)
      end
    end

    # Cached translucent variant: theme.alpha(:selection, theme.selection_alpha)
    def alpha(key, a)
      @alphas[[key, a]] ||= begin
        c = send(key)
        Hokusai::Color.new(c.r, c.g, c.b, a)
      end
    end

    # Copy another theme's values into this one, in place (provisions are mutated in place).
    def apply(other)
      @name = other.name
      SCHEMA.each_key { |key| instance_variable_set(:"@#{key}", other.send(key)) }
      @alphas.clear
      self
    end

    def to_h
      hash = { "name" => name }
      SCHEMA.each do |key, (type, _)|
        value = send(key)
        hash[key.to_s] = value.nil? ? nil : TYPES[type][1].call(value)
      end
      hash
    end

    def to_json(*) = to_h.to_json

    private

    def set(key, raw)
      @alphas.clear
      type = SCHEMA[key][0]
      raw = raw.dup if raw.is_a?(Array) || raw.is_a?(String)   # mruby can't dup numbers or symbols
      value = raw.nil? ? nil : TYPES[type][0].call(raw)
      instance_variable_set(:"@#{key}", value)
    end
  end
end
