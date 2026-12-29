# Changelog

## Unreleased

- `parz build --only ID` renders selected figures. Repeat `--only` to select more than one.
- Automaton traces now wrap a token with no transition when it would run past the right edge.
- Layout skips redundant coordinate changes and avoids copying the whole trace at each step.

## 0.1.0 (2026-12-27)

First release. It needs Ruby 3.4 or later and no other gems.

- A Ruby DSL for figures in articles about lexers, parsers, automata, and data structures.
- State diagrams, transition tables, and traces from one `automaton` definition.
- Traces and syntax trees from the actions of a shift-reduce parser. parz checks each action.
- Tapes, stacks, queues, arrays, lists, trees, tables, and code, with highlights and numbered steps.
- `parz build` writes SVG files, and PNG files with `--png`.
- `parz check` reports mistakes with a line and a fix, and warns about places that are hard to read.
- `parz guide` prints a short guide to the DSL to give to an AI assistant.
