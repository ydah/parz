# frozen_string_literal: true

module Parz
  module Layout
    # Puts leaves in order from the left and each parent centered over its children.
    module Tree
      SIZE = Theme::CELL_SIZE
      GAP = Theme::SIBLING_GAP

      # A subtree and the width reserved for it. An empty side of a binary tree has no node.
      Sub = Data.define(:node, :w, :kids) do
        def node_width = node ? Cells.width(node.cell) : SIZE
        def kids_width = kids.sum(&:w) + (GAP * [kids.size - 1, 0].max)
      end
      Placed = Data.define(:x, :lines, :shapes)

      module_function

      def call(part)
        subs = part.roots.map { measure(it) }
        lefts = subs.inject([0]) { |acc, sub| acc << (acc.last + sub.w + GAP) }
        placed = subs.zip(lefts).map { |sub, x| place(sub, x, 0) }
        Box.fit(placed.flat_map(&:lines) + placed.flat_map(&:shapes))
      end

      def measure(node)
        sub = Sub.new(node, 0, node ? node.children.map { measure(it) } : [])
        sub.with(w: [sub.node_width, sub.kids_width].max)
      end

      def place(sub, x, y)
        kids = place_kids(sub, x + ((sub.w - sub.kids_width) / 2.0), y + Theme::LEVEL_GAP)
        half = sub.node_width / 2.0
        cx = kids.empty? ? x + half : ((kids.first.x + kids.last.x) / 2.0).clamp(x + half, x + sub.w - half)
        return Placed.new(cx, [], []) unless sub.node

        links = kids.zip(sub.kids).filter_map { |kid, s| [kid.x, y + Theme::LEVEL_GAP] if s.node }
        Placed.new(cx, links.map { Cells.line([cx, y + SIZE], it) } + kids.flat_map(&:lines),
                   draw(sub.node, cx - half, y, sub.node_width) + kids.flat_map(&:shapes))
      end

      def place_kids(sub, x, y)
        lefts = sub.kids.inject([x]) { |acc, kid| acc << (acc.last + kid.w + GAP) }
        sub.kids.zip(lefts).map { |kid, left| place(kid, left, y) }
      end

      def draw(node, x, y, w)
        Cells.cell(node.cell, x, y, w, rx: node.token ? 0 : SIZE / 2) + Cells.badge(node.cell.role, x + w, y)
      end
    end
  end
end
