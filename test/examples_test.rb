# frozen_string_literal: true

require "test_helper"
require_relative "../site/build"

# Keeps examples/images/ and examples/README.md the same as what examples/*.rb gives now.
class ExamplesTest < Minitest::Test
  DIR = Site::ROOT.join("examples")

  Site::ROOT.glob("examples/*.rb").each do |path|
    define_method("test_#{path.basename(".rb")}") do
      Site.figures(path).each do |figure|
        assert_empty Parz::Lint.call(Parz::Layout.call(figure)), figure.id
        assert_current DIR.join("images/#{figure.id}.svg"), Parz.render(figure)
      end
    end
  end

  def test_no_image_is_left_over
    ids = Site.example_list.flat_map { it[:figures].map(&:id) }
    images = DIR.glob("images/*.svg").map { it.basename(".svg").to_s }
    assert_equal ids.uniq, ids
    assert_empty images - ids
  end

  def test_readme
    sections = Site.example_list.map do |example|
      images = example[:figures].map { "![#{it.title}](images/#{it.id}.svg)" }
      file = "#{example[:name]}.rb"
      "## #{example[:title]}\n\n#{example[:text]} See [`#{file}`](#{file}).\n\n#{images.join("\n\n")}\n"
    end
    assert_current DIR.join("README.md"), <<~MARKDOWN
      # Examples

      Each file holds the DSL for the figures below it. Build one with `parz build examples/lexer.rb`.

      #{sections.join("\n")}
    MARKDOWN
  end

  private

  def assert_current(path, content)
    content = "#{content.chomp}\n"
    path.write(content) if ENV["UPDATE_GOLDEN"]
    assert_path_exists path
    assert_equal content, "#{path.read(encoding: "UTF-8").chomp}\n", "#{path} is out of date"
  end
end
