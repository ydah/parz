# Binary search
#
# The file is Ruby, so a program can work out the steps. Here the search itself does.

items = [2, 3, 5, 7, 11, 13, 17]
target = 11
moments = []
lo = 0
hi = items.size - 1
while lo <= hi
  mid = (lo + hi) / 2
  moments << { lo:, mid:, hi: }
  break if items[mid] == target

  items[mid] < target ? lo = mid + 1 : hi = mid - 1
end

figure "search-steps", title: "Searching for #{target}" do
  moments.each do |pointers|
    range = pointers[:lo]..pointers[:hi]
    cells = items.each_with_index.map do |item, i|
      next done(item) unless range.cover?(i)

      i == pointers[:mid] ? current(item) : item
    end
    step("Compare #{items[pointers[:mid]]} with #{target}") { array cells, pointers: }
  end
end
