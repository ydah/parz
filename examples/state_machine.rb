# State machine
#
# The input of an automaton can be events instead of characters. An event with no transition is an error.

order = automaton do
  state :received, start: true
  state :shipped
  state :delivered, accept: true
  state :cancelled, accept: true

  edge :received, :shipped, on: "ship"
  edge :received, :cancelled, on: "cancel"
  edge :shipped, :delivered, on: "deliver"
end

figure("order-states", title: "States of an order") { diagram order }
figure("order-trace", title: "An order that arrives") { trace order, %w[ship deliver] }
figure("order-stuck", title: "A shipped order cannot be cancelled") { trace order, %w[ship cancel] }
