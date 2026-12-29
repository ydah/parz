# Command line

`FILE` is a DSL file. You can pass several. The exit status is 0 for success, 1 for mistakes in a file or for warnings from `check`, and 2 for wrong usage.

## parz build

`parz build FILE... [-o DIR] [--png] [--only ID]`

Writes one SVG file per figure and prints a Markdown link for each. If any file has a mistake, it writes nothing.

| Option | Effect |
| --- | --- |
| `-o DIR` | Writes to `DIR`. The default is `images`. |
| `--png` | Also writes PNG files at twice the size, and prints links to them. |
| `--only ID` | Renders only the named figure. Repeat the option to select more figures. |

`--png` needs `rsvg-convert`. Install it with `brew install librsvg` on macOS, or `apt install librsvg2-bin` on Debian and Ubuntu.

```sh
parz build figures/*.rb -o public/images
parz build figures/lexer.rb --only integer-trace
```

Use the first argument of `figure` as the ID. The second command builds the trace from [Make a figure](tutorial.md).

parz reads all input files and writes each selected figure once, in definition order. It leaves other files in the output directory untouched. If any ID is unknown, parz exits with status 2 and writes nothing.

## parz check

`parz check FILE... [--json]`

Reports mistakes and warnings without writing anything. One run reports the mistakes of every figure, each with a line and a fix.

A warning marks a place that is hard to read: text that overlaps, crosses a border, or runs off the figure, a label as close to another arrow as to its own, or a figure wider than 960px. The figure still builds.

With `--json`, it prints this object. A warning has the same keys as an error.

```json
{
  "figures": 1,
  "errors": [
    {
      "file": "figures/lexer.rb",
      "line": 5,
      "code": "unknown_state",
      "message": "state :imt is not declared",
      "hint": "did you mean :int?"
    }
  ],
  "warnings": []
}
```

## parz guide

Prints a short guide to the DSL to give to an AI assistant.

## parz version

Prints the version.
