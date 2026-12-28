# Sumi

A component library for hokusai-pocket.

![img](/demo/screenshot.png)

# Difference between stock hokusai-pocket components

Claude was used to initially iterate on some these components, especially in approaching different strategies for handling
text input.  Splitting out the text model and layout into separate classes makes the approach a lot cleaner that stock hokusai.

Components have since been refactored and rewritten by hand.

There is also an editable theme.

## Animations

Sumi extends `Hokusai::Block` with an animation API.

```ruby
class Foo < Hokusai::Block
  # include mixin to expose the `animate` class method
  include Sumi::Animated
  
  template do
    child(Hokusai::Blocks::Empty) do
      on :click do |evt|
        @clicked = !@clicked
      end
    end
  end

  animate :click_anim, duration: 0.15, ease: :out_cubic

  def render(canvas)
    # will return a value between 0 and 1 based on the click handler and the animation's current value
    ca = click_anim(@clicked ? 1 : 0)
    # mix two colors based on the animated value
    red = Hokusai::Color.new(255, 0, 0)
    blue = Hokusai::Color.new(0, 0, 255)
    clr = Sumi.mix(red, blue, ca)

    # render with the animated color
    draw do
      rect(canvas.x, canvas.y, canvas.width, canvas.height) do |command|
        command.color = clr
      end
    end

    yield canvas
  end
end
```
