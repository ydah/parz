# frozen_string_literal: true

module Parz
  module Layout
    module Code
      ROW = Theme::CODE_ROW
      PAD = 8
      TEXT_X = 42

      module_function

      def call(part)
        w = TEXT_X + part.lines.map { TextWidth.of(it.text, Theme::CODE.size) }.max + 20
        panel = Rect.new(x: 0, y: 0, w:, h: (part.lines.size * ROW) + (PAD * 2), rx: 6,
                         fill: Theme::PANEL, stroke: Theme::RULE, width: 1)
        rows = part.lines.each_with_index.flat_map do |line, i|
          y = PAD + (i * ROW)
          [*(highlight(y, w) if i == part.current), *line(line, i + 1, y + (ROW / 2)), *note(line, y + (ROW / 2), w)]
        end
        Box.fit([panel, *rows])
      end

      def highlight(y, w)
        look = Theme.role(:current)
        middle = y + (ROW / 2)
        [Rect.new(x: 1, y:, w: w - 2, h: ROW, fill: look.fill),
         Cells.triangle([16, middle], [6, middle + 4.5], [6, middle - 4.5], look.stroke)]
      end

      def line(line, number, y)
        [Text.new(x: 32, y:, text: number.to_s, font: Theme::INDEX, anchor: :end),
         *(Text.new(x: TEXT_X, y:, text: line.text, font: Theme::CODE, anchor: :start) unless line.text.empty?)]
      end

      def note(line, y, w)
        return [] unless line.note

        from = TEXT_X + TextWidth.of(line.text, Theme::CODE.size) + 10
        [Cells.line([from, y], [w + 24, y], width: 1, dash: "2 3"),
         Text.new(x: w + 32, y:, text: line.note, font: Theme::NOTE, anchor: :start)]
      end
    end
  end
end
