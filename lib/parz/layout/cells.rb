# frozen_string_literal: true

module Parz
  module Layout
    # Rows of cells and arrowheads, shared by the other layouts.
    module Cells
      # centers holds the center x of each cell.
      Row = Data.define(:shapes, :centers, :w, :h)

      KIND_HEIGHT = 18
      BADGE_SIZE = 14
      HEAD = 9

      module_function

      def width(cell)
        [Theme::CELL_SIZE,
         TextWidth.of(cell.text, Theme::CELL.size) + (Theme::CELL_PAD * 2),
         TextWidth.of(cell.kind, Theme::INDEX.size) + 8].max
      end

      def height(cells) = Theme::CELL_SIZE + (cells.any?(&:kind) ? KIND_HEIGHT : 0)

      # Draws cells with thick borders after the others, and badges last.
      def row(cells, x: 0, y: 0)
        widths = cells.map { width(it) }
        lefts = widths.inject([x]) { |acc, w| acc << (acc.last + w) }
        order = cells.each_index.partition { Theme.role(cells[it].role).width < 2 }.flatten
        shapes = order.flat_map { cell(cells[it], lefts[it], y, widths[it]) }
        badges = cells.each_with_index.flat_map { |cell, i| badge(cell.role, lefts[i] + widths[i], y) }
        Row.new(shapes + badges, widths.zip(lefts).map { |w, left| left + (w / 2.0) }, lefts.last - x, height(cells))
      end

      def cell(cell, x, y, w, rx: 0)
        cx = x + (w / 2.0)
        size = Theme::CELL_SIZE
        kind = Text.new(x: cx, y: y + size + 10, text: cell.kind, font: Theme::INDEX) if cell.kind
        [frame(cell.role, x, y, w, size, rx:), text(cell, cx, y + (size / 2)), *kind]
      end

      def text(cell, cx, cy, font = Theme::CELL)
        Text.new(x: cx, y: cy, text: cell.text, font: font.with(color: Theme.role(cell.role).text))
      end

      def frame(role, x, y, w, h, rx: 0)
        look = Theme.role(role)
        Rect.new(x:, y:, w:, h:, rx:, fill: look.fill, stroke: look.stroke, width: look.width, dash: look.dash)
      end

      # The badge of a role, centered on (cx, cy).
      def badge(role, cx, cy)
        look = Theme.role(role)
        return [] unless look.badge

        half = BADGE_SIZE / 2
        [Rect.new(x: cx - half, y: cy - half, w: BADGE_SIZE, h: BADGE_SIZE, rx: half, fill: look.stroke),
         Text.new(x: cx, y: cy, text: look.badge, font: Theme::BADGE)]
      end

      def line(*points, color: Theme::LINE, width: 1.5, dash: nil)
        first, *rest = points
        Path.new(points: [[:M, *first], *rest.map { [:L, *it] }], stroke: color, width:, dash:)
      end

      # A horizontal arrow with its tip at x2.
      def arrow(x1, x2, y, color: Theme::LINE)
        direction = x2 <=> x1
        [line([x1, y], [x2 - (direction * (HEAD - 2)), y], color:), head(x2, y, direction, 0, color)]
      end

      # An arrowhead. (dx, dy) is the unit vector it points along.
      def head(x, y, dx, dy, color, size: HEAD)
        bx = x - (dx * size)
        by = y - (dy * size)
        half = size * 0.45
        triangle([x, y], [bx - (dy * half), by + (dx * half)], [bx + (dy * half), by - (dx * half)], color)
      end

      # A marker that points at a cell: down when direction is 1, up when it is -1.
      def pointer(x, y, direction)
        base = y - (direction * 10)
        triangle([x, y], [x - (direction * 4.5), base], [x + (direction * 4.5), base], Theme.role(:current).stroke)
      end

      def triangle(a, b, c, color) = Path.new(points: [[:M, *a], [:L, *b], [:L, *c], [:Z]], fill: color)

      def caption(text, x, y, anchor: :start) = Text.new(x:, y:, text:, font: Theme::CAPTION, anchor:)
    end
  end
end
