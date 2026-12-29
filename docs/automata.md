# Automata

`automaton` defines a DFA, an NFA, or a state machine. Keep the result in a variable, and pass it to [`diagram`](#diagram), [`transitions`](#transitions), [`trace`](#trace), or [`runs`](#runs). parz works out the current states and the transitions from the definition.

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
```

## state

`state(name, label: nil, start: false, accept: false)`

Declare every state before you connect it. Exactly one state has `start: true`. Any number can have `accept: true`. `label:` is the text to draw in place of the name.

## edge

`edge(from, to, on:, label: nil)`

`on:` is the input that takes the transition.

| `on:` | Matches |
| --- | --- |
| `"a"` | The item `a`. An item can be longer than one character. |
| `"0".."9"` | One character in the range |
| `/[a-z]/` | An item that matches the regular expression |
| `["+", "-"]` | Any of these |
| `:any` | Every item |
| `:else` | An item that no other edge of the state matches |
| `:eps` | Nothing. The transition takes no input. |

`label:` is the text to draw in place of `on:`. Edges between the same two states share one arrow.

## diagram

`diagram(definition, read: nil, rest: nil)`

```ruby
figure("diagram", title: "A DFA for integers and decimals") { diagram number }
```

With `read:` and `rest:`, the diagram shows the state after `read:` and the transition that the next item takes.

```ruby
figure("diagram-now", title: "After reading 3.") { diagram number, read: "3.", rest: "14" }
```

An NFA can be in several states at once. All of them are highlighted.

```ruby
nfa = automaton do
  state :a, start: true
  state :b
  state :c, accept: true
  edge :a, :a, on: "0".."1"
  edge :a, :b, on: "1"
  edge :b, :c, on: "0".."1"
end

figure("diagram-nfa", title: "After reading 01") { diagram nfa, read: "01", rest: "1" }
```

## transitions

`transitions(definition, read: nil, rest: nil)`

```ruby
figure("transitions", title: "The transition table") { transitions number }
figure("transitions-now", title: "The next transition") { transitions number, read: "3.", rest: "14" }
```

## trace

`trace(definition, input)`

Draws the states that the input goes through, and whether it is accepted. The trace stops at an item that has no transition.

```ruby
figure("trace", title: "Reading 3.14") { trace number, "3.14" }
figure("trace-rejected", title: "3. is not a number") { trace number, "3." }
figure("trace-stuck", title: "No transition on x") { trace number, "3x" }
```

## runs

`runs(definition, inputs, label: nil)`

Compares several inputs in one table. Pass a nonempty array of strings or event sequences. Each row starts at the start state and shows the last states reached, in declaration order. Use `""` for empty input.

```ruby
figure("number-runs", title: "Which inputs are numbers?") { runs number, ["", "42", "3.14", "3.", "3x"] }
```

The automaton accepts an input if it reads all of it and ends in at least one accepting state. It rejects `"3."` because it ends in `dot`. For `"3x"`, it stops in `int` and reports the first item with no transition, `"x"`.

## Events

When the input is not characters, write the name of each event as a string, and pass an array to `trace`.

```ruby
article = automaton do
  state :draft, start: true
  state :review, label: "in review"
  state :published, accept: true
  edge :draft, :review, on: "submit"
  edge :review, :draft, on: "send back"
  edge :review, :published, on: "approve"
end

figure("events", title: "States of an article") { diagram article }
figure("events-trace", title: "Approved at once") { trace article, %w[submit approve] }
figure("events-runs", title: "Which articles reach publication?") do
  runs article, [%w[submit approve], ["submit", "send back"], ["approve"]]
end
```
