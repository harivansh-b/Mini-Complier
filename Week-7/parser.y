%{
#include <ctype.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_ITEMS 1024
#define MAX_TEXT  128

typedef struct {
    char *place;
    int constant;
    long value;
} Expr;

typedef struct {
    char *first;
    char *second;
} Flow;

typedef struct {
    char text[MAX_TEXT];
    char kind[20];
    int line;
} SavedToken;

typedef struct {
    char name[32];
    char type[16];
    char value[32];
    int bytes;
    int address;
} Symbol;

static SavedToken saved[MAX_ITEMS];
static int saved_count;
static Symbol symbols[128];
static int symbol_count;
static int next_address = 1000;
static char tac[MAX_ITEMS][MAX_TEXT];
static int tac_count;
static int temp_count;
static int label_count = 1;
static int syntax_errors;

extern FILE *yyin;
extern int yylineno;
int yylex(void);

void yyerror(const char *s)
{
    fprintf(stderr, "Syntax error: %s\n", s);
    syntax_errors++;
}

void remember_token(const char *text, const char *kind, int line) {
    if (saved_count >= MAX_ITEMS) return;
    snprintf(saved[saved_count].text, MAX_TEXT, "%s", text);
    snprintf(saved[saved_count].kind, 20, "%s", kind);
    saved[saved_count++].line = line;
}

static char *dupstr(const char *s)
{
    char *p = malloc(strlen(s) + 1);
    if (p) strcpy(p, s);
    return p;
}

static char *temp(void)
{
    char b[32];
    sprintf(b, "t%d", ++temp_count);
    return dupstr(b);
}

static char *label(void)
{
    char b[32];
    sprintf(b, "L%d", label_count++);
    return dupstr(b);
}

static void emit(const char *fmt, ...)
{
    va_list ap;
    if (tac_count >= MAX_ITEMS) return;
    va_start(ap, fmt);
    vsnprintf(tac[tac_count++], MAX_TEXT, fmt, ap);
    va_end(ap);
}

static int lookup(const char *n)
{
    for (int i = 0; i < symbol_count; i++)
        if (!strcmp(symbols[i].name, n)) return i;
    return -1;
}
static void declare_symbol(const char *n, const char *v)
{
    int i = lookup(n);

    if (i < 0 && symbol_count < 128) {
        i = symbol_count++;
        snprintf(symbols[i].name, 32, "%s", n);
        strcpy(symbols[i].type, "int");
        symbols[i].bytes = 4;
        symbols[i].address = next_address;
        next_address += 4;
        strcpy(symbols[i].value, v ? v : "-");
    } else if (i >= 0 && v && strcmp(v, "-")) {
        snprintf(symbols[i].value, 32, "%s", v);
    }
}

static Expr make_expr(const char *p, int c, long v)
{
    Expr e = { dupstr(p), c, v };
    return e;
}

static Expr binary(Expr a, const char *op, Expr b)
{
    char *t = temp();
    Expr r;

    emit("%s = %s %s %s", t, a.place, op, b.place);
    r = make_expr(t, 0, 0);

    if (a.constant && b.constant) {
        r.constant = 1;
        if (!strcmp(op, "+"))
            r.value = a.value + b.value;
        else if (!strcmp(op, "-"))
            r.value = a.value - b.value;
        else if (!strcmp(op, "*"))
            r.value = a.value * b.value;
        else if (!strcmp(op, "/") && b.value)
            r.value = a.value / b.value;
        else
            r.constant = 0;
    }

    free(a.place);
    free(b.place);
    return r;
}

static void assignment(const char *n, Expr e)
{
    emit("%s = %s", n, e.place);

    if (e.constant) {
        char b[32];
        sprintf(b, "%ld", e.value);
        declare_symbol(n, b);
    } else {
        declare_symbol(n, "-");
    }

    free(e.place);
}

static int is_number(const char *s)
{
    if (!s || !*s) return 0;
    if (*s == '-') s++;
    if (!*s) return 0;

    while (*s) {
        if (!isdigit((unsigned char) *s++)) return 0;
    }
    return 1;
}

static void optimize(void)
{
    for (int i = 0; i < tac_count; i++) {
        char l[32], a[32], op[8], b[32];

        if (sscanf(tac[i], "%31s = %31s %7s %31s", l, a, op, b) == 4) {
            if (is_number(a) && is_number(b)) {
                long x = atol(a), y = atol(b), z = 0;
                int ok = 1;

                if (!strcmp(op, "+")) z = x + y;
                else if (!strcmp(op, "-")) z = x - y;
                else if (!strcmp(op, "*")) z = x * y;
                else if (!strcmp(op, "/") && y) z = x / y;
                else ok = 0;

                if (ok) snprintf(tac[i], MAX_TEXT, "%s = %ld", l, z);
            } else if ((!strcmp(op, "+") || !strcmp(op, "-")) && !strcmp(b, "0")) {
                snprintf(tac[i], MAX_TEXT, "%s = %s", l, a);
            } else if ((!strcmp(op, "*") || !strcmp(op, "/")) && !strcmp(b, "1")) {
                snprintf(tac[i], MAX_TEXT, "%s = %s", l, a);
            }
        }
    }
}

static int reg_count;
static char reg_names[128][32];

static const char *reg(const char *s)
{
    static char r[16];

    for (int i = 0; i < reg_count; i++) {
        if (!strcmp(reg_names[i], s)) {
            sprintf(r, "R%d", i);
            return r;
        }
    }

    if (reg_count < 128)
        strcpy(reg_names[reg_count++], s);

    sprintf(r, "R%d", reg_count - 1);
    return r;
}

static void operand(const char *s)
{
    if (is_number(s))
        printf("#%s", s);
    else
        printf("%s", reg(s));
}

static void assembly(void)
{
    for (int i = 0; i < tac_count; i++) {
        char l[32], a[32], op[8], b[32];

        if (tac[i][0] == 'L' && strchr(tac[i], ':')) {
            puts(tac[i]);
            continue;
        }

        if (sscanf(tac[i], "%31s = %31s %7s %31s", l, a, op, b) == 4) {
            const char *m;

            if (!strcmp(op, "+")) m = "ADD";
            else if (!strcmp(op, "-")) m = "SUB";
            else if (!strcmp(op, "*")) m = "MUL";
            else if (!strcmp(op, "/")) m = "DIV";
            else m = "CMP";

            printf("MOV %s,", reg(l));
            operand(a);
            printf("\n%s %s,", m, reg(l));
            operand(b);
            puts("");
        } else if (sscanf(tac[i], "%31s = %31s", l, a) == 2) {
            printf("MOV %s,", reg(l));
            operand(a);
            puts("");
        } else if (!strncmp(tac[i], "goto ", 5)) {
            printf("JMP %s\n", tac[i] + 5);
        } else if (!strncmp(tac[i], "return ", 7)) {
            printf("RET ");
            operand(tac[i] + 7);
            puts("");
        } else if (!strncmp(tac[i], "print ", 6)) {
            printf("PRINT %s\n", tac[i] + 6);
        } else if (!strncmp(tac[i], "if ", 3)) {
            printf("; %s\n", tac[i]);
        }
    }
}
%}

