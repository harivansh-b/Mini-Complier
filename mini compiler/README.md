# Mini Compiler

This directory contains the working mini compiler assembled from the compiler-design assignments. The implementation is based on the code previously stored in `modals`; the older `Mini Compiler` snapshot is preserved under `archive/Mini Compiler`.

## Architecture

The compiler follows a staged pipeline:

```text
C source input
      |
      v
Lexical analysis (lexer.l)
      |
      v
Tokens and line tracking
      |
      v
Syntax analysis (parser.y)
      |
      +--> symbol table
      |
      v
Three-address code
      |
      v
Intermediate-code optimization
      |
      v
Target assembly / compiler output
```

`lexer.l` recognizes keywords, identifiers, constants, operators, strings, comments, and delimiters. `parser.y` validates the grammar, maintains semantic values, builds symbol information, and emits intermediate and target-code output. The generated `lex.yy.c`, `y.tab.c`, and `y.tab.h` files are retained with the source implementation for reproducibility.

## Main files

- `input.c` and `input1.c` — sample source programs
- `lexer.l` — lexical rules
- `parser.y` — grammar and compiler actions
- `minic` — compiled executable retained from the working implementation

## Architecture reference

The same detailed component boundaries and data flow are documented in [`architecture.md`](architecture.md).
