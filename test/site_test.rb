# frozen_string_literal: true

require "test_helper"
require "tmpdir"
require_relative "../site/build"

class SiteTest < Minitest::Test
  def test_every_link_leads_somewhere
    Dir.mktmpdir do |dir|
      root = Pathname(dir)
      Site.build(root)
      pages = root.glob("**/*.html").to_h { [it, it.read(encoding: "UTF-8")] }
      pages.each do |page, html|
        refute_match(/```|@@|\{\{|\.md[#"]/, html.gsub(%r{https://[^"]+}, ""), page)
        html.scan(/(?:href|src)="([^"]+)"/).flatten.grep_v(/\Ahttps:/).each { assert_link(pages, page, it) }
      end
      search = JSON.parse(root.join("search.json").read(encoding: "UTF-8"))
      search.each { assert_link(pages, root.join("index.html"), it["url"]) }
    end
  end

  def test_examples_in_the_docs_have_no_warnings
    Site::PAGES.each_key do |name|
      Site.run(docs(name)).each do |figure|
        assert_empty Parz::Lint.call(Parz::Layout.call(figure)), "#{name}: #{figure.id}"
      end
    end
  end

  def test_the_docs_cover_every_command
    text = Site::PAGES.keys.map { docs(it) }.join
    Parz::Dsl::SCOPES.each_value do |scope|
      Parz::Dsl.commands(scope).each { assert_match(/^## #{it}$|`#{it}[(` ]/, text, it) }
    end
  end

  private

  def docs(name) = File.read(File.expand_path("../docs/#{name}.md", __dir__), encoding: "UTF-8")

  def assert_link(pages, page, href)
    path, anchor = href.split("#", 2)
    target = path.empty? ? page : page.dirname.join(path).cleanpath
    target = target.join("index.html") if target.directory?
    assert_path_exists target, "#{href} in #{page}"
    assert_includes pages[target], %(id="#{anchor}"), "#{href} in #{page}" if anchor
  end
end
