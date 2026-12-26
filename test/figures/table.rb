figure "lr-table", title: "A conflict in a parse table" do
  table do
    header "State", "NUM", "+", "$"
    row "0", "s2", nil, nil
    row "4", nil, error("s3/r1"), "r1"
  end
end
