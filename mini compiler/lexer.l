%option noyywrap
%{
typedef struct { char *place; } Expr;
typedef struct { char *false_label; char *end_label; } Flow;

#include "y.tab.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static char *copy(const char *s){
    char *p = malloc(strlen(s) + 1);
    strcpy(p , s);
    return p;
}

static int show(int token , const char *kind){
    printf("%-14s %-14s\n" , kind , yytext);
    return token;
}
%}

%%

"int"|"char"|"float"|"double"|"long"|"real" {
    yylval.text = copy(yytext);
    return show(TYPE , "TYPE");
}

"if" return show(IF , "CONDITIONAL");
"else" return show(ELSE , "CONDITIONAL");
"for" return show(FOR , "LOOP");
"while" return show(WHILE , "LOOP");
"**" return show(POWER , "OPERATOR");
"++" return show(INC , "OPERATOR");
"--" return show(DEC , "OPERATOR");
"==" return show(EQ , "OPERATOR");
"!=" return show(NE , "OPERATOR");
">=" return show(GE , "OPERATOR");
"<=" return show(LE , "OPERATOR");
"&&" return show(AND , "OPERATOR");
"||" return show(OR , "OPERATOR");

[+\-*/%=<>!] return show(yytext[0] , "OPERATOR");

([0-9]+\.[0-9]*|\.[0-9]+)([eE][+-]?[0-9]+)?|[0-9]+[eE][+-]?[0-9]+ {
    yylval.text = copy(yytext);
    return show(REAL_NUMBER , "REAL_NUMBER");
}

[0-9]+ {
    yylval.text = copy(yytext);
    return show(NUMBER , "NUMBER");
}

[a-zA-Z_][a-zA-Z0-9_]* {
    yylval.text = copy(yytext);
    return show(ID , "IDENTIFIER");
}

[(){}\[\],;.] return show(yytext[0] , "DELIMITER");

\'([^\'\\]|\\.)\' {
    yylval.text = copy(yytext);
    return show(CHAR_LITERAL , "CHAR_LITERAL");
}

\n ;
[ \t\r] ;
"//"[^\n]* ;
. return show(UNKNOWN , "UNKNOWN");

%%