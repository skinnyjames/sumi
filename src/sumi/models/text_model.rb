module Sumi
  # Public: A model that represents editable and selectable text
  # 
  # Examples
  #
  #   model = Sumi::TextModel.new("hello world")
  #   model.select_word_at(8)
  #   model.selected_text # => "world"
  #   model.backspace
  #   model.text # => "hello "
  #   model.undo
  #   model.text # => "hello world"
  #   model.move(:home)
  #   model.insert("Sumi says, ")
  #   model.text # => "Sumi says, hello world"
  #   model.set("Something else")
  #   model.move(:end)
  #   model.delete_word_backward
  #   model.text # => "Something "
  #   
  class TextModel
    include Calc

    WORD_REGEX = /[A-Za-z0-9_]/

    attr_reader :text, :caret, :anchor

    def initialize(text = "", undo_stack_size: 200)
      @text = text.dup
      @caret = @anchor = @text.size
      
      @undo = []
      @redo = []
      @last_edit = nil
      @undo_stack_size = undo_stack_size
    end

    # Public: Set the text model to string
    #
    # text - value to set the string to
    #
    # Returns nothing
    def set(text)
      @text = text.to_s.dup
      @caret = min(caret, @text.size)
      @anchor = min(anchor, @text.size)
      @last_edit = nil
    end

    # Public: Get current selection as range from (caret) to (anchor)
    #
    # Returns Range
    def selection
      return nil if caret == anchor

      min(caret, anchor)...max(caret, anchor)
    end

    # Public: Get currently selected text or an empty string
    #
    # Returns String
    def selected_text
      if range = selection
        return text[range]
      end

      ""
    end

    # Public: Selects the whole text string
    def select_all
      @anchor = 0
      @caret = text.size
    end

    # Public: Selects word at index
    #
    # idx - the character index
    #
    # Returns nothing
    def select_word_at(i)
      size = text.size
      i = clamp(i, 0, size)

      char_index = i < size ? i : i - 1
      return if char_index < 0

      if word?(text[char_index])
        start = char_index
        start -= 1 while start > 0 && word?(text[start - 1])
        stop = char_index
        stop += 1  while stop < size && word?(text[stop])
        @anchor = start
        @caret = stop
      else
        @anchor = char_index
        @caret = char_index + 1
      end
    end

    # Public: Inserts (string) into text model.  If is a selection, it will replace the selection.
    #         returns true if inserted.
    #
    # str - String to insert
    #
    # Returns boolean
    def insert(str)
      return false if str.nil? || (str.empty? && selection.nil?)

      if selection
        snapshot(:replace)
      elsif str == " "
        snapshot(:space)
      elsif str.size > 1
        snapshot(:paste)
      else
        snapshot(:type)
      end

      replace_selection(str)

      true
    end

    # Public: Handles backspace logic.  If there is a selection, it will be deleted.
    #         returns true if successful.
    #
    # Returns Boolean
    def backspace
      return delete_selection if selection
      return false if caret.zero?

      snapshot(:delete)
      @text = text[0...caret - 1] + text[caret..-1]
      @caret = @anchor = caret - 1

      true
    end

    # Public: Deletes the character under the cursor. If there is a selection, it will be removed.
    #         returns true if successful
    #
    # Returns Boolean
    def delete_forward
      return delete_selection if selection
      return false if caret >= text.size

      snapshot(:delete)
      @text = text[0...caret] + text[caret + 1..-1]

      true
    end

    # Public: Deletes the prior word and sets the anchor back.
    #         returns true if successful
    #
    # Returns Boolean
    def delete_word_backward
      return delete_selection if selection
      return false if caret.zero?

      snapshot(:cut)
      @anchor = word_left(caret)

      replace_selection("")

      true
    end

    # Public: Deletes the selection
    #         returns true if successful
    #
    # Returns Boolean
    def delete_selection
      return false unless selection

      snapshot(:cut)
      replace_selection("")

      true
    end

    # Public: Moves cursor to (value)
    #
    # idx - Index to move cursor to
    # kwargs - keyword args
    #          :extend - extends the selection instead of removing it
    # 
    # Returns nothing
    def move(to, extend: false)
      range = selection
      @caret =
        case to
        when :left       then range && !extend ? range.begin : max(caret - 1, 0)
        when :right      then range && !extend ? range.end : min(caret + 1, text.size)
        when :word_left  then word_left(caret)
        when :word_right then word_right(caret)
        when :home       then 0
        when :end        then text.size
        when Integer     then clamp(to, 0, text.size)
        else caret
        end

      @anchor = @caret unless extend
      @last_edit = nil
    end

    # Public: Undoes the last chagne
    #
    # Returns true if successfull
    def undo
      return false if @undo.empty?

      @redo << state
      restore(@undo.pop)
      true
    end

    # Public: Redux the last chagne
    #
    # Returns true if successfull
    def redo
      return false if @redo.empty?

      @undo << state
      restore(@redo.pop)
      true
    end

    private

    # Internal: Is this provide char part a word char?
    # 
    # char - a character
    # 
    # Returns boolean
    def word?(char) = !char.nil? && WORD_REGEX.match?(char)

    # Internal: index of the start of the last word in the text
    # 
    # idx - the cursor index
    # 
    # Returns the index of the start of the last word
    def word_left(i)
      # if in the start of a non word, go back to the last word
      while i > 0 && !word?(text[i - 1])
        i -= 1
      end

      # go to the start of the last word
      while i > 0 && word?(text[i - 1])
        i -= 1
      end

      i
    end

    # Internal: index of the end of the next word
    # 
    # idx - the cursor index
    # 
    # Returns the index of the end of the next word
    def word_right(i)
      size = text.size

      while i < size && !word?(text[i])
        i += 1
      end

      while i < size && word?(text[i])
        i += 1
      end

      i
    end

    # Internal: Replaces existing selection
    # 
    # value - the string to replace the selection with
    # 
    # Returns nothing
    def replace_selection(value)
      range = selection || (caret...caret)
      @text = text[0...range.begin] + value + text[range.end..-1]

      @caret = @anchor = range.begin + value.size
    end

    def state = [text.dup, caret, anchor]

    def restore(old_state)
      @text, @caret, @anchor = old_state
      @last_edit = nil
    end

    # Internal: Save the current state into the undo stack
    # 
    # kind - the kind of snapshot (:type, :delete, :space, :type)
    # 
    # Returns nothing
    def snapshot(kind)
      now = Hokusai.monotonic
      within_one_second = @last_edit && now - @last_edit[1] < 1.0
      grouped = kind == :type && within_one_second && @last_edit[0] == :type

      @undo << state unless grouped
      @undo.shift if @undo.size > @undo_stack_size
      @redo.clear
      @last_edit = [kind, now]
    end    
  end
end
