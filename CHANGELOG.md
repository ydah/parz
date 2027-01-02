# Changelog

## 0.2.0 (2027-01-03)

### Added

- `parz build --only ID` renders selected figures. Repeat `--only` to select more than one.
- `runs` compares the last states and results of several inputs in one table.
- `trace parse, steps: 4..6` shows selected actions with their original numbers. `tree parse, at: 5` draws the stack after step 5.
- `reduce` accepts the `→` arrow shown in traces.

### Fixed

- Actions after `accept` now report that the parse has ended.
- Deep trees no longer depend on Ruby's call stack. parz reports cycles in tree inputs and labels an empty parser stack.
- Diagrams now handle an edge that refers to state `1` as `1.0`.
- `tape`, `diagram`, and `transitions` report an error when given `false` as a sequence.
- Automaton traces now wrap a token with no transition when it would run past the right edge.

### Performance

- Measuring ASCII text in monospaced fonts allocates fewer objects.
- State diagrams and traces reuse the automaton's index of outgoing edges.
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
