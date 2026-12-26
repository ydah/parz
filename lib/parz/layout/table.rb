# frozen_string_literal: true

module Parz
  module Layout
    # Layouts of table and transitions.
    module Table
      ROW = Theme::TABLE_ROW
      MIN_WIDTH = 56
      PAD = 14

      module_function

      def call(part)
        rows = [part.header, *part.rows]
        widths = rows.transpose.map { |column| column.map { width(it) }.max }
        lefts = widths.inject([0]) { |acc, w| acc << (acc.last + w) }
        w = lefts.last
        shapes = rows.each_with_index.flat_map do |cells, i|
          cells.each_with_index.flat_map { |cell, j| cell(cell, lefts[j], i * ROW, widths[j], header: i.zero?) }
        end
        badges = rows.each_with_index.flat_map do |cells, i|
          cells.each_with_index.flat_map { |cell, j| Cells.badge(cell&.role, lefts[j + 1] - 3, (i * ROW) + 4) }
        end
        Box.new(w, rows.size * ROW,
                [Rect.new(x: 0, y: 0, w:, h: ROW, fill: Theme::PANEL), *rules(rows.size, w), *shapes, *badges])
      end

      def width(cell) = cell ? [TextWidth.of(text(cell), Theme::STATE) + (PAD * 2), MIN_WIDTH].max : MIN_WIDTH

      def text(cell) = [cell.kind, cell.text].compact.join(" ")

      def rules(count, w)
        (0..count).map do |i|
          strong = i < 2 || i == count
          Cells.line([0, i * ROW], [w, i * ROW], color: strong ? Theme::LINE : Theme::RULE, width: strong ? 1.5 : 1)
        end
      end

      def cell(cell, x, y, w, header:)
        middle = { x: x + (w / 2.0), y: y + (ROW / 2) }
        return [Text.new(**middle, text: "–", font: Theme::TABLE_BLANK)] unless cell

        font = header ? Theme::TABLE_HEAD : Theme::STATE.with(color: Theme.role(cell.role).text)
        label = Text.new(**middle, text: text(cell), font:)
        return [label] unless cell.role

        [Cells.frame(cell.role, x + 1.5, y + 1.5, w - 3, ROW - 3, rx: 4), label]
      end

      def transitions(part)
        columns = part.automaton.edges.map(&:label).uniq
        rows = part.automaton.states.map { |state| [state_cell(part, state), *targets(part, state, columns)] }
        table = call(Part::Table.new([Cell.from("State"), *columns.map { Cell.new(it, nil, nil, it) }], rows, nil))
        Box.fit([*table.shapes, Cells.caption(legend(part.automaton), 0, table.h + 16)])
      end

      def state_cell(part, state)
        text = [("→" if state.start), ("◎" if state.accept), state.label].compact.join(" ")
        Cell.new(text, nil, part.current.include?(state) ? :current : nil, text)
      end

      def targets(part, state, columns)
        edges = part.automaton.edges.select { it.from == state.name }.group_by(&:label)
        columns.map do |column|
          found = edges[column] or next
          text = found.map { part.automaton.find(it.to).label }.uniq.join(", ")
          Cell.new(text, nil, found.intersect?(part.taken) ? :current : nil, text)
        end
      end

      def legend(automaton) = automaton.states.any?(&:accept) ? "→ start   ◎ accept" : "→ start"
    end
  end
end
