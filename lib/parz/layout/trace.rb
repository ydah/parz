# frozen_string_literal: true

module Parz
  module Layout
    # The states an automaton goes through, with the items it reads in between.
    module RunTrace
      SIZE = Theme::CELL_SIZE
      HALF = SIZE / 2
      BEFORE = 14 # the line from a state to the item it reads
      AFTER = 28  # the arrow from the item to the next state

      module_function

      def call(part)
        sets = part.automaton.walk(part.cells.map(&:value))
        stuck = part.cells[sets.size - 1]
        verdict = verdict(sets.last, stuck)
        role = verdict == "accepted" ? :added : :error
        states = sets.map { [it, nil] }
        states[-1] = [sets.last, role] unless stuck
        shapes, x, y = walk(part, states, stuck&.with(role: :error))
        font = Theme::NOTE.with(color: Theme.role(role).text)
        Box.fit([*shapes, Text.new(x: x + 10, y: y + HALF, text: verdict, font:, anchor: :start)])
      end

      def verdict(set, stuck)
        return "no transition" if stuck

        set.any?(&:accept) ? "accepted" : "rejected"
      end

      # Draws "state, item, state, ..." and wraps before the pair that would pass the right edge.
      def walk(part, states, stuck)
        row = Cells.height(part.cells) + Theme::PART_GAP_Y
        x = state_width(states.first.first)
        y = 0
        shapes = state(*states.first, 0, 0)
        part.cells.zip(states.drop(1)).first(states.size - 1).each do |cell, (set, role)|
          w = BEFORE + Cells.width(cell) + AFTER + state_width(set)
          if x + w > Theme::WRAP
            x = 0
            y += row
          end
          shapes += item(cell, x, y) + state(set, role, x + w - state_width(set), y)
          x += w
        end
        return [shapes, x, y] unless stuck

        shapes += item(stuck, x, y).grep_v(Path) + [Cells.line([x, y + HALF], [x + BEFORE, y + HALF])]
        [shapes + Cells.badge(:error, x + BEFORE + Cells.width(stuck), y), x + BEFORE + Cells.width(stuck), y]
      end

      def item(cell, x, y)
        right = x + BEFORE + Cells.width(cell)
        [Cells.line([x, y + HALF], [x + BEFORE, y + HALF]), *Cells.cell(cell, x + BEFORE, y, Cells.width(cell)),
         *Cells.arrow(right, right + AFTER - 2, y + HALF)]
      end

      def names(set) = set.map(&:label).join(", ")

      def state_width(set) = [TextWidth.of(names(set), Theme::STATE.size) + 26, SIZE].max

      def state(set, role, x, y)
        w = state_width(set)
        look = Theme.role(role)
        ring = Rect.new(x: x + 4, y: y + 4, w: w - 8, h: SIZE - 8, rx: HALF - 4, stroke: look.stroke, width: 1.5)
        [Cells.frame(role, x, y, w, SIZE, rx: HALF), *(ring if set.any?(&:accept)),
         Text.new(x: x + (w / 2.0), y: y + HALF, text: names(set), font: Theme::STATE.with(color: look.text))]
      end
    end

    # One row per action: the action, the stack, and the remaining input.
    module ParseTrace
      ACTION_X = 34
      HEADER = 17
      PAD = 8

      # rows holds a list of shapes per action, placed relative to the left edge of the column.
      Column = Data.define(:title, :rows, :gap) do
        def w = [heading(0), *rows.flatten].map { it.bounds[2] }.max.ceil + gap
        def heading(x) = Text.new(x:, y: 7, text: title, font: Theme::LABEL, anchor: :start)
      end

      module_function

      def call(part)
        moves = part.parse.moves
        columns = columns(moves)
        xs = columns.inject([ACTION_X]) { |acc, column| acc << (acc.last + column.w) }
        tops = moves.each_index.map { HEADER + (it * row_height(moves)) }
        rules = tops.map { Cells.line([0, it], [xs.last, it], color: Theme::RULE, width: 1) }
        numbers = tops.each_with_index.map { |y, i| number(i, y + PAD + (Theme::CELL_SIZE / 2)) }
        cells = columns.zip(xs).flat_map { |column, x| [column.heading(x), *place(column, x, tops)] }
        Box.fit([*rules, *numbers, *cells])
      end

      def columns(moves)
        [Column.new("Action", moves.map { [action(it)] }, 16),
         Column.new("Stack (top on the right)", moves.map { cells(stack(it), "empty") }, 48),
         Column.new("Remaining input", moves.map { cells(Part::Tape.mark_next(it.rest), "none") }, 0)]
      end

      def row_height(moves)
        first = moves.first.rest
        Cells.height(first) + (PAD * 2) + 2
      end

      def place(column, x, tops)
        column.rows.zip(tops).flat_map { |shapes, y| shapes.map { it.move(x, y + PAD) } }
      end

      def number(index, y) = Text.new(x: 20, y:, text: index.to_s, font: Theme::INDEX, anchor: :end)

      def action(move)
        Text.new(x: 0, y: Theme::CELL_SIZE / 2, text: move.action, font: Theme::NOTE, anchor: :start)
      end

      def cells(cells, blank)
        cells.empty? ? [Cells.caption(blank, 0, Theme::CELL_SIZE / 2)] : Cells.row(cells).shapes
      end

      def stack(move)
        cells = move.stack.map { it.cell.with(role: nil) }
        return cells unless move.pushed

        [*cells[...-1], cells.last.with(role: :added)]
      end
    end
  end
end
