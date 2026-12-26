# frozen_string_literal: true

module Parz
  # Turns a figure into a Box: lays out each part, stacks the steps, and adds margins and a background.
  module Layout
    PARTS = {
      Part::Tape => Linear.method(:tape),
      Part::Stack => Linear.method(:stack),
      Part::Queue => Linear.method(:queue),
      Part::Array => Linear.method(:array),
      Part::List => Linear.method(:list),
      Part::Tree => Tree.method(:call),
      Part::Table => Table.method(:call),
      Part::Transitions => Table.method(:transitions),
      Part::Code => Code.method(:call),
      Part::Run => RunTrace.method(:call),
      Part::Parse => ParseTrace.method(:call),
      Part::Diagram => ->(part) { Diagram.new(part).call }
    }.freeze
    # Wide parts that get a row of their own.
    WIDE = [Part::Tape, Part::Queue, Part::Array, Part::List, Part::Run, Part::Parse].freeze
    LABEL_HEIGHT = 24
    HEADING_HEIGHT = 36
    FRAME_GAP = 20

    # The left edge of a part, and whether the part starts a new row.
    Slot = Data.define(:x, :starts_row)

    module_function

    def call(figure)
      labeled = figure.frames.any? { it.parts.size > 1 }
      boxes = figure.frames.map { |frame| frame.parts.map { part(it, labeled) } }
      frames = figure.frames.zip(boxes, slots(figure.frames, boxes)).each_with_index.map do |(frame, row, xs), i|
        top = frame.title ? HEADING_HEIGHT : 0
        Box.fit([*heading(frame, i), *flow(row, xs).map { it.move(0, top) }])
      end
      page(frames)
    end

    def part(part, labeled)
      box = PARTS.fetch(part.class).call(part)
      return box unless labeled || part.label

      label = Text.new(x: 0, y: Theme::LABEL.size * 0.6, text: Part.name_of(part), font: Theme::LABEL, anchor: :start)
      Box.new([box.w, label.bounds[2]].max, box.h + LABEL_HEIGHT, [label, *box.move(0, LABEL_HEIGHT)])
    end

    # Steps made of the same parts share positions, sized by the widest part in each column.
    def slots(frames, boxes)
      kinds = frames.map { |frame| frame.parts.map(&:class) }
      shared = kinds.zip(boxes).group_by(&:first).to_h do |classes, same|
        widths = same.map { |_, row| row.map(&:w) }.transpose.map(&:max)
        [classes, row_slots(classes, widths)]
      end
      kinds.map { shared.fetch(it) }
    end

    def row_slots(classes, widths)
      right = nil # nil when nothing can go to the right
      classes.zip(widths).map do |kind, w|
        wide = WIDE.include?(kind)
        x = right + Theme::PART_GAP_X if right && !wide
        x = nil if x && x + w > Theme::WRAP
        right = wide ? nil : (x || 0) + w
        Slot.new(x || 0, x.nil?)
      end
    end

    def flow(boxes, slots)
      top = 0
      bottom = -Theme::PART_GAP_Y
      boxes.zip(slots).flat_map do |box, slot|
        top = bottom + Theme::PART_GAP_Y if slot.starts_row
        bottom = [bottom, top + box.h].max
        box.move(slot.x, top)
      end
    end

    def heading(frame, index)
      return [] unless frame.title

      size = 20
      half = size / 2
      [Rect.new(x: 0, y: 0, w: size, h: size, rx: half, fill: Theme::LINE),
       Text.new(x: half, y: half, text: (index + 1).to_s, font: Theme::BADGE),
       Text.new(x: size + 8, y: half, text: frame.title, font: Theme::HEADING, anchor: :start)]
    end

    def page(frames)
      margin = Theme::MARGIN
      w = frames.map(&:w).max + (margin * 2)
      tops = frames.inject([margin]) { |acc, box| acc << (acc.last + box.h + (FRAME_GAP * 2)) }
      h = tops.last - (FRAME_GAP * 2) + margin
      rules = tops[1...-1].map { separator(margin, w - margin, it - FRAME_GAP) }
      Box.new(w, h, [Rect.new(x: 0, y: 0, w:, h:, fill: Theme::BACKGROUND), *rules,
                     *frames.zip(tops).flat_map { |box, y| box.move(margin, y) }])
    end

    def separator(left, right, y) = Cells.line([left, y], [right, y], color: Theme::RULE, width: 1)
  end
end
