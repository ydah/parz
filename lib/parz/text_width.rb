# frozen_string_literal: true

module Parz
  # Estimates text width without looking at real fonts: 0.61em for ASCII, 1em for the rest.
  module TextWidth
    ASCII = 0.61
    OTHER = 1.0

    module_function

    def of(text, size)
      em = text.to_s.each_grapheme_cluster.sum { |g| g.ascii_only? ? ASCII : OTHER }
      (em * size).ceil
    end
  end
end
