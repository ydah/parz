# Files, steps, and highlights

A DSL file is a Ruby file. It can hold any number of figures, and you can use variables, loops, and libraries to work out what to draw. parz runs the file, so build only files you trust.

There is no way to set a color, a size, or a position. The same file always gives the same image.

## figure

`figure(id, title:) { ... }`

One `figure` becomes one image. `id` is the file name and can contain only `a-z`, `0-9`, and hyphens. It must be unique among the files you build together. `title` becomes the alternative text of the image.

```ruby
figure "read-let", title: "After reading let" do
  tape read: "let", rest: " x"
end
```

A figure can hold several parts. They get labels, and small parts sit side by side.

```ruby
figure "input-and-stack", title: "The input and the stack" do
  tape read: "1", rest: "+2"
  stack ["E"]
  tree %w[E 1]
end
```

Every part takes `label:` to replace the label.

```ruby
figure("named-stack", title: "A stack with a name") { stack %w[main expr], label: "Call stack" }
```

## step

`step(title) { ... }`

Steps show moments one below the other. Parts of the same kind keep their places from one step to the next. When a figure has steps, every part goes inside one.

```ruby
figure "push", title: "Pushing 2" do
  step("Before") { stack ["E", "+"] }
  step("After") { stack ["E", "+", added("2")] }
end
```

To show how an automaton or a shift-reduce parse goes on, use `trace` instead. It already draws every moment.

## Highlights

Wrap an item in one of these commands to highlight it. They work in every part that takes items.

| Command | Meaning |
| --- | --- |
| `current(item)` | Being looked at |
| `done(item)` | Already processed |
| `added(item)` | New |
| `removed(item)` | Going away |
| `error(item)` | Wrong |

```ruby
figure "highlights", title: "The five highlights" do
  tape [current("current"), done("done"), added("added"), removed("removed"), error("error")]
end
```

New, removed, and wrong items also get a sign, so the figure works without color.

## Items

A string gives one cell per character, and an array gives one cell per element. An element is a string, a symbol, or a number. Write `[kind, text]` for a token, and its kind appears with it.

```ruby
figure("items", title: "Characters and tokens") do
  tape "a b"
  tape [[:NUM, "20"], "*", [:NUM, "3"]], label: "Tokens"
end
```

A space on its own is drawn as `␣`, and control characters such as a line break are drawn as `\n`.
