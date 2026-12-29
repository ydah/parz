# frozen_string_literal: true

require "test_helper"
require "rexml/document"

class SvgTest < Minitest::Test
  def test_escapes_text_and_drops_characters_xml_does_not_allow
    svg = render('tape "<&\"\e\0"', title: 'a < b & "c"')
    document = REXML::Document.new(svg)
    assert_equal 'a < b & "c"', document.root.elements["title"].text
    assert_equal 'a < b & "c"', document.root.attributes["aria-label"]
    assert_equal ["<", "&", '"', '\e', '\x00'], document.root.get_elements("text").map(&:text)
  end

  def test_uses_only_elements_that_are_safe_to_inline
    Dir[File.join(__dir__, "golden/*.svg")].each do |path|
      svg = File.read(path, encoding: "UTF-8")
      assert_empty svg.scan(/<(\w+)/).flatten.uniq - %w[svg title rect path text], path
      refute_match(/ (id|class|style)=/, svg, path)
      refute_match(/ (x|y|width|height|rx|d)="[^"]*\.\d\d/, svg, path)
    end
  end

  def test_width_estimates_count_wide_characters_as_one_em
    mono = Parz::Theme::CELL.with(size: 10)
    assert_equal 20, Parz::TextWidth.of("\u{3042}\u{4E00}", mono)
    assert_equal 13, Parz::TextWidth.of("ab", mono)
    assert_equal 7, Parz::TextWidth.of("\r\n", mono)
    assert_equal 10, Parz::TextWidth.of("e\u0301", mono)
    assert_equal 0, Parz::TextWidth.of(nil, mono)
  end

  private

  def render(source, title:)
    parts = Parz::Dsl::FigureScope.parts("the figure") { instance_eval(source) }
    Parz.render(Parz::Figure.new("x", title, parts, 1))
  end
end
