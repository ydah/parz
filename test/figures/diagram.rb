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
figure("number-dfa", title: "A DFA for integers and decimals") { diagram number }
figure("number-now", title: "After reading 3.") { diagram number, read: "3.", rest: "14" }

article = automaton do
  state :draft, start: true
  state :review
  state :published, accept: true
  edge :draft, :review, on: "submit"
  edge :review, :draft, on: "send back"
  edge :review, :published, on: "approve"
end
figure("article-states", title: "States of an article") { diagram article }

order = automaton do
  state :draft, start: true
  state :review, label: "in review"
  state :approved
  state :live, accept: true
  edge :draft, :review, on: "submit"
  edge :review, :draft, on: "send back"
  edge :review, :approved, on: "approve"
  edge :approved, :live, on: "publish"
  edge :live, :draft, on: "withdraw"
end
figure("withdraw-states", title: "An article that can be withdrawn") { diagram order }

abb = automaton do
  state :A, start: true
  state :B
  state :C
  state :D, accept: true
  edge :A, :B, on: "a"
  edge :A, :A, on: "b"
  edge :B, :B, on: "a"
  edge :B, :C, on: "b"
  edge :C, :B, on: "a"
  edge :C, :D, on: "b"
  edge :D, :B, on: "a"
  edge :D, :A, on: "b"
end
figure("abb-dfa", title: "A DFA for (a|b)*abb") { diagram abb }

comment = automaton do
  state :S, start: true
  state :slash, label: "/"
  state :line, label: "//"
  state :block, label: "/*"
  state :star, label: "*"
  state :F, accept: true
  edge :S, :slash, on: "/"
  edge :slash, :line, on: "/"
  edge :slash, :block, on: "*"
  edge :line, :line, on: :else
  edge :line, :F, on: "\n"
  edge :block, :block, on: :else
  edge :block, :star, on: "*"
  edge :star, :star, on: "*"
  edge :star, :F, on: "/"
  edge :star, :block, on: :else
end
figure("comment-dfa", title: "A DFA for comments") { diagram comment }

nfa = automaton do
  state :"0", start: true
  state :"1"
  state :"2"
  state :"3"
  state :"4"
  state :"5", accept: true
  edge :"0", :"1", on: :eps
  edge :"0", :"3", on: :eps
  edge :"1", :"2", on: "a"
  edge :"3", :"4", on: "b"
  edge :"2", :"5", on: :eps
  edge :"4", :"5", on: :eps
  edge :"5", :"0", on: :eps
end
figure("epsilon-nfa", title: "An NFA for (a|b)+") { diagram nfa }
figure("epsilon-now", title: "Every state the NFA can be in after a") { diagram nfa, read: "a", rest: "b" }

tcp = automaton do
  state :closed, label: "CLOSED", start: true
  state :listen, label: "LISTEN"
  state :syn_sent, label: "SYN_SENT"
  state :syn_rcvd, label: "SYN_RCVD"
  state :established, label: "ESTABLISHED"
  state :fin_wait1, label: "FIN_WAIT_1"
  state :fin_wait2, label: "FIN_WAIT_2"
  state :closing, label: "CLOSING"
  state :time_wait, label: "TIME_WAIT"
  state :close_wait, label: "CLOSE_WAIT"
  state :last_ack, label: "LAST_ACK"
  edge :closed, :listen, on: "listen"
  edge :closed, :syn_sent, on: "connect"
  edge :listen, :syn_rcvd, on: "SYN"
  edge :listen, :syn_sent, on: "send"
  edge :syn_sent, :syn_rcvd, on: "SYN"
  edge :syn_sent, :established, on: "SYN+ACK"
  edge :syn_rcvd, :established, on: "ACK"
  edge :syn_rcvd, :fin_wait1, on: "close"
  edge :established, :fin_wait1, on: "close"
  edge :established, :close_wait, on: "FIN"
  edge :fin_wait1, :fin_wait2, on: "ACK"
  edge :fin_wait1, :closing, on: "FIN"
  edge :fin_wait2, :time_wait, on: "FIN"
  edge :closing, :time_wait, on: "ACK"
  edge :time_wait, :closed, on: "timeout"
  edge :close_wait, :last_ack, on: "close"
  edge :last_ack, :closed, on: "ACK"
end
figure("tcp-states", title: "TCP connection states") { diagram tcp }
