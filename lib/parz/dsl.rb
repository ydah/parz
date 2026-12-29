# frozen_string_literal: true

require "json"

module Parz
  module Dsl
    PATH = __FILE__

    # Raised in a figure that uses a broken definition. The definition's own error is already reported.
    class Skipped < StandardError; end

    # Stands for the result of a definition that has a mistake.
    BROKEN = Object.new.freeze

    # The commands a DSL file can use inside a scope.
    def self.commands(scope) = scope.public_instance_methods - Object.instance_methods - %i[finish scope]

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
        if items.nil? == (read.nil? && rest.nil?)
          raise Error.new(:bad_argument, "tape takes either items or read: and rest:",
                          "for example, tape read: \"let\", rest: \" x\"")
        end

        add(items.nil? ? reading(read, rest, label) : Part::Tape.new(Cell.list(items), nil, label))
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
        add(Part::Array.new(cells, pointers.transform_keys { Parz.line(it) }.freeze, label))
      end

      def diagram(definition, read: nil, rest: nil, label: nil)
        current, taken, tape = position(automaton_of(definition), read, rest)
        add(Part::Diagram.new(definition, current, taken, tape, label))
      end

      def transitions(definition, read: nil, rest: nil, label: nil)
        current, taken = position(automaton_of(definition), read, rest)
        add(Part::Transitions.new(definition, current, taken, label))
      end

      def trace(definition, input = nil, steps: nil, label: nil)
        parse = checked(definition).is_a?(ShiftReduce)
        if parse == !input.nil?
          raise Error.new(:bad_argument, parse ? "this trace takes no input" : "trace needs the input to read",
                          "write trace automaton, \"input\" or trace parse")
        end

        if parse
          add(Part::Parse.new(definition, parse_steps(definition, steps), label))
        elsif steps.nil?
          add(Part::Run.new(automaton_of(definition), Cell.list(input), label))
        else
          raise Error.new(:bad_argument, "steps: needs a shift-reduce parse", "remove steps: from the automaton trace")
        end
      end

      def runs(definition, inputs, label: nil)
        machine = automaton_of(definition)
        unless inputs.is_a?(Array) && !inputs.empty?
          raise Error.new(:bad_value, "runs needs at least one input", 'write an array such as ["", "x", "xy"]')
        end

        table(label:) do
          header "Input", "Last states", "Result"
          inputs.each do |input|
            cells = Cell.list(input)
            sets = machine.walk(cells.map(&:value))
            stuck = cells[sets.size - 1]
            verdict = Part::Run.verdict(sets.last, stuck)
            verdict = verdict.with(value: "#{verdict.value} on #{JSON.generate(stuck.value)}") if stuck
            text = if input.is_a?(String)
                     JSON.generate(input)
                   else
                     items = cells.map { JSON.generate(it.kind ? "#{it.kind} #{it.text}" : it.value) }
                     "[#{items.join(", ")}]"
                   end
            row text, sets.last.map(&:label).join(", "), verdict
          end
        end
      end

      def tree(source, at: nil, label: nil)
        raise Error.new(:bad_value, "the tree is nil", "write a node as [name, child, child]") if source.nil?

        if checked(source).is_a?(ShiftReduce)
          add(Part::Tree.new(parse_roots(source, at), label))
        elsif at.nil?
          add(Part::Tree.new([Node.from(source)], label))
        else
          raise Error.new(:bad_argument, "at: needs a shift-reduce parse", "remove at: from the tree")
        end
      end

      def table(label: nil, &)
        header, rows = TableScope.build(&)
        add(Part::Table.new(header, rows, label))
      end

      def code(source, at: nil, label: nil)
        unless source.is_a?(String) && !source.strip.empty?
          raise Error.new(:bad_value, "code cannot be #{Parz.excerpt(source)}", "write the source code as a string")
        end

        lines = Line.list(source)
        add(Part::Code.new(lines, at && line_at(lines, at), label))
      end

      private

      def add(part)
        @parts << part.with(label: part.label && Parz.line(part.label))
        nil
      end

      def reading(read, rest, label)
        Part::Tape.reading(read.nil? ? [] : Cell.list(read), rest.nil? ? [] : Cell.list(rest), label)
      end

      def checked(definition)
        raise Skipped if definition.equal?(BROKEN)

        definition
      end

      def automaton_of(value)
        return value if checked(value).is_a?(Automaton)

        raise Error.new(:bad_value, "#{Parz.excerpt(value)} is not an automaton",
                        "pass the result of automaton do ... end")
      end

      # The states after read:, the transitions the first item of rest: takes, and the tape.
      def position(automaton, read, rest)
        return [[], [], nil] if read.nil? && rest.nil?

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

      def parse_roots(parse, at)
        return parse.roots if at.nil?
        return parse.moves[at].stack if at.is_a?(Integer) && at.between?(0, parse.moves.size - 1)

        raise Error.new(:out_of_range, "at: cannot be #{Parz.excerpt(at)}",
                        "use a step number from 0 to #{parse.moves.size - 1}")
      end

      def parse_steps(parse, steps)
        return 0...parse.moves.size if steps.nil?

        range = steps.is_a?(Integer) ? (steps..steps) : steps
        if range.is_a?(Range) && range.begin.is_a?(Integer) && range.end.is_a?(Integer)
          last = range.exclude_end? ? range.end - 1 : range.end
          return range if range.begin >= 0 && last.between?(range.begin, parse.moves.size - 1)
        end

        raise Error.new(:out_of_range, "steps: cannot be #{Parz.excerpt(steps)}",
                        "use a step number or a nonempty range from 0 to #{parse.moves.size - 1}")
      end

      def line_at(lines, at)
        unless at.is_a?(String)
          raise Error.new(:bad_value, "at: cannot be #{Parz.excerpt(at)}",
                          "write a part of the line as a string, such as at: \"left = term\"")
        end

        found = lines.each_index.select { lines[it].text.include?(at) }
        return found.first if found.one?

        raise Error.new(:ambiguous_line, "at: #{at.inspect} is on #{found.size} lines",
                        "write a string that is on exactly one line, not counting notes")
      end

      def check_pointer(name, index, size)
        return if index.is_a?(Integer) && index.between?(0, size - 1)

        hint = size.zero? ? "an empty array cannot have pointers" : "use an integer from 0 to #{size - 1}"
        raise Error.new(:out_of_range, "index #{index.inspect} of pointer #{name} is outside the array", hint)
      end
    end

    # Inside a table block.
    class TableScope
      include Roles

      def self.build(&block)
        scope = new
        scope.instance_exec(&block) if block
        scope.finish
      end

      def initialize
        @rows = []
      end

      def header(*names)
        raise Error.new(:bad_value, "the table has two headers", "write header once") if @header

        @header = cells(names)
        nil
      end

      def row(*values)
        raise Error.new(:bad_value, "row comes before header", "write header first") unless @header

        unless values.size == @header.size
          raise Error.new(:cell_count, "the row has #{values.size} cells and the header has #{@header.size}",
                          "write nil for an empty cell")
        end

        @rows << cells(values)
        nil
      end

      def finish
        unless @header&.any?
          raise Error.new(:empty, "the table has no header", "write header and row inside table do ... end")
        end

        [@header, @rows.freeze]
      end

      private

      def cells(values) = values.map { Cell.from(it) unless it.nil? }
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
        title = Parz.line(title)
        @frames << Frame.new(title, StepScope.parts("step \"#{title}\"", &))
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

        name = -name if name.is_a?(String)
        @states << State.new(name, label ? Parz.line(label) : Cell.visible(name), start, accept)
        nil
      end

      def edge(from, to, on:, label: nil)
        from = state_name(from)
        to = state_name(to)
        unless Edge.valid?(on)
          raise Error.new(:bad_value, "on: cannot be #{Parz.excerpt(on)}",
                          "use a string, a range such as \"a\"..\"z\", a regexp, an array, :eps, :any, or :else")
        end

        @edges << Edge.new(from, to, on, label ? Parz.line(label) : Edge.describe(on))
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

      def state_name(name)
        state = @states.find { it.name == name }
        return state.name if state

        near = DidYouMean::SpellChecker.new(dictionary: @states.map(&:name)).correct(name).first
        raise Error.new(:unknown_state, "state #{name.inspect} is not declared",
                        near ? "did you mean #{near.inspect}?" : "declare it with state before edge")
      end
    end

    # Inside a shift_reduce block.
    class ShiftReduceScope
      def self.build(tokens, &block)
        scope = new(Cell.list(tokens))
        scope.instance_exec(&block) if block
        scope.finish
      end

      def initialize(cells)
        @moves = [Move.new("start", [], cells, false)]
      end

      def shift
        before = current
        token, *rest = before.rest
        raise Error.new(:no_token, "there is no token left to shift", "remove this shift, or add a token") unless token

        move("shift #{token.text}", [*before.stack, Node.new(token, [], true)], rest, true)
      end

      def reduce(rule)
        before = current
        left, right = parse(rule)
        below = before.stack.size - right.size
        top = below.negative? ? nil : before.stack.drop(below)
        raise mismatch(rule) unless top&.map { it.cell.value } == right

        children = right.empty? ? [Node.new(Cell.from("ε"), [], true)] : top
        move("reduce #{left} → #{right.empty? ? "ε" : right.join(" ")}",
             [*before.stack.first(below), Node.new(Cell.from(left), children, false)], before.rest, true)
      end

      def accept
        before = current
        unless before.stack.one? && before.rest.empty?
          left = "#{before.stack.size} items on the stack and #{before.rest.size} tokens left"
          raise Error.new(:not_accepted, "cannot accept with #{left}",
                          "shift and reduce until one item is left on the stack")
        end

        move("accept", before.stack, [], false)
      end

      def finish = ShiftReduce.new(@moves.freeze)

      private

      def current
        if @moves.last.action == "accept"
          raise Error.new(:not_accepted, "nothing can follow accept", "make accept the last action")
        end

        @moves.last
      end

      def move(...)
        @moves << Move.new(...)
        nil
      end

      def parse(rule)
        left, right = rule.to_s.match(/\A\s*(\S+)\s*(?:->|→)\s*(\S.*?)\s*\z/)&.captures
        return [left, right == "ε" ? [] : right.split] if left

        raise Error.new(:bad_rule, "#{rule.inspect} is not a rule",
                        "write \"E -> E + E\", or \"B -> ε\" when the right side is empty")
      end

      def mismatch(rule)
        stack = current.stack.map { Cell.visible(it.cell.value) }.join(" ")
        Error.new(:reduce_mismatch, "the top of the stack does not match #{rule.inspect}",
                  stack.empty? ? "the stack is empty" : "the stack is #{stack}, with the top on the right")
      end
    end

    # The commands at the top level of a DSL file.
    class FileScope
      include Roles

      def initialize(reader)
        @reader = reader
      end

      def automaton(&) = AutomatonScope.build(&)
      def shift_reduce(tokens, &) = ShiftReduceScope.build(tokens, &)

      def figure(id, title:, &)
        @reader.add(id.to_s) do |line|
          Figure.new(id.to_s, Parz.line(title), FigureScope.parts("the figure", &), line)
        end
      end
    end

    # Runs each command so that a mistake, even in its arguments, does not end the file.
    class Root < FileScope
      # Evaluates in this object's singleton class, so a def in one DSL file does not leak into another.
      def scope = instance_eval { binding }

      def automaton(...) = @reader.define { super(...) }
      def shift_reduce(...) = @reader.define { super(...) }
      def figure(...) = @reader.define { super(...) }
    end

    # The scopes by the command that opens them.
    SCOPES = {
      "file" => FileScope, "figure" => FigureScope, "step" => StepScope, "table" => TableScope,
      "automaton" => AutomatonScope, "shift_reduce" => ShiftReduceScope
    }.freeze
  end
end
