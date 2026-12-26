# parz

parz draws the figures that articles about lexers, parsers, automata, and data structures need. You describe what to show in a short Ruby DSL, and parz writes an SVG file.

The DSL has no way to set colors, sizes, or positions. The same file always gives the same bytes, and figures look alike no matter who, or which AI assistant, wrote them.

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

figure "number-now", title: "After reading 3." do
  diagram number, read: "3.", rest: "14"
end
```

![A state diagram with the state dot and its next transition highlighted](test/golden/number-now.svg)

parz works out the current state and the next transition from the definition. The same definition also gives a transition table and a trace.

## Installation

parz needs Ruby 3.4 or later and no other gems.

```bash
gem install parz
```

To write PNG files too, install `rsvg-convert` with `brew install librsvg` (macOS) or `apt install librsvg2-bin` (Debian and Ubuntu).

## Usage

Write the DSL in a file such as `figures/lexer.rb`, then run:

```bash
parz check figures/lexer.rb   # report mistakes and hard-to-read places
parz build figures/lexer.rb   # write images/*.svg and print Markdown links
```

| Command | What it does |
| --- | --- |
| `parz build FILE... [-o DIR] [--png]` | Writes the figures to `DIR` (default: `images`). Writes nothing if any file has a mistake. |
| `parz check FILE... [--json]` | Reports mistakes, overlapping text, unclear labels, and figures that are too wide. |
| `parz guide` | Prints the guide to the DSL. |
| `parz version` | Prints the version. |

The exit status is 0 for success, 1 for mistakes or for warnings from `check`, and 2 for wrong usage.

A DSL file runs as Ruby, so build only files you trust, as with a Rakefile.

## Figures

| Command | Draws |
| --- | --- |
| `tape` | Input and the read position |
| `diagram`, `transitions`, `trace` | A state diagram, a transition table, and the states an input goes through |
| `shift_reduce` with `trace` or `tree` | The steps of a shift-reduce parse, and the tree it builds |
| `tree` | Parse trees, syntax trees, and binary trees |
| `stack`, `queue`, `array`, `list` | Data structures |
| `table` | Parse tables and other tables |
| `code` | Code with notes and a current line |
| `step` | Any of the above, moment by moment |

![Each action of a shift-reduce parse with the stack and the remaining input](test/golden/lr-trace.svg)

[The guide](lib/parz/guide.md) has an example of every command.

## Using parz with an AI assistant

Add this to the `AGENTS.md` or `CLAUDE.md` of the repository that holds your articles:

```markdown
## Figures
When an article needs a figure, use parz instead of writing SVG.
1. Read the output of `parz guide`.
2. Write the DSL in `figures/ARTICLE.rb`.
3. Fix it until `parz check figures/ARTICLE.rb` reports 0 errors and 0 warnings.
4. Run `parz build figures/ARTICLE.rb -o images` and paste the printed Markdown into the article.
```

## Using parz from Ruby

```ruby
result = Parz.read("figures/lexer.rb") # result.figures and result.errors
svg = Parz.render(result.figures.first)
```

## Development

Run `bundle install`, then `bundle exec rake` to run the tests and RuboCop.

`test/golden/` holds the SVG file of every figure in `test/figures/`. After changing how figures look on purpose, run `UPDATE_GOLDEN=1 bundle exec rake test` and review the difference.

## License

parz is available under the [MIT License](LICENSE.txt).
