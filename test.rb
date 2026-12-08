require_relative "./src/sumi"

module CGI
  HEX = "0123456789ABCDEF"

  def self.unreserved?(b)
    (b >= 0x30 && b <= 0x39) ||  # 0-9
    (b >= 0x41 && b <= 0x5A) ||  # A-Z
    (b >= 0x61 && b <= 0x7A) ||  # a-z
    b == 0x2D || b == 0x2E || b == 0x5F || b == 0x7E  # - . _ ~
  end

  def self.escape(str)
    out = ""
    str.each_byte do |b|
      if b == 0x20
        out << "%20"
      elsif unreserved?(b)
        out << b.chr
      else
        out << "%" << HEX[b >> 4] << HEX[b & 0x0F]
      end
    end
    out
  end

  def self.unescape(str)
    out = ""
    i = 0
    len = str.bytesize
    while i < len
      c = str.getbyte(i)
      if c == 0x2B  # '+'
        out << " "
        i += 1
      elsif c == 0x25 && i + 2 < len + 0 && (hex = str.byteslice(i + 1, 2)) && hex.bytesize == 2
        out << hex.to_i(16).chr
        i += 3
      else
        out << c.chr
        i += 1
      end
    end
    out
  end
end

class Test < Hokusai::Block
  include Sumi::Animated

  template do
    child(Sumi::Provider) do
      child(Hokusai::Blocks::Panel) do
        child(Hokusai::Blocks::Hblock) do
          prop :align do
            :start
          end
          prop :padding do
            Hokusai::Padding.new(20.0, 30.0, 0.0, 30.0)
          end
          static :gap, "30"
          prop :height do
            120.0
          end

          child(Sumi::Icon) do
            prop :type do
              :cigarette
            end

            prop :width do
              30.0
            end

            prop :size do
              30.0
            end
          end

          child(Sumi::Field) do
            static :width, "200.0"
            static :label_text, "'Email'"
            static :helper, "'We won\\'t share it'"

            prop :rule do
              ->(value) do
                unless value =~ /^\d+$/
                  "This value must be a number my friend.  Please consider typing in a number."
                end
              end
            end

            child(Sumi::TextField) do
              static :placeholder, "'you@example.com'"
              prop :password do
                true
              end
            end
          end

          child(Hokusai::Blocks::Hblock) do
            prop :align do
              "center"
            end

            prop :justify do
              "between"
            end

            child(Sumi::Switch) do
              prop :size do
                "lg"
              end
            end
          end
        end

        child(Hokusai::Blocks::Hblock) do
          prop :padding do
            Hokusai::Padding.new(20.0, 30.0, 0.0, 30.0)
          end
          prop :gap do
            30.0
          end
          prop :align do
            "center"
          end
          prop :height do
            120.0
          end

          child(Sumi::Tooltip) do
            prop :label do
              "Check it out!"
            end

            prop :direction do
              :right
            end
            child(Sumi::Checkbox) do
              prop :size do
                "med"
              end
            end
          end

          child(Sumi::Button) do
            prop :variant do
              "other"
            end

            prop :background do
              theme.warning
            end

            prop :content do
              "Cancel"
            end
          end
        end

        child(Hokusai::Blocks::Hblock) do
          prop :height do
            100.0
          end
          prop :gap do
            20.0
          end
          prop :padding do
            Hokusai::Padding.new(0.0, 20.0, 0.0, 20.0)
          end

          child(Sumi::Slider) do
            prop :value do 40 end
            prop :step do 10 end
          end

          child(Sumi::TextArea) do
            
          end
        end

        child(Hokusai::Blocks::Vblock) do
          prop :height do
            100.0
          end

          prop :padding do
            Hokusai::Padding.new(0.0, 20.0, 0.0, 20.0)
          end

          child(Sumi::Field) do
            static :label_text, "'Pick your fruit'"
            static :helper, "'We love that fruit'"
            prop :rule do
              ->(value) do
                next "Wrong Fruit!" if value == "apples"
                next "Need a selection" if value.nil? || value.empty?
              end
            end
          
            child(Sumi::Dropdown) do
              prop :width do
                "80%"
              end

              prop :format do
                ->(address) do
                  "#{title(address)}, #{subtitle(address)}"
                end
              end
              
              prop :empty do
                @addresses ||= []
                
                @addresses.empty?
              end

              on :query do |text|
                next if text.nil? || text.empty?

                fetch("https://geoffrey.skinnyjames.net/api/v1/us/geocode/#{CGI.escape(text)}", {method: "GET"}) do |res|
                  if res.code == 200
                    @addresses = res.body.json
                  else
                    p res
                  end
                end
              end

              each_child(Sumi::ListItem, :list) do |item|
                prop :key do
                  "key-#{item.value}"
                end

                prop :icon do
                  "cube"
                end

                prop :value do
                  item.value
                end

                prop :title do
                  title(item.value)
                end

                prop :subtitle do
                  subtitle(item.value)
                end
              end
            end
          end
        end

        child(Hokusai::Blocks::Hblock) do
          prop :padding do
            Hokusai::Padding.new(20.0, 30.0, 0.0, 30.0)
          end
          prop :height do
            120.0
          end
          child(Sumi::Field) do
            static :label_text, "'Pick your fruit'"
            static :helper, "'We love that fruit'"
            
            prop :rule do
              ->(value) do
                unless value != "pears"
                  "Wrong fruit!"
                end
              end
            end
      
            child(Sumi::RadioGroup) do
              static :align, "'start'"

              child(Sumi::Radio) do
                static :value, '"apples"'
              end

              child(Sumi::Radio) do
                static :value, '"bananas"'
              end

              child(Sumi::Tooltip) do
                prop :label do
                  "Don't choose this one!"
                end

                prop :direction do
                  :up
                end
                child(Sumi::Radio) do
                  static :value, '"pears"'
                end
              end
            end
          end
        end
    
        child(Hokusai::Blocks::Hblock) do
          static :gap, "30"
          prop :height do
            200.0
          end
          
          prop :padding do
            Hokusai::Padding.new(20.0, 30.0, 0.0, 30.0)
          end

          child(Sumi::Field) do
            static :width, "200.0"
            static :label_text, "'Email'"
            static :helper, "'We won\\'t share it'"

            prop :rule do
              ->(value) do
                unless value =~ /\d+/
                  "This value must be a number my friend.  Please consider typing in a number."
                end
              end
            end

            child(Sumi::TextField) do
              static :placeholder, "'you@example.com'"
            end
          end

          child(Sumi::Field) do
            static :label_text, "'Alright'"
            static :helper, "'We won\\'t share it'"

            child(Sumi::TextField) do
              static :placeholder, "'you@example.com'"
            end
          end
        end
      end
    end
  end

  attr_reader :theme
  
  animate :bouncy, duration: 0.3, ease: :out_back
  animate :shifty, duration: 0.4, ease: :out_quad

  def theme
    @theme ||= Sumi::Theme.default
  end

  def list
    @addresses ||= []
  end
  
  def title(address)
      capital = ->(str) do
        str ? str.downcase.gsub(/\b\w/) { |letter| letter.upcase } : nil
      end

      street = [
        address["address_number_prefix"],
        address["address_number"],
        address["address_number_suffix"],
        address["street_predirectional"],
        address["street_pretype"],
        capital.call(address["street_name"]),
        address["street_posttype"],
        address["street_postdirectional"]
      ].reject(&:nil?).join(" ")

      "#{street}#{address["unit"] ? " #{address["unit"]}" : ""}"
  end

  def subtitle(address)
    capital = ->(str) do
      str ? str.downcase.gsub(/\b\w/) { |letter| letter.upcase } : nil
    end

    "#{capital.call(address["postal_community"])}, #{address["state"]} #{address["zip_code"]}"
  end

  def render(canvas)
    @clicked =true
    p = shifty(@clicked ? 1 : 0)
    color = Sumi.mix(theme.text, theme.accent, p)
    bg = Sumi.mix(theme.surface, theme.bg, p)
    
    draw do
      rect(canvas.x, canvas.y, canvas.width, canvas.height) do |command|
        command.color = bg
      end
    end

    yield canvas
  end
end

Hokusai::Backend.run(Test) do |config|
  config.config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_WINDOW_HIGHDPI | HP_FLAG_MSAA_4X_HINT
  config.after_load do
    Hokusai.fonts.register "icons", Hokusai::Backend::Font.from_ext("assets/Phosphor.ttf", 126, Sumi::Icons::PHOSPHOR.values.join(""))
    Hokusai.fonts.register "default", Hokusai::Backend::Font.from_ext("assets/Rubik-Medium.ttf", 126)
    Hokusai.fonts.activate "default"
  end
end
