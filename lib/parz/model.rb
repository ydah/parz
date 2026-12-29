# frozen_string_literal: true

module Parz
  # The text of a value the author wrote. Other objects are refused, because their text says nothing to a reader.
  def self.plain(value)
    case value
    when String, Symbol, Numeric, true, false
      text = value.to_s.encode(Encoding::UTF_8)
      return text if text.valid_encoding?

      raise Error.new(:bad_value, "#{excerpt(value)} is not valid UTF-8", "save the text as UTF-8")
    else
      raise Error.new(:bad_value, "#{excerpt(value)} cannot be drawn as text", "write a string, a symbol, or a number")
    end
  end

  # The text of a title, label, or name, which has one line.
  def self.line(value) = plain(value).gsub(/\s*[\r\n]+\s*/, " ").strip

  # A value as error messages show it.
  def self.excerpt(value)
    text = value.inspect
    text.length > 60 || text.start_with?("#<") ? "an object of #{value.class}" : text
  end

  # A value wrapped by a role command such as current("2").
  Marked = Data.define(:value, :role)

  # value is what an automaton's on: and the right side of a rule are compared with.
  Cell = Data.define(:text, :kind, :role, :value) do
    def self.from(item)
      case item
      when Marked then from(item.value).with(role: item.role)
      when ::Array then token(item)
      else new(visible(item), nil, nil, item.to_s)
      end
    end

    def self.token(pair)
      unless pair.size == 2 && pair.none?(::Array)
        raise Error.new(:bad_value, "#{Parz.excerpt(pair)} cannot be drawn as one cell",
                        "write one string, or a [kind, text] pair such as [:NUM, \"20\"]")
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
      else raise Error.new(:bad_value, "#{Parz.excerpt(items)} is not a sequence of items",
                           "write a string or an array")
      end
    end

    def self.visible(value)
      text = Parz.plain(value)
      text = text.tr(" ", "␣") if text.match?(/\A +\z/)
      text.gsub(/[[:cntrl:]]/) { it.dump[1..-2] }
    end

    private_class_method :token
  end

  # An inner node, or a token when token is true. A nil child is the empty side of a binary tree.
  Node = Data.define(:cell, :children, :token) do
    def self.from(item)
      path = {}.compare_by_identity
      stack = []
      root = build(item, stack, path)
      until stack.empty?
        source, parent = stack.last
        index = parent.children.size + 1
        if index == source.size
          path.delete(source)
          stack.pop
        else
          child = source[index]
          parent.children << (build(child, stack, path) unless child.nil?)
        end
      end
      root
    end

    def self.build(item, stack, path)
      role = item.role if item.is_a?(Marked)
      item = item.value while item.is_a?(Marked)
      token = !item.is_a?(::Array)
      name = token ? item : item.first
      if name.nil? || name.is_a?(::Array)
        raise Error.new(:bad_value, "a tree node has no name", "write a node as [name, child, child]")
      end
      if path.key?(item)
        raise Error.new(:bad_value, "a tree contains itself", "break the cycle by removing the link to an ancestor")
      end

      cell = Cell.from(name)
      node = new(role ? cell.with(role:) : cell, [], token)
      unless token
        path[item] = true
        stack << [item, node]
      end
      node
    end
    private_class_method :build
  end

  # A line of code. The text after "←" becomes its note.
  Line = Data.define(:text, :note) do
    def self.list(source)
      source.lines(chomp: true).map do |line|
        text, note = line.gsub("\t", "  ").split("←", 2)
        new(text.to_s.rstrip, note&.strip)
      end
    end
  end

  module Part
    # position is the index of the next cell to read, or nil when no read position is drawn.
    Tape = Data.define(:cells, :position, :label) do
      # Marks the read part as done and the next cell as current, keeping roles the author set.
      def self.reading(read, rest, label)
        new(read.map { it.with(role: it.role || :done) } + mark_next(rest), read.size, label)
      end

      def self.mark_next(rest)
        first, *others = rest
        first ? [first.with(role: first.role || :current), *others] : []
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
    Run = Data.define(:automaton, :cells, :label) do
      def self.verdict(set, stuck)
        return Marked.new("no transition", :error) if stuck

        set.any?(&:accept) ? Marked.new("accepted", :added) : Marked.new("rejected", :error)
      end
    end

    Parse = Data.define(:parse, :steps, :label)
    Tree = Data.define(:roots, :label)
    # header and rows hold cells. An empty cell is nil.
    Table = Data.define(:header, :rows, :label)
    # current is the index of the highlighted line.
    Code = Data.define(:lines, :current, :label)

    NAMES = {
      Tape => "Input", Stack => "Stack", Queue => "Queue", Array => "Array", List => "Linked list",
      Diagram => "State diagram", Transitions => "Transition table", Run => "Trace",
      Parse => "Trace", Tree => "Tree", Table => "Table", Code => "Code"
    }.freeze

    def self.name_of(part) = part.label || NAMES.fetch(part.class)
  end

  # title is the step heading, or nil in a figure without steps.
  Frame = Data.define(:title, :parts)
  # line is where the DSL file defines the figure.
  Figure = Data.define(:id, :title, :frames, :line)
end
