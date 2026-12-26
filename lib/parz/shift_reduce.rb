# frozen_string_literal: true

module Parz
  # The result of a shift-reduce parse, one Move per action.
  ShiftReduce = Data.define(:moves) do
    # The trees left on the stack.
    def roots = moves.last.stack
  end

  # pushed tells whether the action put a new item on top of the stack.
  Move = Data.define(:action, :stack, :rest, :pushed)
end
