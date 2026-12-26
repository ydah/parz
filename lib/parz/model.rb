# frozen_string_literal: true

module Parz
  # A value wrapped by a role command such as current("2").
  Marked = Data.define(:value, :role)

  # value is what an automaton's on: and the right side of a rule are compared with.
  Cell = Data.define(:text, :kind, :role, :value) do
    def self.from(item)
      case item
      when Marked then from(item.value).with(role: item.role)
      when ::Array then token(item)
      when nil, Hash
        raise Error.new(:bad_value, "#{item.inspect} cannot be drawn as a cell",
                        "write a string or a [kind, text] pair")
      else new(visible(item), nil, nil, item.to_s)
      end
    end

    def self.token(pair)
      unless pair.size == 2 && pair.all? { it.is_a?(String) || it.is_a?(Symbol) || it.is_a?(Numeric) }
        raise Error.new(:bad_value, "#{pair.inspect} cannot be drawn as a cell",
                        "write a [kind, text] pair such as [:NUM, \"20\"]")
      end

      kind, text = pair
      new(visible(text), kind.to_s, nil, kind.to_s)
    end

    # One cell per character of a string, or per element of an array.
    def self.list(items)
      case items
      when Marked then list(items.value).map { it.with(role: items.role) }
      when String then items.chars.map { from(it) }
      when ::Array then items.map { from(it) }
      else raise Error.new(:bad_value, "#{items.inspect} is not a sequence of items", "write a string or an array")
      end
    end

    def self.visible(value)
      text = value.to_s
      text = text.tr(" ", "␣") if text.match?(/\A +\z/)
      text.gsub(/[[:cntrl:]]/) { it.dump[1..-2] }
    end

    private_class_method :token
  end

  module Part
    # position is the index of the next cell to read, or nil when no read position is drawn.
    Tape = Data.define(:cells, :position, :label) do
      # Marks the read part as done and the next cell as current, keeping roles the author set.
      def self.reading(read, rest, label)
        cells = read.map { it.with(role: it.role || :done) } +
                rest.each_with_index.map { |cell, i| i.zero? ? cell.with(role: cell.role || :current) : cell }
        new(cells, read.size, label)
      end
    end
    Stack = Data.define(:cells, :label)
    Queue = Data.define(:cells, :label)
    # pointers is { name => index }.
    Array = Data.define(:cells, :pointers, :label)
    List = Data.define(:cells, :label)
    # current is the states the automaton is in, and taken the transitions the next item uses.
    # tape is nil unless the author gave a read position.
    Diagram = Data.define(:automaton, :current, :taken, :tape, :label)
    Transitions = Data.define(:automaton, :current, :taken, :label)
    Run = Data.define(:automaton, :cells, :label)

    NAMES = {
      Tape => "Input", Stack => "Stack", Queue => "Queue", Array => "Array", List => "Linked list",
      Diagram => "State diagram", Transitions => "Transition table", Run => "Trace"
    }.freeze

    def self.name_of(part) = part.label || NAMES.fetch(part.class)
  end

  # title is the step heading, or nil in a figure without steps.
  Frame = Data.define(:title, :parts)
  Figure = Data.define(:id, :title, :frames)
end
