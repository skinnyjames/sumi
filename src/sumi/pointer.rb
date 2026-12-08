module Sumi
  class Pointer
    HANDLERS = {
      mousedown:  :pointer_mousedown, 
      mousemove:  :pointer_mousemove, 
      mouseup:    :pointer_mouseup,
      tapdown:    :pointer_tapdown, 
      drag:       :pointer_drag, 
      taprelease: :pointer_taprelease,
      doubletap:  :pointer_doubletap, 
      taphold:    :pointer_taphold
    }

    EVENTS = <<-EOF
    @mousedown="pointer_mousedown"
    @mousemove="pointer_mousemove"
    @mouseup="pointer_mouseup"
    @tapdown="pointer_tapdown"
    @drag="pointer_drag"
    @taprelease="pointer_taprelease"
    @doubletap="pointer_doubletap"
    @taphold="pointer_taphold"
    EOF

    def self.events(node)
      HANDLERS.each do |event, handler|
        node.on(event) { handler }
      end
    end

    def pointer_down(pos, count); end
    def pointer_move(pos); end
    def pointer_up(pos); end
    def pointer_hold(pos, duration); end

    def pressed? = !!@pointer_pressed
    def touch? = !!@pointer_touch

    # mousedown and tapdown repeat while held, so only the first one counts
    def pointer_mousedown(event)
      return if @pointer_pressed || !event.left.down

      @pointer_pressed = true
      @pointer_touch = false
      pointer_down(event.pos, event.left.click_count)
    end

    def pointer_mousemove(event)
      pointer_move(event.pos) if @pointer_pressed
    end

    def pointer_mouseup(event)
      return unless @pointer_pressed && event.left.up

      @pointer_pressed = false
      pointer_up(event.pos)
    end

    def pointer_tapdown(event)
      return if @pointer_pressed

      @pointer_pressed = true
      @pointer_touch = true
      pointer_down(event.pos, 1)
    end

    def pointer_drag(event)
      pointer_move(event.pos) if @pointer_pressed
    end

    def pointer_taprelease(event)
      return unless @pointer_pressed

      @pointer_pressed = false
      pointer_up(event.pos)
    end

    def pointer_doubletap(event) = pointer_down(event.pos, 2)
    def pointer_taphold(event) = pointer_hold(event.pos, event.duration)
  end
end
