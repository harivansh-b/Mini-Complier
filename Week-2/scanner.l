%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_SYMBOLS 1000
#define NAME_LEN    64

typedef struct {
    char name[NAME_LEN];
    char type[16];
    int  bytes;
    char value[NAME_LEN];
} Symbol;

Symbol symtab[MAX_SYMBOLS];
int    symcount = 0;

char current_type[16]  = "";
int  current_bytes     = 0;

int  expect_value = 0;

int  last_id_index = -1;

int  line_num = 1;
int  had_error = 0;

int lookup(const char *name) {
    for (int i = 0; i < symcount; i++)
        if (strcmp(symtab[i].name, name) == 0) return i;
    return -1;
}

int is_type_keyword(const char *kw) {
    static const char *types[] = {
        "char", "short", "int", "long", "float", "double",
        "unsigned", "signed", "struct", "union", "enum", "void", NULL
    };
    for (int i = 0; types[i]; i++)
        if (!strcmp(kw, types[i])) return 1;
    return 0;
}

void set_current_type(const char *type) {
    if (!is_type_keyword(type)) return;   

    strncpy(current_type, type, sizeof(current_type) - 1);
    current_type[sizeof(current_type) - 1] = '\0';

    if      (!strcmp(type, "char"))                    current_bytes = 1;
    else if (!strcmp(type, "short"))                   current_bytes = 2;
    else if (!strcmp(type, "int")   || !strcmp(type, "long") ||
             !strcmp(type, "float") || !strcmp(type, "unsigned") ||
             !strcmp(type, "signed"))                  current_bytes = 4;
    else if (!strcmp(type, "double"))                  current_bytes = 8;
    else                                                current_bytes = 0;
}

void insert_identifier(const char *name) {
    int idx = lookup(name);
    if (idx != -1) {                   
        last_id_index = idx;
        return;
    }
    if (symcount >= MAX_SYMBOLS) {
        fprintf(stderr, "Symbol table full, cannot insert '%s'\n", name);
        return;
    }
    strncpy(symtab[symcount].name, name, NAME_LEN - 1);
    strncpy(symtab[symcount].type,
            current_type[0] ? current_type : "identifier", 15);
    symtab[symcount].bytes = current_bytes;
    strcpy(symtab[symcount].value, "-");
    last_id_index = symcount;
    symcount++;
}

void set_last_value(const char *val) {
    if (last_id_index >= 0 && last_id_index < symcount)
        strncpy(symtab[last_id_index].value, val, NAME_LEN - 1);
}

void print_symtab(void) {
    printf("\n---------------------- SYMBOL TABLE ----------------------\n");
    printf("%-18s %-12s %-8s %-15s\n", "Name", "Type", "Bytes", "Value");
    printf("------------------------------------------------------------\n");
    for (int i = 0; i < symcount; i++)
        printf("%-18s %-12s %-8d %-15s\n",
               symtab[i].name, symtab[i].type,
               symtab[i].bytes, symtab[i].value);
    printf("------------------------------------------------------------\n");
}
%}

DIGIT       [0-9]
HEXDIGIT    [0-9a-fA-F]
LETTER      [a-zA-Z_]
ID          {LETTER}({LETTER}|{DIGIT})*
INT_DEC     {DIGIT}+
INT_HEX     0[xX]{HEXDIGIT}+
DOUBLE      {DIGIT}+\.{DIGIT}+
STRING      \"([^\"\n])*\"

%x COMMENT

%%

\n                      { line_num++; }
[ \t\r]+                { /* skip */ }

^[ \t]*#.*               { printf("%-20s : preprocessor directive\n", yytext); }

"//".*                  { /* single line comment: ignore */ }

"/*"                    { BEGIN(COMMENT); }
<COMMENT>"*/"           { BEGIN(INITIAL); }
<COMMENT>\n             { line_num++; }
<COMMENT>.              { /* consume comment body */ }
<COMMENT><<EOF>>        {
                            printf("Lexical Error at line %d: unterminated "
                                   "comment (reached end of file)\n", line_num);
                            had_error = 1;
                            yyterminate();
                         }