%union { char *text; Expr expr; Flow flow; }
%token INT MAIN IF ELSE WHILE RETURN PRINTF
%token <text> ID NUMBER STRING RELOP
%type <expr> expr term factor condition
%type <flow> if_start while_start
%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE
%left '+' '-'
%left '*' '/' '%'
%right UMINUS

%%
program:
    function
    ;

function:
    INT MAIN '(' ')' block
    ;

block:
    '{' statements '}'
    ;

statements:
    /* empty */
    | statements statement
    ;

statement:
    simple_statement
    | if_start statement %prec LOWER_THAN_ELSE
      {
          emit("%s:", $1.first);
          free($1.first);
          free($1.second);
      }
    | if_start statement ELSE statement
      {
          emit("%s:", $1.first);
          emit("%s:", $1.second);
          free($1.first);
          free($1.second);
      }
    | while_start statement
      {
          emit("goto %s", $1.first);
          emit("%s:", $1.second);
          free($1.first);
          free($1.second);
      }
    ;

simple_statement:
    ';'
    | declaration ';'
    | ID '=' expr ';'
      {
          assignment($1, $3);
          free($1);
      }
    | PRINTF '(' STRING ')' ';'
      {
          emit("print \"%s\"", $3);
          free($3);
      }
    | RETURN expr ';'
      {
          emit("return %s", $2.place);
          free($2.place);
      }
    | block
    ;

