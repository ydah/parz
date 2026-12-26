# LL(1) parse table
#
# FIRST and FOLLOW sets, and the table built from them.

figure "ll1-sets", title: "FIRST and FOLLOW sets" do
  table do
    header "Symbol", "FIRST", "FOLLOW"
    row "E", "( NUM", "$ )"
    row "E'", "+ ε", "$ )"
    row "T", "( NUM", "+ $ )"
  end
end

figure "ll1-table", title: "The cell for E' and +" do
  table do
    header "", "NUM", current("+"), "(", ")", "$"
    row "E", "T E'", nil, "T E'", nil, nil
    row current("E'"), nil, current("+ T E'"), nil, "ε", "ε"
    row "T", "NUM", nil, "( E )", nil, nil
  end
end
