# frozen_string_literal: true

module Parz
  module Layout
    # Layouts of tape, stack, queue, array, and list.
    module Linear
      SIZE = Theme::CELL_SIZE
      HALF = SIZE / 2
      ABOVE = 24 # from the edge of a cell to the center of the text above or below it
      STACK_WIDTH = 84
      STACK_PAD = 10
      LINK_WIDTH = 24
      LINK_GAP = 32

      module_function

      def tape(part)
        row = Cells.row(part.cells)
        shapes = row.shapes + (part.cells.empty? ? empty : [])
        Box.fit(shapes + (part.position ? read_head(part, row) : []))
      end

      def read_head(part, row)
        done = part.position == part.cells.size
        x = done ? row.w : row.centers[part.position]
        text = done ? "end" : "next"
        half = TextWidth.of(text, Theme::READ_HEAD.size) / 2.0
        [Cells.pointer(x, -5, 1), Text.new(x: [x, half].max, y: -ABOVE, text:, font: Theme::READ_HEAD)]
      end

      def empty(x = 0) = [Cells.caption("empty", x, HALF)]

      def stack(part)
        w = [STACK_WIDTH, *part.cells.map { stack_width(it) }].max
        slots = [part.cells.size, 1].max
        bottom = STACK_PAD + (slots * (SIZE + 4)) - 4 + 8
        right = w + (STACK_PAD * 2)
        wall = Cells.line([0, 0], [0, bottom], [right, bottom], [right, 0], width: 2.5)
        if part.cells.empty?
          return Box.fit([wall, Cells.caption("empty", right / 2.0, STACK_PAD + HALF, anchor: :middle)])
        end

        tops = part.cells.each_index.map { STACK_PAD + ((slots - 1 - it) * (SIZE + 4)) }
        cells = part.cells.zip(tops)
        Box.fit([wall, *cells.flat_map { |cell, y| stack_cell(cell, y, w) },
                 *cells.flat_map { |cell, y| Cells.badge(cell.role, STACK_PAD + w, y) }, *stack_top(right)])
      end

      def stack_width(cell)
        kind = cell.kind ? TextWidth.of(cell.kind, Theme::INDEX.size) + 8 : 0
        TextWidth.of(cell.text, Theme::CELL.size) + kind + (Theme::CELL_PAD * 2)
      end

      # There is no room for the kind below the cell, so it goes to the left of the text.
      def stack_cell(cell, y, w)
        frame = Cells.frame(cell.role, STACK_PAD, y, w, SIZE)
        cx = STACK_PAD + (w / 2.0)
        return [frame, Cells.text(cell, cx, y + HALF)] unless cell.kind

        half = (stack_width(cell) / 2.0) - Theme::CELL_PAD
        [frame, Text.new(x: cx - half, y: y + HALF, text: cell.kind, font: Theme::INDEX, anchor: :start),
         Cells.text(cell, cx + half, y + HALF).with(anchor: :end)]
      end

      def stack_top(right)
        y = STACK_PAD + HALF
        [*Cells.arrow(right + 32, right + 6, y, color: Theme::MUTED), Cells.caption("top", right + 38, y)]
      end

      def queue(part)
        out = "dequeue"
        muted = Theme::MUTED
        left = TextWidth.of(out, Theme::CAPTION.size) + 38
        row = Cells.row(part.cells, x: left)
        blank = part.cells.empty? ? empty(left + 6) : []
        right = blank.empty? ? left + row.w : blank.first.bounds[2] + 6
        Box.fit([*row.shapes, *blank,
                 *Cells.arrow(left - 6, left - 32, HALF, color: muted), Cells.caption(out, 0, HALF),
                 *Cells.arrow(right + 32, right + 6, HALF, color: muted), Cells.caption("enqueue", right + 38, HALF)])
      end

      def array(part)
        row = Cells.row(part.cells)
        indexes = row.centers.each_with_index.map { |x, i| Text.new(x:, y: -10, text: i.to_s, font: Theme::INDEX) }
        Box.fit([*row.shapes, *(empty if part.cells.empty?), *indexes, *pointers(part, row)])
      end

      def pointers(part, row)
        marks = part.pointers.values.uniq.map { Cells.pointer(row.centers[it], row.h + 5, -1) }
        names = part.pointers.map do |name, index|
          Text.new(x: row.centers[index], y: row.h + ABOVE, text: name.to_s, font: Theme::POINTER)
        end
        marks + spread(names).each_with_index.flat_map { |level, i| level.map { it.move(0, i * 16) } }
      end

      # Splits names into levels so that none overlap.
      def spread(names)
        names.sort_by.with_index { |name, i| [name.x, i] }.each_with_object([]) do |name, levels|
          level = levels.find { it.last.bounds[2] + 4 <= name.bounds[0] }
          level ? level << name : levels << [name]
        end
      end

      def list(part)
        widths = part.cells.map { Cells.width(it) + LINK_WIDTH + LINK_GAP }
        lefts = widths.inject([0]) { |acc, w| acc << (acc.last + w) }
        nodes = part.cells.zip(lefts, lefts.drop(1)).flat_map { |cell, x, after| link(cell, x, after - LINK_GAP) }
        badges = part.cells.zip(lefts).flat_map { |cell, x| Cells.badge(cell.role, x + Cells.width(cell), 0) }
        nil_x = part.cells.empty? ? 0 : lefts.last + 4
        Box.fit([*nodes, *badges, Text.new(x: nil_x, y: HALF, text: "nil", font: Theme::INDEX, anchor: :start)])
      end

      # The value cell and the small cell that points to the next item.
      def link(cell, x, right)
        border = right - LINK_WIDTH
        dot = right - (LINK_WIDTH / 2)
        [Cells.frame(cell.role, border, 0, LINK_WIDTH, SIZE), *Cells.cell(cell, x, 0, border - x),
         Rect.new(x: dot - 3, y: HALF - 3, w: 6, h: 6, rx: 3, fill: Theme::LINE),
         *Cells.arrow(dot, right + LINK_GAP - 2, HALF)]
      end
    end
  end
end
