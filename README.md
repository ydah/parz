<h1 align="center">
  <a href="https://ydah.github.io/parz/"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/parz-wordmark-dark.svg"><img src="docs/images/parz-wordmark.svg" width="260" alt="parz"></picture></a>
</h1>

<p align="center">
  <strong>Figures for articles about parsers and automata, from a few lines of Ruby</strong>
</p>

<p align="center">
  <a href="https://rubygems.org/gems/parz"><img src="https://img.shields.io/gem/v/parz?style=flat-square&amp;label=gem&amp;color=1D5FBF&amp;logo=rubygems&amp;logoColor=white" alt="RubyGems version"></a>
  <a href="parz.gemspec"><img src="https://img.shields.io/badge/Ruby-3.4%2B-cc342d?style=flat-square&amp;logo=ruby&amp;logoColor=white" alt="Ruby 3.4 or later"></a>
  <a href="https://github.com/ydah/parz/actions/workflows/main.yml"><img src="https://img.shields.io/github/actions/workflow/status/ydah/parz/main.yml?style=flat-square&amp;branch=main&amp;label=CI" alt="CI status"></a>
  <a href="LICENSE.txt"><img src="https://img.shields.io/badge/license-MIT-4b5563?style=flat-square" alt="MIT License"></a>
</p>

<p align="center">
  <a href="https://ydah.github.io/parz/">Website</a> ·
  <a href="https://ydah.github.io/parz/reference/">Reference</a> ·
  <a href="examples/README.md">Examples</a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#gallery">Gallery</a> ·
  <a href="#command-line">Command line</a> ·
  <a href="#ai-assistants">AI assistants</a>
</p>

---

parz draws the figures that articles about lexers, parsers, automata, and data structures need. You describe what to show in a short Ruby DSL. parz decides how it looks and writes an SVG file.

## Features

- **One definition, many figures.** An automaton gives a state diagram, a transition table, a trace, and a table of results for several inputs.
- **Steps worked out for you.** parz finds the current state, the parser stack, and the remaining input.
- **One look.** The DSL has no way to set colors, sizes, or positions, so figures match no matter who, or which AI assistant, wrote them.
- **Checks before you publish.** `parz check` reports mistakes with a fix, overlapping text, and unclear labels.
- **Clean diffs.** The same file always gives the same bytes.
- **No dependencies.** parz needs only Ruby.

## Installation

parz needs Ruby 3.4 or later.

```bash
gem install parz
```

To write PNG files too, install `rsvg-convert` with `brew install librsvg` (macOS) or `apt install librsvg2-bin` (Debian and Ubuntu).

## Quick start

Write the DSL in `figures/lexer.rb`:

```ruby
number = automaton do
  state :q0, start: true
  state :int, accept: true
  state :dot
  state :frac, accept: true

  edge :q0, :int, on: "0".."9"
  edge :int, :int, on: "0".."9"
  edge :int, :dot, on: "."
  edge :dot, :frac, on: "0".."9"
  edge :frac, :frac, on: "0".."9"
end

figure("lexer-now", title: "After reading 3.") { diagram number, read: "3.", rest: "14" }
figure("lexer-table", title: "The transition table of the DFA") { transitions number }
figure("lexer-trace", title: "Reading 3.14") { trace number, "3.14" }
```

Check the file, then build the images:

```bash
parz check figures/lexer.rb   # report mistakes and hard-to-read places
parz build figures/lexer.rb   # write images/*.svg and print Markdown links
```

**`diagram number, read: "3.", rest: "14"`**

![A state diagram with the state dot and its next transition highlighted](examples/images/lexer-now.svg)

**`transitions number`**

![The transition table of the same automaton](examples/images/lexer-table.svg)

**`trace number, "3.14"`**

![The states that the input 3.14 goes through](examples/images/lexer-trace.svg)

On `main`, add this figure to compare several inputs in one table.

```ruby
figure("lexer-runs", title: "Which inputs are numbers?") { runs number, ["", "42", "3.14", "3.", "3x"] }
```

![The automaton accepts 42 and 3.14, rejects empty input and 3., and stops at x in 3x](examples/images/lexer-runs.svg)

## Gallery

<table>
  <tr>
    <td align="center"><a href="examples/README.md"><img src="examples/images/ll1-table.svg" alt="An LL(1) parse table"></a><br>Parse tables</td>
    <td align="center"><a href="examples/README.md"><img src="examples/images/prism-ast.svg" alt="The syntax tree of x = 1 + 2 * 3"></a><br>Syntax trees</td>
  </tr>
  <tr>
    <td align="center"><a href="examples/README.md"><img src="examples/images/order-states.svg" alt="The states of an order"></a><br>State machines</td>
    <td align="center"><a href="examples/README.md"><img src="examples/images/bst-insert.svg" alt="Inserting into a binary search tree"></a><br>Data structures</td>
  </tr>
</table>

See [`examples/`](examples/README.md) for complete files with their images, such as a shift-reduce parse and a recursive descent parser step by step.

| Command | Draws |
| --- | --- |
| `tape` | Input and the read position |
| `diagram`, `transitions`, `trace` | A state diagram, a transition table, and the states an input goes through |
| `runs` | The last states and result for each input |
| `shift_reduce` with `trace` or `tree` | A whole parse, [selected steps](docs/parsing.md#show-part-of-a-parse), or the trees on the stack after any action |
| `tree` | Parse trees, syntax trees, and binary trees |
| `stack`, `queue`, `array`, `list` | Data structures |
| `table` | Parse tables and other tables |
| `code` | Code with notes and a current line |
| `step` | Any of the above, moment by moment |

The [reference](https://ydah.github.io/parz/reference/) covers every command and option.

## Command line

| Command | What it does |
| --- | --- |
| `parz build FILE... [-o DIR] [--png] [--only ID]` | Writes the figures to `DIR` (default: `images`). Writes nothing if any file has a mistake. |
| `parz check FILE... [--json]` | Reports mistakes, overlapping text, unclear labels, and figures that are too wide. |
| `parz guide` | Prints the guide to the DSL. |
| `parz version` | Prints the version. |

To rebuild just the trace from the quick start, run `parz build figures/lexer.rb --only lexer-trace`. Repeat `--only` to select more figures.

The exit status is 0 for success, 1 for mistakes or for warnings from `check`, and 2 for wrong usage.

> [!WARNING]
> A DSL file runs as Ruby, so build only files you trust, as with a Rakefile.

## AI assistants

Add this to the `AGENTS.md` or `CLAUDE.md` of the repository that holds your articles:

```markdown
## Figures
When an article needs a figure, use parz instead of writing SVG.
1. Read the output of `parz guide`.
2. Write the DSL in `figures/ARTICLE.rb`.
3. Fix it until `parz check figures/ARTICLE.rb` reports 0 errors and 0 warnings.
4. Run `parz build figures/ARTICLE.rb -o images` and paste the printed Markdown into the article.
```

## Ruby API

```ruby
result = Parz.read("figures/lexer.rb") # result.figures and result.errors
svg = Parz.render(result.figures.first)
```

## Contributing

Bug reports and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how to run the tests and change how figures look.

## License

parz is available under the [MIT License](LICENSE.txt).
