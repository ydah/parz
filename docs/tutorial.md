# Make a figure

With Ruby 3.4 or later, install parz from RubyGems.

```sh
gem install parz
```

Save this file as `figures/lexer.rb`. It defines an automaton once and draws it twice.

```ruby
number = automaton do
  state :q0, start: true
  state :int, accept: true

  edge :q0, :int, on: "0".."9"
  edge :int, :int, on: "0".."9"
end

figure("integer-dfa", title: "A DFA for integers") { diagram number }
figure("integer-trace", title: "Reading 42") { trace number, "42" }
```

## Check the file

```sh
parz check figures/lexer.rb
```

`check` reports mistakes in the file and places that are hard to read, such as text that overlaps. Each report has a line number and a fix.

```text
figures/lexer.rb:5: state :imt is not declared
  Fix: did you mean :int?
```

## Build the images

```sh
parz build figures/lexer.rb
```

This writes `images/integer-dfa.svg` and `images/integer-trace.svg`, and prints the Markdown to paste into your article.

```markdown
![A DFA for integers](images/integer-dfa.svg)
![Reading 42](images/integer-trace.svg)
```

To write PNG files too, install `rsvg-convert` and add `--png`. See [`parz build`](cli.md#parz-build).

## Choose a command

| What you want to show | Command |
| --- | --- |
| How far the input has been read | [`tape`](parts.md#tape) |
| How states change | [`diagram`](automata.md#diagram) |
| Which state each input leads to | [`transitions`](automata.md#transitions) |
| How an automaton reads one input | [`trace`](automata.md#trace) |
| How shifts and reduces went | [`shift_reduce`](parsing.md) with `trace` |
| A parse tree, syntax tree, or binary tree | [`tree`](parts.md#tree) |
| A stack, queue, array, or linked list | [`stack`](parts.md#stack), [`queue`](parts.md#queue), [`array`](parts.md#array), [`list`](parts.md#list) |
| A parse table, FIRST sets, or another table | [`table`](parts.md#table) |
| What each part of some code does | [`code`](parts.md#code) |
| Several parts changing together | [`step`](files.md#step) |