"auto"|"break"|"case"|"char"|"const"|"continue"|"default"|"do"|"double"|"else"|"enum"|"extern"|"float"|"for"|"goto"|"if"|"int"|"long"|"register"|"return"|"short"|"signed"|"sizeof"|"static"|"struct"|"switch"|"typedef"|"union"|"unsigned"|"void"|"volatile"|"while" {
                            printf("%-20s : keyword\n", yytext);
                            set_current_type(yytext);
                            expect_value = 0;
                         }

(printf|scanf|getch|clrscr)\([^()\n]*\) {
                            printf("%-20s : function call\n", yytext);
                            expect_value = 0;
                         }

{STRING}                {
                            printf("%-20s : string constant\n", yytext);
                            if (expect_value) { set_last_value(yytext); expect_value = 0; }
                         }
\"([^\"\n])*$            {
                            printf("Lexical Error at line %d: unterminated "
                                   "string constant\n", line_num);
                            had_error = 1;
                         }

{INT_HEX}                {
                            printf("%-20s : integer constant (hex)\n", yytext);
                            if (expect_value) { set_last_value(yytext); expect_value = 0; }
                         }
{DOUBLE}                 {
                            printf("%-20s : double constant\n", yytext);
                            if (expect_value) { set_last_value(yytext); expect_value = 0; }
                         }
{INT_DEC}                {
                            printf("%-20s : integer constant (decimal)\n", yytext);
                            if (expect_value) { set_last_value(yytext); expect_value = 0; }
                         }

{ID}                     {
                            printf("%-20s : identifier\n", yytext);
                            insert_identifier(yytext);
                            expect_value = 0;
                         }

"+="|"-="|"*="|"/="|"%=" {
                            printf("%-20s : arithmetic assignment operator\n", yytext);
                            expect_value = 1;
                         }

"<="|">="|"=="|"!="      {
                            printf("%-20s : relational operator\n", yytext);
                            expect_value = 0;
                         }
"<"|">"                  {
                            printf("%-20s : relational operator\n", yytext);
                            expect_value = 0;
                         }

"&&"|"||"|"!"            {
                            printf("%-20s : logical operator\n", yytext);
                            expect_value = 0;
                         }

"<<"|">>"                {
                            printf("%-20s : bitwise operator\n", yytext);
                            expect_value = 0;
                         }
"^"|"&"|"|"              {
                            printf("%-20s : bitwise operator\n", yytext);
                            expect_value = 0;
                         }

"++"|"--"                {
                            printf("%-20s : unary operator\n", yytext);
                            expect_value = 0;
                         }

"+"|"-"|"*"|"/"|"%"       {
                            printf("%-20s : arithmetic operator\n", yytext);
                            expect_value = 0;
                         }

"="                       {
                            printf("%-20s : assignment operator\n", yytext);
                            expect_value = 1;
                         }

";"                       {
                            printf("%-20s : special character\n", yytext);
                            /* end of a declaration statement: forget the
                               declared type context for what follows   */
                            current_type[0] = '\0';
                            current_bytes = 0;
                            expect_value = 0;
                         }
","|"."|"["|"]"|"("|")"|"{"|"}" {
                            printf("%-20s : special character\n", yytext);
                            expect_value = 0;
                         }
                         
.                         {
                            printf("Lexical Error at line %d: unrecognized "
                                   "character '%s'\n", line_num, yytext);
                            had_error = 1;
                         }

%%

int yywrap(void) { return 1; }

int main(int argc, char **argv) {
    if (argc > 1) {
        FILE *fp = fopen(argv[1], "r");
        if (!fp) {
            fprintf(stderr, "Could not open file '%s'\n", argv[1]);
            return 1;
        }
        yyin = fp;
    }

    printf("======================== TOKEN STREAM =======================\n");
    yylex();

    print_symtab();

    if (had_error)
        printf("\nScanning finished with lexical error(s) -- see messages above.\n");
    else
        printf("\nScanning finished successfully -- no lexical errors.\n");

    return 0;
}
