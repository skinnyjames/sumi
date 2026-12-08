require_relative "../src/sumi"

# One todo: checkbox, title (struck through when done), delete button.
class TodoRow < Hokusai::Block
  include Sumi::Animated
  extend Sumi::Themed

  style <<~EOF
  [style]
  row {
    align: "center";
    gap: 14.0;
    padding: padding(0.0, 12.0, 0.0, 12.0);
  }

  check {
    width: 28.0;
  }

  delete {
    content: "Delete";
    variant: "other";
    width: 96.0;
  }
  EOF

  template <<~EOF
  [template]
    hblock { ...row @hover="on_hover" @mouseout="on_out" }
      checkbox { ...check :checked="done" @change="toggle" }
      empty
      button { ...delete @click="remove" }
  EOF

  uses(
    hblock: Hokusai::Blocks::Hblock,
    empty: Hokusai::Blocks::Empty,
    checkbox: Sumi::Checkbox,
    button: Sumi::Button
  )

  inject :theme

  computed! :todo

  animate :hover_anim, duration: 0.12

  HEIGHT = 64.0
  INSET = 12.0 + 28.0 + 14.0   # row padding + checkbox + gap

  def done = !!todo[:done]
  def title = todo[:title].to_s

  def on_hover(*) = @hovered = true
  def on_out(*) = @hovered = false
  def toggle(*) = emit("toggle", todo[:id])
  def remove(*) = emit("remove", todo[:id])

  def before_layout(canvas)
    node.meta.set_prop(:height, HEIGHT)
  end

  def render(canvas)
    t = sumi_theme
    ha = hover_anim(@hovered ? 1 : 0)
    a = (255 * ha).round

    sz = t.size_text
    x = canvas.x + INSET
    ty = (canvas.y + (canvas.height - sz) / 2.0).round.to_f
    str = title
    w = Hokusai.fonts.active.measure(str, sz)[0]
    color = done ? t.text_faint : t.text
    strike = done
    fill = t.fill

    draw do
      if a > 2
        sumi_rect(canvas.x + 4.0, canvas.y + 3.0, canvas.width - 8.0, canvas.height - 6.0) do |c|
          c.color = Sumi.color(fill, a)
          c.radius = 10.0
        end
      end

      text(str, x, ty) do |c|
        c.color = color
        c.size = sz
      end

      if strike
        rect(x, (ty + sz / 2.0 + 1.0).round.to_f, w, 2.0) { |c| c.color = color }
      end
    end

    yield canvas
  end
end

class TodoApp < Hokusai::Block
  style <<~EOF
  [style]
  page {
    padding: padding(28.0, 32.0, 24.0, 32.0);
    gap: 16.0;
  }

  heading {
    content: "Todo";
    size: 34;
    height: 48.0;
  }

  entry {
    gap: 12.0;
    height: 46.0;
  }

  draft {
    placeholder: "What needs doing?";
  }

  addButton {
    content: "Add";
    width: 100.0;
  }

  list {
    border_width: 2.0;
    radius: 18.0;
    padding: padding(8.0, 8.0, 8.0, 8.0);
  }

  footer {
    height: 46.0;
    align: "center";
    justify: "between";
  }

  count {
    size: 15;
  }

  clearButton {
    content: "Clear done";
    variant: "other";
    width: 140.0;
  }
  EOF

  template <<~EOF
  [template]
    provider
      vblock { ...page }
        text { ...heading :color="heading_color" }
        hblock { ...entry }
          text_field { ...draft :value="draft" @change="set_draft" @submit="add" }
          button { ...addButton @click="add" }
        panel { ...list :border_color="border" :background="field" }
          [for="todo in todos"]
            row { :key="todo_key(todo)" :todo="todo" @toggle="toggle" @remove="remove" }
        hblock { ...footer }
          text { ...count :content="left_label" :color="muted" }
          button { ...clearButton @click="clear_done" }
  EOF

  uses(
    provider: Sumi::Provider,
    vblock: Hokusai::Blocks::Vblock,
    hblock: Hokusai::Blocks::Hblock,
    text: Hokusai::Blocks::Text,
    text_field: Sumi::TextField,
    button: Sumi::Button,
    panel: Sumi::Panel,
    row: TodoRow
  )

  attr_reader :todos, :draft

  def initialize(**args)
    @todos = []
    @draft = ""
    @next_id = 1
    super
  end

  def theme = @theme ||= Sumi::Theme.default
  def heading_color = theme.text
  def muted = theme.text_muted
  def border = theme.border
  def field = theme.surface_field

  def todo_key(todo) = "todo-#{todo[:id]}"

  def left_label
    n = @todos.count { |t| !t[:done] }
    "#{n} #{n == 1 ? "item" : "items"} left"
  end

  def set_draft(text)
    @draft = text
  end

  def add(*)
    title = @draft.strip
    return if title.empty?

    @todos = @todos + [{ id: @next_id, title: title, done: false }]
    @next_id += 1
    @draft = ""
  end

  # Replace the hash (not mutate) so the loop diff sees the change.
  def toggle(id)
    @todos = @todos.map { |t| t[:id] == id ? t.merge(done: !t[:done]) : t }
  end

  def remove(id)
    @todos = @todos.reject { |t| t[:id] == id }
  end

  def clear_done(*)
    @todos = @todos.reject { |t| t[:done] }
  end

  def render(canvas)
    bg = theme.bg
    draw do
      rect(canvas.x, canvas.y, canvas.width, canvas.height) { |c| c.color = bg }
    end

    yield canvas
  end
end

Hokusai::Backend.run(TodoApp) do |config|
  config.width = 560
  config.height = 720
  config.config_flags = HP_FLAG_WINDOW_RESIZABLE | HP_FLAG_WINDOW_HIGHDPI | HP_FLAG_MSAA_4X_HINT
  config.after_load do
    Hokusai.fonts.register "icons", Hokusai::Backend::Font.from_ext("assets/Phosphor.ttf", 126, Sumi::Icons::PHOSPHOR.values.join(""))
    Hokusai.fonts.register "default", Hokusai::Backend::Font.from_ext("assets/Rubik-Medium.ttf", 126)
    Hokusai.fonts.activate "default"
  end
end