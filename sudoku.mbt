// Sudoku solver adapted from the MoonBit documentation example.

///|
fn square_to_int(s : String) -> Int32 {
  if s is ['A'..<='I' as a, '1'..<='9' as b, ..] {
    let row = a.to_int() - 'A'.to_int()
    let col = b.to_int() - '1'.to_int()
    row * 9 + col
  } else {
    abort("Grid_to_int(): \\{s} is not a valid square")
  }
}

///|
test {
  inspect(square_to_int("A1"), content="0")
  inspect(square_to_int("A7"), content="6")
  inspect(square_to_int("I9"), content="80")
}

///|
priv struct Grid[T](FixedArray[T])

///|
fn[T] Grid::new(value : T) -> Grid[T] {
  FixedArray::make(81, value)
}

///|
fn[T] Grid::copy(self : Grid[T]) -> Grid[T] {
  let result = FixedArray::make(81, self.0[0])
  let mut i = 0
  while i < 81 {
    result[i] = self.0[i]
    i += 1
  }
  Grid(result)
}

///|
#alias("_[_]")
fn[T] Grid::at(self : Grid[T], square : String) -> T {
  self.0[square_to_int(square)]
}

///|
#alias("_[_]=_")
fn[T] Grid::set(self : Grid[T], square : String, value : T) -> Unit {
  self.0[square_to_int(square)] = value
}

///|
fn[T] Grid::contains(self : Grid[T], predicate : (T) -> Bool) -> Bool {
  for value in self.0 {
    if predicate(value) {
      return true
    }
  }
  false
}

///|
let rows = "ABCDEFGHI"

///|
let cols = "123456789"

///|
type Squares = @immut/sorted_set.SortedSet[String]

///|
fn coordinate(row : Char, col : Char) -> String {
  String::from_array([row, col])
}

///|
fn make_squares() -> Squares {
  let result = []
  for row in rows {
    for col in cols {
      result.push(coordinate(row, col))
    }
  }
  @immut/sorted_set.SortedSet(result)
}

///|
let squares : Squares = make_squares()

///|
fn same_block(a : Char, b : Char) -> Bool {
  (a.to_int() - 'A'.to_int()) / 3 == (b.to_int() - 'A'.to_int()) / 3
}

///|
fn same_column_block(a : Char, b : Char) -> Bool {
  (a.to_int() - '1'.to_int()) / 3 == (b.to_int() - '1'.to_int()) / 3
}

///|
fn make_unit_squares(square : String) -> Squares {
  let chars = square.to_array()
  let row = chars[0]
  let col = chars[1]
  let result = []
  for candidate in squares {
    let candidate_chars = candidate.to_array()
    if candidate_chars[0] == row ||
      candidate_chars[1] == col ||
      (
        same_block(candidate_chars[0], row) &&
        same_column_block(candidate_chars[1], col)
      ) {
      result.push(candidate)
    }
  }
  @immut/sorted_set.SortedSet(result)
}

///|
fn make_units() -> Grid[Array[Squares]] {
  let empty : Array[Squares] = []
  let result = Grid::new(empty)
  for square in squares {
    let chars = square.to_array()
    let row = chars[0]
    let col = chars[1]
    let row_unit = []
    let column_unit = []
    let block_unit = []
    for candidate in squares {
      let candidate_chars = candidate.to_array()
      if candidate_chars[0] == row {
        row_unit.push(candidate)
      }
      if candidate_chars[1] == col {
        column_unit.push(candidate)
      }
      if same_block(candidate_chars[0], row) &&
        same_column_block(candidate_chars[1], col) {
        block_unit.push(candidate)
      }
    }
    result[square] = [
      @immut/sorted_set.SortedSet(row_unit),
      @immut/sorted_set.SortedSet(column_unit),
      @immut/sorted_set.SortedSet(block_unit),
    ]
  }
  result
}

///|
let units : Grid[Array[Squares]] = make_units()

///|
fn make_peers() -> Grid[Squares] {
  let empty : Squares = @immut/sorted_set.SortedSet([])
  let result = Grid::new(empty)
  for square in squares {
    result[square] = make_unit_squares(square).remove(square)
  }
  result
}

///|
let peers : Grid[Squares] = make_peers()

