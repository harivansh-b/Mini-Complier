%{
/* yacc places %union in y.tab.h, so these types must be visible here too. */
typedef struct {
    char *place;
    int constant;
    long value;
} Expr;

typedef struct {
    char *first;
    char *second;
} Flow;
#include "y.tab.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int line_no = 1;
void remember_token(const char *text, const char *kind, int line);

static char *copy_lexeme(const char *text)
{
    char *copy = malloc(strlen(text) + 1);

    if (copy != NULL)
        strcpy(copy, text);

    return copy;
}
%}

%option noyywrap

%%

[ \t\r]+                         ;
\n                               { line_no++; }
"#"[^\n]*                       ;
"//"[^\n]*                      ;
"/*"([^*]|\*+[^*/])*"*/"        ;

"int" {
    remember_token(yytext, "keyword", line_no);
    return INT;
}

"main" {
    remember_token(yytext, "keyword", line_no);
    return MAIN;
}

"if" {
    remember_token(yytext, "keyword", line_no);
    return IF;
}

"else" {
    remember_token(yytext, "keyword", line_no);
    return ELSE;
}

"while" {
    remember_token(yytext, "keyword", line_no);
    return WHILE;
}

"return" {
    remember_token(yytext, "keyword", line_no);
    return RETURN;
}

"printf" {
    remember_token(yytext, "keyword", line_no);
    return PRINTF;
}

"=="|"!="|"<="|">="|"&&"|"||"  {
                                      remember_token(yytext, "operator", line_no);
                                      yylval.text = copy_lexeme(yytext);
                                      return RELOP;
                                  }
"<"|">"                          {
                                      remember_token(yytext, "operator", line_no);
                                      yylval.text = copy_lexeme(yytext);
                                      return RELOP;
                                  }
"="                                {
                                      remember_token(yytext, "operator", line_no);
                                      return '=';
                                  }
"+"|"-"|"*"|"/"|"%"              {
                                      remember_token(yytext, "operator", line_no);
                                      return yytext[0];
                                  }

"("|")"|"{"|"}"|","|";" {
    remember_token(yytext, "special", line_no);
    return yytext[0];
}

\"([^\"\\]|\\.)*\"              {
                                      remember_token(yytext, "string", line_no);
                                      yylval.text = copy_lexeme(yytext + 1);
                                      yylval.text[strlen(yylval.text) - 1] = '\0';
                                      return STRING;
                                  }
[0-9]+                            {
                                      remember_token(yytext, "number", line_no);
                                      yylval.text = copy_lexeme(yytext);
                                      return NUMBER;
                                  }
[a-zA-Z_][a-zA-Z0-9_]*            {
                                      remember_token(yytext, "identifier", line_no);
                                      yylval.text = copy_lexeme(yytext);
                                      return ID;
                                  }

.
{
    fprintf(stderr, "Lexical error at line %d: %s\n", line_no, yytext);
}

%%
