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

figure("number-table", title: "Transition table") { transitions number }
figure("number-table-now", title: "The cell used next") { transitions number, read: "3.", rest: "14" }
figure("number-trace", title: "Reading 3.14") { trace number, "3.14" }
figure("number-rejected", title: "Input that ends too early") { trace number, "3." }
figure("number-stuck", title: "Input with no transition") { trace number, "3.x4" }
figure("number-long", title: "A trace that wraps") { trace number, "3.14159265" }

nfa = automaton do
  state :a, start: true
  state :b
  state :c, accept: true
  edge :a, :a, on: ["x", "y"]
  edge :a, :b, on: "x"
  edge :b, :c, on: "y"
  edge :b, :a, on: :eps
end
figure("nfa-table", title: "Transition table of an NFA") { transitions nfa }
figure("nfa-trace", title: "Reading xy with an NFA") { trace nfa, "xy" }
