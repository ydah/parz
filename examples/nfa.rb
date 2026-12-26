# NFA and DFA
#
# The same language as an NFA with ε-transitions and as a DFA. In the NFA, every state it can be in is highlighted.

nfa = automaton do
  state :"0", start: true
  state :"1"
  state :"2"
  state :"3"
  state :"4", accept: true

  edge :"0", :"1", on: :eps
  edge :"1", :"1", on: "a"
  edge :"1", :"2", on: :eps
  edge :"2", :"3", on: "b"
  edge :"3", :"4", on: :eps
  edge :"3", :"2", on: :eps
end

dfa = automaton do
  state :A, start: true
  state :B, accept: true

  edge :A, :A, on: "a"
  edge :A, :B, on: "b"
  edge :B, :B, on: "b"
end

figure("nfa-now", title: "The states the NFA can be in after a") { diagram nfa, read: "a", rest: "b" }
figure("nfa-trace", title: "Reading ab with the NFA") { trace nfa, "ab" }
figure("nfa-dfa", title: "A DFA for a*b+") { diagram dfa }
