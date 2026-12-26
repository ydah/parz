# frozen_string_literal: true

module Parz
  Role = Data.define(:fill, :stroke, :text, :width, :dash, :badge)
  Font = Data.define(:family, :size, :color, :bold) do
    def initialize(family:, size:, color:, bold: false) = super
  end

  # Colors, sizes, and fonts. No other file contains a color value.
  module Theme
    MONO = "Menlo, 'Liberation Mono', 'DejaVu Sans Mono', Consolas, " \
           "'Hiragino Sans', 'Yu Gothic', Meiryo, 'Noto Sans CJK JP', 'Noto Sans JP', monospace"
    SANS = "'Hiragino Sans', 'Yu Gothic', Meiryo, 'Noto Sans CJK JP', 'Noto Sans JP', sans-serif"

    BACKGROUND = "#FFFFFF"
    PANEL = "#F5F7FA"
    RULE = "#CBD2D9"
    LINE = "#52606D"
    INK = "#1F2933"
    MUTED = "#5A6775"

    ROLES = {
      nil => Role.new("#FFFFFF", LINE, INK, 1.5, nil, nil),
      current: Role.new("#DCEBFF", "#1D5FBF", "#0B3D91", 3, nil, nil),
      done: Role.new("#E9ECEF", "#7B8794", "#5A6775", 1.5, nil, nil),
      added: Role.new("#DDF5E6", "#1E7D45", "#14532D", 2, nil, "+"),
      removed: Role.new("#FFFFFF", "#A15C07", "#7A4405", 2, "5 4", "−"),
      error: Role.new("#FDE3E1", "#B42318", "#7A1A12", 3, nil, "!")
    }.freeze

    CELL = Font.new(family: MONO, size: 16, color: INK)
    STATE = Font.new(family: MONO, size: 14, color: INK)
    TABLE_HEAD = STATE.with(bold: true)
    TABLE_BLANK = STATE.with(color: RULE)
    CODE = STATE
    EDGE = Font.new(family: MONO, size: 13, color: INK)
    POINTER = EDGE.with(color: ROLES[:current].text)
    NOTE = Font.new(family: SANS, size: 13, color: INK)
    INDEX = Font.new(family: MONO, size: 12, color: MUTED)
    CAPTION = Font.new(family: SANS, size: 12, color: MUTED)
    LABEL = CAPTION.with(bold: true)
    READ_HEAD = LABEL.with(color: ROLES[:current].text)
    BADGE = LABEL.with(color: BACKGROUND)
    HEADING = Font.new(family: SANS, size: 14, color: INK, bold: true)

    CELL_SIZE = 36
    CELL_PAD = 10
    STATE_RADIUS = 23
    LEVEL_GAP = 64
    SIBLING_GAP = 16
    TABLE_ROW = 34
    CODE_ROW = 24
    PART_GAP_X = 40
    PART_GAP_Y = 24
    MARGIN = 20
    WRAP = 720
    MAX_WIDTH = 960

    module_function

    def role(name) = ROLES.fetch(name)
  end
end
