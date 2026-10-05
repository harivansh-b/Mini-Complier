# Mini Compiler Architecture

## Pipeline

```text
Input C program
    -> lexer.l / generated lex.yy.c
    -> token stream with line information
    -> parser.y / generated y.tab.c
    -> syntax validation and semantic actions
    -> symbol table and three-address code
    -> optimization stage
    -> target-code generation
    -> assembly-style output
```

## Components

1. **Input** — `input.c` and `input1.c` provide sample C-like programs.
2. **Lexical analysis** — `lexer.l` removes whitespace/comments and recognizes keywords, identifiers, literals, operators, strings, and punctuation.
3. **Parsing** — `parser.y` applies the grammar for declarations, expressions, control flow, `printf`, and `return` statements.
4. **Symbol table** — identifiers are recorded with their type, size, address, and current value.
5. **Intermediate representation** — expressions and control flow are lowered to temporary values, labels, and three-address instructions.
6. **Optimization** — redundant arithmetic and constant expressions can be simplified before code generation.
7. **Target generation** — intermediate instructions are mapped to register-like operands and assembly-style instructions.

## Data flow and artifacts

The lexer feeds tokens to the parser. Parser actions update the symbol table and emit intermediate instructions. The optimizer consumes that intermediate representation, and the target generator consumes the optimized form to produce the final output. `lex.yy.c`, `y.tab.c`, and `y.tab.h` are generated artifacts corresponding to the two source specifications.

## Architecture summary

The compiler is therefore organized as a linear front-end-to-back-end pipeline: source text → tokens → parse tree/semantic actions → symbol table and TAC → optimized TAC → target assembly. This architecture keeps each compiler phase explicit while allowing the assignment implementations to be inspected independently in the `Week-*` directories.
