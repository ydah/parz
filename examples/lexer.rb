# Lexer
#
# One automaton for integers and decimals. Compare several inputs, then trace one of them.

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

figure("lexer-dfa", title: "A DFA for integers and decimals") { diagram number }
figure("lexer-table", title: "The transition table of the DFA") { transitions number }
figure("lexer-now", title: "After reading 3.") { diagram number, read: "3.", rest: "14" }
figure("lexer-runs", title: "Which inputs are numbers?") { runs number, ["", "42", "3.14", "3.", "3x"] }
figure("lexer-trace", title: "Reading 3.14") { trace number, "3.14" }
figure("lexer-rejected", title: "3. is not a number") { trace number, "3." }
