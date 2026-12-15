# Mini String Compiler

A small C-like language for string manipulation, implemented with **Flex** and **Bison**. The compiler lexes, parses, and directly interprets a typed language with variables, string operations, control flow, and I/O.

~1.7k lines of hand-written lexer + parser/interpreter code.

## The Language

Statically typed with three types — `string`, `int`, `bool`:

```c
string text = "Hello World";
println(text);

string greeting = concat("Hello", " World");
println(substring("Hello World", 0, 5));   // "Hello"
println(reverse("world"));                  // "dlrow"
println(replace("Hello World", "World", "Universe"));

int n = length("Hello World");
if (n > 5) { println("Long!"); } else { println("Short!"); }

while (n > 0) { println(n); n = n - 1; }
for (int i = 0; i < 3; i = i + 1) { println(i); }
```

### Built-in operations

- **String operations**: `concat`, `substring`, `length`, `reverse`, `replace`, `charAt`, `indexOf`
- **Pattern manipulation**: `rotate`, `shuffle`
- **String analysis**: `palindrome`, `countVowels`, `countConsonants`, `countVC`
- **Case conversion**: `toUpper`, `toLower`, `capitalize`, `toUpperFirst`, `swapCase`
- **Control flow**: `if`/`else`, `while`, `for`
- **I/O**: `print`, `println`, `input`

Type `help;` in interactive mode for the full reference.

## Build

Requires `gcc`, `flex`, and `bison`.

<details><summary>Install prerequisites</summary>

macOS:
```bash
xcode-select --install
brew install flex bison
```
Linux (Ubuntu/Debian):
```bash
sudo apt-get install build-essential flex bison
```
</details>

```bash
make            # bison -> flex -> gcc
./compiler test.txt   # run the sample program
./compiler            # interactive REPL (help; for commands, Ctrl+D to exit)
make clean
```

Manual build, if you prefer:

```bash
bison -d -o y.tab.c parser.y
flex -o lex.yy.c lexer.l
gcc -Wall -std=c99 -o compiler lex.yy.c y.tab.c
```

## Architecture

- **Lexer** (`lexer.l`) — Flex specification producing typed tokens (`STRING_TYPE`, `IDENTIFIER`, `INT_LITERAL`, `STRING_LITERAL`, operators, keywords), with line/column tracking and lexical error reporting.
- **Parser** (`parser.y`) — Bison LALR grammar with a typed `%union` (`string` / `int` / `bool` expression categories) and semantic actions that interpret the program directly — no separate codegen pass.
- **Interpreter runtime** — C functions implementing every built-in string operation (`str_concat`, `str_substring`, `str_reverse`, `str_palindrome`, …), an execution-condition stack (`push_exec` / `should_execute`) that drives `if`/`while`/`for` control flow, and an **exec-stack-based symbol table** (`MAX_VARS` typed variables: name, type, and `ival`/`sval`/`bval` slots).
- **Diagnostics** — lexer and parser errors are reported with line/column; the parser counts errors and continues where possible.

## Example

`test.txt` exercises every feature: declarations, all string operations, case conversion, pattern manipulation, and control flow. Run it with `make test`.
