module Sumi
  class Field < Hokusai::Block
    include Sumi::Calc
    extend Sumi::Themed

    template <<~EOF
    [template]
      vblock { :gap="GAP" }
        text.label { 
          :content="label_text" 
          :size="sumi_theme.size_text_sm" 
          :color="sumi_theme.text" 
          @height_updated="set_label_height" 
        }
        vblock { :height="sumi_theme.size_control" }
          slot
        text.feedback { width="100%" :content="feedback" :size="13" :color="support_color" @height_updated="set_feedback_height"}
    EOF

    uses(
      dynamic: Hokusai::Blocks::Dynamic,
      text: Sumi::Text,
      vblock: Hokusai::Blocks::Vblock,
      empty: Hokusai::Blocks::Empty
    )

    computed :label_text, default: nil
    computed :helper, default: nil
    computed :error, default: nil      # external, e.g. from a server
    computed :rule, default: nil       # ->(value) { "Required" if value.empty? }
    computed :disabled, default: false
    computed :placement, default: :top
    computed :label_width, default: 120.0

    inject :theme
    provide :form_item, :form_item
    
    GAP = 6.0
    LABEL_H = 16.0
    FEEDBACK_H = 16.0
    LABEL_SIZE = 13
    FEEDBACK_SIZE = 12

    attr_reader :form_item

    def initialize(**args)
      @form_item = FormItem.new(
        on_blur: ->(value) { validate(value) },
        on_change: ->(value) { validate(value) if @rule_error }
      )
      super
    end

    def support_color = current_error ? sumi_theme.danger : sumi_theme.text_muted

    def validate(value)
      @validated = true
      @rule_error = rule&.call(value)
      @form_item.error = current_error
    end

    def set_label_height(height) = @label_height = height
    def set_feedback_height(height) = @feedback_height = height
    def update_size(w, h) = @size_control = h

    def current_error = error || @rule_error
    def feedback = (current_error || helper).to_s
    def label_h = max(@label_height || 0.0, LABEL_H)
    def feedback_h = feedback.empty? ? 0.0 : max(@feedback_height || 0.0, FEEDBACK_H)

    def before_render(canvas)
      @form_item.error = current_error
      @form_item.disabled = disabled
      node.meta.set_prop(:height, label_h + sumi_theme.size_control + feedback_h + GAP * 2)
    end
  end
end