///|
fn eliminate(
  values : Grid[@immut/sorted_set.SortedSet[Char]],
  key : String,
  value : Char,
) -> Bool {
  if !values[key].contains(value) {
    return true
  }
  values[key] = values[key].remove(value)

  match values[key].length() {
    0 => return false
    1 => {
      let remaining = values[key].min()
      for peer in peers[key] {
        if !eliminate(values, peer, remaining) {
          return false
        }
      }
    }
    _ => ()
  }

  for unit in units[key] {
    let places = unit.filter(fn(square) { values[square].contains(value) })
    match places.length() {
      0 => return false
      1 => {
        let only_square = places.min()
        if !assign(values, only_square, value) {
          return false
        }
      }
      _ => ()
    }
  }
  true
}

///|
fn assign(
  values : Grid[@immut/sorted_set.SortedSet[Char]],
  key : String,
  value : Char,
) -> Bool {
  let other_values = values[key].remove(value)
  for other_value in other_values {
    if !eliminate(values, key, other_value) {
      return false
    }
  }
  true
}

///|
fn Grid::parse(s : String) -> Grid[@immut/sorted_set.SortedSet[Char]] {
  let digits = @immut/sorted_set.SortedSet(cols.to_array())
  let values = Grid::new(digits)
  let keys = squares.to_array()
  let mut index = 0
  for character in s {
    if character == '.' ||
      character == '0' ||
      (character >= '1' && character <= '9') {
      if index >= keys.length() {
        abort("A Sudoku grid must contain exactly 81 cells")
      }
      if character != '.' && character != '0' {
        if !assign(values, keys[index], character) {
          abort("The Sudoku grid contains a contradiction")
        }
      }
      index += 1
    }
  }
  if index != keys.length() {
    abort("A Sudoku grid must contain exactly 81 cells")
  }
  values
}

///|
fn Grid::format(self : Grid[@immut/sorted_set.SortedSet[Char]]) -> String {
  let builder = StringBuilder()
  for row in rows {
    for col in cols {
      let digits = self[coordinate(row, col)]
      if digits.length() == 1 {
        builder.write_char(digits.min())
      } else {
        builder.write_char('.')
      }
      if col == '3' || col == '6' {
        builder.write_string(" | ")
      } else if col != '9' {
        builder.write_char(' ')
      }
    }
    builder.write_char('\n')
    if row == 'C' || row == 'F' {
      builder.write_string("---------+---------+---------\n")
    }
  }
  builder.to_string()
}

///|
fn search(
  values : Grid[@immut/sorted_set.SortedSet[Char]],
) -> Grid[@immut/sorted_set.SortedSet[Char]]? {
  if !values.contains(fn(digits) { digits.length() > 1 }) {
    return Some(values)
  }

  let mut minimum_square = ""
  let mut minimum_length = 10
  for square in squares {
    let length = values[square].length()
    if length > 1 && length < minimum_length {
      minimum_length = length
      minimum_square = square
    }
  }

  for digit in values[minimum_square] {
    let next = values.copy()
    if assign(next, minimum_square, digit) {
      match search(next) {
        Some(solution) => return Some(solution)
        None => ()
      }
    }
  }
  None
}

///|
fn solve(grid : String) -> String {
  match search(Grid::parse(grid)) {
    Some(solution) => solution.format()
    None => "can't solve \\{grid}"
  }
}

///|
let grid1 =
  #|4 . .   . . .   8 . 5
  #|. 3 .   . . .   . . .
  #|. . .   7 . .   . . .
  #|
  #|. 2 .   . . .   . 6 .
  #|. . .   . 8 .   4 . .
  #|. . .   . 1 .   . . .
  #|
  #|. . .   6 . 3   . 7 .
  #|5 . .   2 . .   . . .
  #|1 . 4   . . .   . . .

///|
test {
  inspect(
    solve(grid1),
    content=(
      #|4 1 7 | 3 6 9 | 8 2 5
      #|6 3 2 | 1 5 8 | 9 4 7
      #|9 5 8 | 7 2 4 | 3 1 6
      #|---------+---------+---------
      #|8 2 5 | 4 3 7 | 1 6 9
      #|7 9 1 | 5 8 6 | 4 3 2
      #|3 4 6 | 9 1 2 | 7 5 8
      #|---------+---------+---------
      #|2 8 9 | 6 4 3 | 5 7 1
      #|5 7 3 | 2 9 1 | 6 8 4
      #|1 6 4 | 8 7 5 | 2 9 3
      #|
    ),
  )
}
