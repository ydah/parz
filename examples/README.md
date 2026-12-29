# Examples

Each file holds the DSL for the figures below it. Build one with `parz build examples/lexer.rb`.

## Binary search

The file is Ruby, so a program can work out the steps. Here the search itself does. See [`binary_search.rb`](binary_search.rb).

![Searching for 11](images/search-steps.svg)

## Data structures

A stack, a queue, a linked list, and a binary search tree, with what changes highlighted. See [`data_structures.rb`](data_structures.rb).

![Pushing 2](images/stack-push.svg)

![One item leaves and one enters](images/queue-ends.svg)

![Removing B](images/list-unlink.svg)

![After inserting 14](images/bst-insert.svg)

## Lexer

One automaton for integers and decimals. Compare several inputs, then trace one of them. See [`lexer.rb`](lexer.rb).

![A DFA for integers and decimals](images/lexer-dfa.svg)

![The transition table of the DFA](images/lexer-table.svg)

![After reading 3.](images/lexer-now.svg)

![Which inputs are numbers?](images/lexer-runs.svg)

![Reading 3.14](images/lexer-trace.svg)

![3. is not a number](images/lexer-rejected.svg)

## LL(1) parse table

FIRST and FOLLOW sets, and the table built from them. See [`ll1.rb`](ll1.rb).

![FIRST and FOLLOW sets](images/ll1-sets.svg)

![The cell for E' and +](images/ll1-table.svg)

## NFA and DFA

The same language as an NFA with ε-transitions and as a DFA. In the NFA, every state it can be in is highlighted. See [`nfa.rb`](nfa.rb).

![The states the NFA can be in after a](images/nfa-now.svg)

![Reading ab with the NFA](images/nfa-trace.svg)

![A DFA for a*b+](images/nfa-dfa.svg)

## Syntax trees from Prism

Any tree of arrays can be drawn. This one comes from Prism, the parser that Ruby uses. See [`prism.rb`](prism.rb).

![The syntax tree of x = 1 + 2 * 3](images/prism-ast.svg)

## Recursive descent

The input, the current line, and the call stack at each step. Parts keep their places from one step to the next. See [`recursive_descent.rb`](recursive_descent.rb).

![Reading 1 + 2 with recursive descent](images/descent-steps.svg)

![The syntax tree expr returns](images/descent-ast.svg)

## Shift-reduce parsing

Only the actions are written. The stack, the remaining input, and the syntax tree follow from them. See [`shift_reduce.rb`](shift_reduce.rb).

![Parsing 1 + 2 * 3 with shift and reduce](images/lr-trace.svg)

![The parse tree of 1 + 2 * 3](images/lr-tree.svg)

![The multiplication reduces before the addition](images/lr-product.svg)

![Conflicts of an ambiguous grammar](images/lr-conflict.svg)

## State machine

The input of an automaton can be events instead of characters. An event with no transition is an error. See [`state_machine.rb`](state_machine.rb).

![States of an order](images/order-states.svg)

![An order that arrives](images/order-trace.svg)

![A shipped order cannot be cancelled](images/order-stuck.svg)

