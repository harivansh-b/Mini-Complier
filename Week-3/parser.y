%{
#include<stdio.h>
#include<stdlib.h>

void yyerror(const char *);
int yylex();
%}

%union{
    int num;
}

%token INT IF ELSE WHILE
%token ID NUMBER RELOP

%%

program
        : stmts
        ;

stmts
        : stmts stmt
        |
        ;

stmt
        : declaration
        | assignment
        | if_stmt
        | while_stmt
        ;

declaration
        : INT idlist ';'
        ;

idlist
        : ID
        | idlist ',' ID
        ;

assignment
        : ID '=' expr ';'
        ;

expr
        : expr '+' term
        | expr '-' term
        | term
        ;

term
        : term '*' factor
        | term '/' factor
        | factor
        ;

factor
        : ID
        | NUMBER
        | '(' expr ')'
        ;

condition
        : expr RELOP expr
        ;

if_stmt
        : IF '(' condition ')' block
        | IF '(' condition ')' block ELSE block
        ;

while_stmt
        : WHILE '(' condition ')' block
        ;

block
        : '{' stmts '}'
        | stmt
        ;

%%

void yyerror(const char *s)
{
    printf("Syntax Error\n");
}

int main()
{
    if(yyparse()==0)
        printf("Syntactically correct\n");

    return 0;
}