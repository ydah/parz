# frozen_string_literal: true

module Parz
  module Dsl
    # Commands that wrap an item to highlight it.
    module Roles
      def current(value) = Marked.new(value, :current)
      def done(value) = Marked.new(value, :done)
      def added(value) = Marked.new(value, :added)
      def removed(value) = Marked.new(value, :removed)
      def error(value) = Marked.new(value, :error)
    end

    # Part commands. Each builds a value and appends it to @parts.
    module Parts
      def tape(items = nil, read: nil, rest: nil, label: nil)
        if items.nil? == (read || rest).nil?
          raise Error.new(:bad_argument, "tape takes either items or read: and rest:",
                          "for example, tape read: \"let\", rest: \" x\"")
        end

        add(items ? Part::Tape.new(Cell.list(items), nil, label) : reading(read, rest, label))
      end

      def stack(items, label: nil) = add(Part::Stack.new(Cell.list(items), label))
      def queue(items, label: nil) = add(Part::Queue.new(Cell.list(items), label))
      def list(items, label: nil) = add(Part::List.new(Cell.list(items), label))

      def array(items, pointers: {}, label: nil)
        cells = Cell.list(items)
        unless pointers.is_a?(Hash)
          raise Error.new(:bad_value, "pointers: takes names and indexes", "for example, pointers: { lo: 0, hi: 4 }")
        end

        pointers.each { |name, index| check_pointer(name, index, cells.size) }
        add(Part::Array.new(cells, pointers.dup.freeze, label))
      end

      private

      def add(part)
        @parts << part
        nil
      end

      def reading(read, rest, label) = Part::Tape.reading(Cell.list(read || []), Cell.list(rest || []), label)

      def check_pointer(name, index, size)
        return if index.is_a?(Integer) && index.between?(0, size - 1)

        hint = size.zero? ? "an empty array cannot have pointers" : "use an integer from 0 to #{size - 1}"
        raise Error.new(:out_of_range, "index #{index.inspect} of pointer #{name} is outside the array", hint)
      end
    end

    # Inside a step block.
    class StepScope
      include Roles
      include Parts

      def initialize
        @parts = []
      end

      def self.parts(name, &block)
        scope = new
        scope.instance_exec(&block) if block
        scope.finish(name)
      end

      def finish(name)
        raise Error.new(:empty, "#{name} has no parts", "write a part such as tape inside do ... end") if @parts.empty?

        @parts.freeze
      end
    end

    # Inside a figure block.
    class FigureScope < StepScope
      def initialize
        super
        @frames = []
      end

      def step(title, &)
        @frames << Frame.new(title.to_s, StepScope.parts("step \"#{title}\"", &))
        nil
      end

      def finish(name)
        return [Frame.new(nil, super)] if @frames.empty?
        return @frames.freeze if @parts.empty?

        raise Error.new(:mixed_steps, "there are parts both inside and outside step", "put every part inside a step")
      end
    end

    # The top level of a DSL file.
    class Root
      include Roles

      def initialize(reader)
        @reader = reader
      end

      # Evaluates in this object's singleton class, so a def in one DSL file does not leak into another.
      def scope = instance_eval { binding }

      def figure(id, title:, &)
        @reader.figure(id) { Figure.new(id.to_s, title.to_s, FigureScope.parts("the figure", &)) }
      end
    end
  end
end
