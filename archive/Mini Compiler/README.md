# Test 6 — Target code generation

This phase uses the optimized TAC from `test/5` and translates it into
educational assembly-like target code.

Build and run:

```bash
cd "/mnt/i/7th SEM/Compiler Design/test/6"
rm -f y.tab.c y.tab.h lex.yy.c target
lex lexer.l
yacc -d parser.y
gcc y.tab.c lex.yy.c -o target -ll -lm
./target < sample.c
```

Target instructions include `MOV`, `ADD`, `MUL`, `SHL`, `CMP`, `SET`, `JE`, and
`JMP`.
