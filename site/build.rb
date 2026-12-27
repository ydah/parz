# frozen_string_literal: true

require "cgi/escape"
require "fileutils"
require "json"
require "kramdown"
require "kramdown-parser-gfm"
require "pathname"
require "tempfile"
require_relative "../lib/parz"

# Builds the documentation site from docs/ and examples/. Every DSL example in docs/ is run,
# and its figures are placed under it.
module Site
  ROOT = Pathname(__dir__).parent
  REPO = "https://github.com/ydah/parz"
  GUIDES = { "tutorial" => "Make a figure" }.freeze
  REFERENCE = {
    "files" => "Files, steps, and highlights", "parts" => "Parts", "automata" => "Automata",
    "parsing" => "Shift and reduce", "cli" => "Command line"
  }.freeze
  PAGES = GUIDES.merge(REFERENCE).freeze
  HOME = %w[lexer-dfa lexer-table lexer-trace lexer-now].freeze
  FENCE = /^```ruby\n(.*?)^```\n/m

  module_function

  def build(out)
    out = Pathname(out)
    FileUtils.mkdir_p(%w[docs reference examples].map { out.join(it) })
    FileUtils.cp(ROOT.join("site/public").children + ROOT.glob("docs/images/parz{,-wordmark}.svg"), out)
    pages = PAGES.keys.to_h { [it, markdown(ROOT.join("docs/#{it}.md"))] }
    pages.each { |name, html| out.join("docs/#{name}.html").write(document(name, html)) }
    FileUtils.cp(out.join("docs/tutorial.html"), out.join("docs/index.html"))
    out.join("search.json").write(JSON.generate(pages.flat_map { |name, html| search_entries(name, html) }))
    out.join("reference/index.html").write(layout("Reference", reference(pages), section: "reference"))
    out.join("examples/index.html").write(layout("Examples", examples, section: "examples"))
    out.join("index.html").write(layout("Figures for articles about parsers and automata", home, section: "home"))
  end

  # Figures of a DSL file. Raises on a mistake, so that a broken example never reaches the site.
  def figures(path)
    result = Parz.read(path)
    raise result.errors.map(&:report).join("\n") if result.errors.any?

    result.figures
  end

  def markdown(path)
    source = path.read(encoding: "UTF-8")
    figures = run(source)
    marked = source.gsub(FENCE) do |block|
      first = $LAST_MATCH_INFO.pre_match.count("\n") + 1
      inside = figures.select { it.line.between?(first, first + block.count("\n")) }
      "#{block}\n#{inside.map { "@@#{it.id}@@" }.join("\n\n")}\n"
    end
    svgs = figures.to_h { [it.id, frame(it)] }
    options = { input: "GFM", hard_wrap: false, syntax_highlighter: nil, smart_quotes: "39,39,34,34" }
    Kramdown::Document.new(marked, options).to_html
                      .gsub(%r{<p>@@([a-z0-9-]+)@@</p>}) { svgs.fetch($LAST_MATCH_INFO[1]) }
                      .gsub(/href="([a-z]+)\.md/, 'href="\1.html')
                      .gsub(%r{<table>.*?</table>}m) { %(<div class="scroll">#{it}</div>) }
  end

  # Runs the examples of a page as one file. Other lines are blank, so that line numbers stay the same.
  def run(source)
    code = source.gsub(/^```ruby\n.*?^```\n|[^\n]+/m) do |text|
      text.start_with?("```ruby\n") ? "\n#{text.lines[1...-1].join}\n" : ""
    end
    Tempfile.create(["docs", ".rb"]) do |file|
      file.write(code)
      file.close
      figures(file.path)
    end
  end

  def frame(figure) = %(<figure>#{Parz.render(figure)}</figure>)

  def document(name, html)
    toc = contents(html)
    aside = toc.empty? ? "" : %(<nav class="toc" aria-label="On this page"><strong>On this page</strong>#{toc}</nav>)
    section = GUIDES.key?(name) ? "docs" : "reference"
    layout(PAGES[name], "#{chapters(name)}<article>#{html}</article>#{aside}", section:, kind: "documents")
  end

  # Links to the sections of a page.
  def contents(html, page = "")
    html.scan(%r{<h2 id="([^"]+)">(.*?)</h2>}m).map { |id, title| %(<a href="#{page}##{id}">#{title}</a>) }.join
  end

  def chapters(current)
    groups = { "Get started" => GUIDES, "Reference" => REFERENCE }.map do |title, pages|
      links = pages.map { |slug, label| %(<a href="#{slug}.html"#{here(slug == current)}>#{label}</a>) }
      "<strong>#{title}</strong>#{links.join}"
    end
    <<~HTML
      <details class="chapters" open>
        <summary>Browse documentation</summary>
        <nav aria-label="Documentation">#{groups.join}</nav>
      </details>
    HTML
  end

  def here(current) = current ? ' aria-current="page"' : ""

  def reference(pages)
    sections = REFERENCE.map do |name, title|
      page = "../docs/#{name}.html"
      %(<section><h2><a href="#{page}">#{title}</a></h2><div>#{contents(pages[name], page)}</div></section>)
    end
    <<~HTML
      <h1>Reference</h1>
      <p>Every command and option of parz #{Parz::VERSION}. This manual follows the main branch.</p>
      #{sections.join("\n")}
    HTML
  end

  # The title, the description, and the code of an example. The comment at the top of the file holds the first two.
  def example(path)
    head, code = path.read(encoding: "UTF-8").split("\n\n", 2)
    title, _, *text = head.lines(chomp: true).map { it.delete_prefix("#").strip }
    { name: path.basename(".rb").to_s, title:, text: text.join(" "), code:, figures: figures(path) }
  end

  def example_list = ROOT.glob("examples/*.rb").sort.map { example(it) }

  def examples
    list = example_list
    links = list.map { %(<a href="##{it[:name]}">#{it[:title]}</a>) }.join
    sections = list.map do |item|
      <<~HTML
        <section id="#{item[:name]}">
          <h2>#{item[:title]}</h2>
          <p>#{CGI.escapeHTML(item[:text])}</p>
          #{item[:figures].map { frame(it) }.join("\n")}
          <details><summary>#{item[:name]}.rb</summary><pre><code>#{CGI.escapeHTML(item[:code])}</code></pre></details>
          <a href="#{REPO}/blob/main/examples/#{item[:name]}.rb">Source on GitHub</a>
        </section>
      HTML
    end
    "<h1>Examples</h1><p>Open the file name under the figures to see the code that draws them.</p>" \
      "<nav class=\"jump\" aria-label=\"Examples\">#{links}</nav>#{sections.join}"
  end

  # The automaton of the lexer example, and a button for each command that draws it.
  def home
    lexer = example(ROOT.join("examples/lexer.rb"))
    drawn = lexer[:figures].to_h { [it.id, it] }
    buttons = HOME.map do |id|
      command = CGI.escapeHTML(lexer[:code][/^figure\("#{id}".*?\{ (.*) \}$/, 1])
      checked = " checked" if id == HOME.first
      %(<input type="radio" name="figure" id="show-#{id}"#{checked}><label for="show-#{id}">#{command}</label>)
    end
    panels = HOME.map { |id| %(<div class="panel" data-for="#{id}">#{Parz.render(drawn.fetch(id))}</div>) }
    ROOT.join("site/home.html").read(encoding: "UTF-8")
        .sub("<!-- code -->") { CGI.escapeHTML(lexer[:code][/\A.*?^end$/m]) }
        .sub("<!-- figures -->") { (buttons + panels).join("\n") }
  end

  def search_entries(name, html)
    html.split(/(?=<h[123] id=)/).filter_map do |part|
      id, title = part.match(%r{\A<h[123] id="([^"]+)">(.*?)</h}m)&.captures
      next unless id

      text = part.gsub(%r{<figure>.*?</figure>}m, " ")
      { page: PAGES[name], title: plain(title), url: "docs/#{name}.html##{id}", text: plain(text) }
    end
  end

  def plain(html) = CGI.unescapeHTML(html.gsub(/<[^>]+>/, " ")).split.join(" ")

  def layout(title, content, section:, kind: section)
    root = section == "home" ? "./" : "../"
    nav = { "docs" => "Get started", "reference" => "Reference", "examples" => "Examples" }.map do |slug, label|
      %(<a href="#{root}#{slug}/"#{here(slug == section)}>#{label}</a>)
    end
    values = { title:, root:, nav: nav.join, kind:, content:, version: Parz::VERSION, repo: REPO }
    ROOT.join("site/layout.html").read(encoding: "UTF-8")
        .gsub(/\{\{(\w+)\}\}/) { values.fetch($LAST_MATCH_INFO[1].to_sym) }
  end
end

Site.build(ARGV.fetch(0, "_site")) if $PROGRAM_NAME == __FILE__
