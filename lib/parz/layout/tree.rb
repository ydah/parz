# frozen_string_literal: true

module Parz
  module Layout
    # Puts leaves in order from the left and each parent centered over its children.
    module Tree
      SIZE = Theme::CELL_SIZE
      GAP = Theme::SIBLING_GAP

      # A nil node reserves space for the empty side of a binary tree.
      Sub = Struct.new(:node, :y, :kids, :node_width, :w, :left, :center) do
        def x = left + center
      end

      module_function

      def call(part)
        return Box.fit([Cells.caption("empty", 0, SIZE / 2)]) if part.roots.empty?

        roots = part.roots.map { Sub.new(it, 0) }
        order = preorder(roots)
        order.reverse_each { measure(it) }
        align(roots, 0)
        lines = []
        shapes = []
        order.each do |sub|
          next unless sub.node

          sub.kids.each do |kid|
            kid.left += sub.left
            lines << Cells.line([sub.x, sub.y + SIZE], [kid.x, kid.y]) if kid.node
          end
          shapes.concat(draw(sub.node, sub.x - (sub.node_width / 2.0), sub.y, sub.node_width))
        end
        Box.fit(lines.concat(shapes))
      end

      def preorder(roots)
        pending = roots.reverse
        order = []
        until pending.empty?
          sub = pending.pop
          order << sub
          sub.kids = sub.node ? sub.node.children.map { Sub.new(it, sub.y + Theme::LEVEL_GAP) } : []
          sub.kids.reverse_each { pending << it }
        end
        order
      end

      def measure(sub)
        kids = sub.kids
        span = kids.sum(&:w) + (GAP * [kids.size - 1, 0].max)
        sub.node_width = sub.node ? Cells.width(sub.node.cell) : SIZE
        sub.w = [sub.node_width, span].max
        align(kids, (sub.w - span) / 2.0)
        half = sub.node_width / 2.0
        sub.center = kids.empty? ? half : ((kids.first.x + kids.last.x) / 2.0).clamp(half, sub.w - half)
      end

      def align(subs, left)
        subs.each do |sub|
          sub.left = left
          left += sub.w + GAP
        end
      end

      def draw(node, x, y, w)
        Cells.cell(node.cell, x, y, w, rx: node.token ? 0 : SIZE / 2) + Cells.badge(node.cell.role, x + w, y)
      end
    end
  end
end
