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

      def diagram(definition, read: nil, rest: nil, label: nil)
        current, taken, tape = position(automaton_of(definition), read, rest)
        add(Part::Diagram.new(definition, current, taken, tape, label))
      end

      def transitions(definition, read: nil, rest: nil, label: nil)
        current, taken = position(automaton_of(definition), read, rest)
        add(Part::Transitions.new(definition, current, taken, label))
      end

      def trace(definition, input, label: nil)
        add(Part::Run.new(automaton_of(definition), Cell.list(input), label))
      end

      private

      def add(part)
        @parts << part
        nil
      end

      def reading(read, rest, label) = Part::Tape.reading(Cell.list(read || []), Cell.list(rest || []), label)

      def automaton_of(value)
        return value if value.is_a?(Automaton)

        raise Error.new(:bad_value, "#{value.inspect} is not an automaton", "pass the result of automaton do ... end")
      end

      # The states after read:, the transitions the first item of rest: takes, and the tape.
      def position(automaton, read, rest)
        return [[], [], nil] unless read || rest

        tape = reading(read, rest, nil)
        done = tape.cells.first(tape.position).map(&:value)
        sets = automaton.walk(done)
        raise stuck(sets, done) if sets.size <= done.size

        following = tape.cells[tape.position]
        [sets.last, following ? automaton.moves(sets.last, following.value) : [], tape]
      end

      def stuck(sets, items)
        names = sets.last.map(&:label).join(", ")
        Error.new(:stuck, "no transition from #{names} on #{items[sets.size - 1].inspect} in read:",
                  "fix read:, or add the missing edge to the automaton")
      end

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

    # Inside an automaton block.
    class AutomatonScope
      def self.build(&block)
        scope = new
        scope.instance_exec(&block) if block
        scope.finish
      end

      def initialize
        @states = []
        @edges = []
      end

      def state(name, label: nil, start: false, accept: false)
        if @states.any? { it.name == name }
          raise Error.new(:dup_state, "state #{name.inspect} is declared twice", "declare each state once")
        end

        @states << State.new(name, label ? label.to_s : Cell.visible(name), start, accept)
        nil
      end

      def edge(from, to, on:, label: nil)
        [from, to].each { check_state(it) }
        unless Edge.valid?(on)
          raise Error.new(:bad_value, "on: cannot be #{on.inspect}",
                          "use a string, a range of characters, a regexp, an array of these, :eps, :any, or :else")
        end

        @edges << Edge.new(from, to, on, label ? label.to_s : Edge.describe(on))
        nil
      end

      def finish
        starts = @states.count(&:start)
        unless starts == 1
          raise Error.new(:no_start, "the automaton has #{starts} start states", "put start: true on exactly one state")
        end

        Automaton.new(@states.freeze, @edges.freeze)
      end

      private

      def check_state(name)
        return if @states.any? { it.name == name }

        near = DidYouMean::SpellChecker.new(dictionary: @states.map(&:name)).correct(name).first
        raise Error.new(:unknown_state, "state #{name.inspect} is not declared",
                        near ? "did you mean #{near.inspect}?" : "declare it with state before edge")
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

      def automaton(&) = AutomatonScope.build(&)

      def figure(id, title:, &)
        @reader.figure(id) { Figure.new(id.to_s, title.to_s, FigureScope.parts("the figure", &)) }
      end
    end
  end
end