if_start:
    IF '(' condition ')'
      {
          $$ = (Flow) { label(), label() };
          emit("if %s == 0 goto %s", $3.place, $$.first);
          free($3.place);
      }
    ;

while_start:
    WHILE '(' condition ')'
      {
          $$ = (Flow) { label(), label() };
          emit("%s:", $$.first);
          emit("if %s == 0 goto %s", $3.place, $$.second);
          free($3.place);
      }
    ;

declaration:
    INT ID
      {
          declare_symbol($2, "-");
          free($2);
      }
    | INT ID '=' expr
      {
          assignment($2, $4);
          free($2);
      }
    | declaration ',' ID
      {
          declare_symbol($3, "-");
          free($3);
      }
    | declaration ',' ID '=' expr
      {
          assignment($3, $5);
          free($3);
      }
    ;

condition:
    expr RELOP expr
      {
          $$ = binary($1, $2, $3);
          free($2);
      }
    | expr
      {
          $$ = $1;
      }
    ;

expr:
    expr '+' term { $$ = binary($1, "+", $3); }
    | expr '-' term { $$ = binary($1, "-", $3); }
    | term { $$ = $1; }
    ;

term:
    term '*' factor { $$ = binary($1, "*", $3); }
    | term '/' factor { $$ = binary($1, "/", $3); }
    | term '%' factor { $$ = binary($1, "%", $3); }
    | factor { $$ = $1; }
    ;

factor:
    ID
      {
          $$ = make_expr($1, 0, 0);
          free($1);
      }
    | NUMBER
      {
          $$ = make_expr($1, 1, atol($1));
          free($1);
      }
    | '(' expr ')' { $$ = $2; }
    | '-' factor %prec UMINUS
      {
          char *t = temp();
          emit("%s = -%s", t, $2.place);
          $$ = make_expr(t, 0, 0);
          free($2.place);
      }
    ;
%%

int main(int argc, char **argv) {
    FILE *f = argc > 1 ? fopen(argv[1], "r") : stdin;

    if (!f) {
        perror(argv[1]);
        return 1;
    }

    yyin = f;
    yyparse();

    if (f != stdin)
        fclose(f);

    puts("================ PHASE 1: TOKEN STREAM ================");
    for (int i = 0; i < saved_count; i++) {
        printf("%-16s : %-16s (line %d)\n",
               saved[i].text, saved[i].kind, saved[i].line);
    }

    puts("\n================ SYMBOL TABLE ================");
    puts("Name             Type       Bytes    Address    Value");
    for (int i = 0; i < symbol_count; i++) {
        printf("%-16s %-10s %-8d %-10d %-10s\n",
               symbols[i].name, symbols[i].type, symbols[i].bytes,
               symbols[i].address, symbols[i].value);
    }

    puts("\n================ PHASE 2: THREE ADDRESS CODE ================");
    for (int i = 0; i < tac_count; i++)
        puts(tac[i]);

    optimize();
    puts("\n================ PHASE 3: OPTIMIZED TAC ================");
    for (int i = 0; i < tac_count; i++)
        puts(tac[i]);

    puts("\n================ PHASE 4: TARGET ASSEMBLY ================");
    assembly();

    return syntax_errors != 0;
}
