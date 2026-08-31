%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int tempCount = 0;
int labelCount = 100;

char* newTemp()
{
    char *temp = (char*)malloc(20);

    sprintf(temp, "t%d", ++tempCount);

    return temp;
}

int newLabel()
{
    return labelCount++;
}

void emitBinary(char *result,
                char *left,
                char *op,
                char *right)
{
    printf("%s = %s %s %s\n",
           result,
           left,
           op,
           right);
}

void emitUnary(char *result,
               char *op,
               char *operand)
{
    printf("%s = %s%s\n",
           result,
           op,
           operand);
}

void emitAssign(char *left,
                char *right)
{
    printf("%s = %s\n",
           left,
           right);
}

typedef struct
{
    char *place;

} BoolResult;

int yylex();

void yyerror(const char *s);

%}

%union
{
    char *str;
}

%token <str> ID

%token ASSIGN
%token EQUAL
%token NEWLINE

%token OR
%token AND

%token LT
%token LE
%token GT
%token GE
%token EQ
%token NE

%type <str> expr
%type <str> term
%type <str> factor
%type <str> unary

%type <str> bool_expr
%type <str> bool_term
%type <str> bool_factor
%type <str> relation

%left OR
%left AND

%left LT LE GT GE EQ NE

%left '+' '-'
%left '*' '/'

%right UMINUS


%%

program
    :
      statements
    ;

statements
    :
      statements statement
    |
      statement
    ;

statement
    :
      ID ASSIGN expr NEWLINE
      {
          emitAssign($1, $3);

          printf("\n");
      }

    |
      ID EQUAL expr NEWLINE
      {
          emitAssign($1, $3);

          printf("\n");
      }

    |
      ID ASSIGN bool_expr NEWLINE
      {
          emitAssign($1, $3);

          printf("\n");
      }

    |
      ID EQUAL bool_expr NEWLINE
      {
          emitAssign($1, $3);

          printf("\n");
      }

    |
      NEWLINE
    ;

expr
    :
      expr '+' term
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "+",
              $3
          );

          $$ = t;
      }

    |
      expr '-' term
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "-",
              $3
          );

          $$ = t;
      }

    |
      term
      {
          $$ = $1;
      }
    ;

term
    :
      term '*' factor
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "*",
              $3
          );

          $$ = t;
      }

    |
      term '/' factor
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "/",
              $3
          );

          $$ = t;
      }

    |
      factor
      {
          $$ = $1;
      }
    ;

factor
    :
      ID
      {
          $$ = $1;
      }

    |
      '(' expr ')'
      {
          $$ = $2;
      }

    |
      unary
      {
          $$ = $1;
      }
    ;

unary
    :
      '-' factor %prec UMINUS
      {
          char *t = newTemp();

          emitUnary(
              t,
              "-",
              $2
          );

          $$ = t;
      }
    ;

bool_expr
    :
      bool_expr OR bool_term
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "or",
              $3
          );

          $$ = t;
      }

    |
      bool_term
      {
          $$ = $1;
      }
    ;

bool_term
    :
      bool_term AND bool_factor
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "and",
              $3
          );

          $$ = t;
      }

    |
      bool_factor
      {
          $$ = $1;
      }
    ;

bool_factor
    :
      relation
      {
          $$ = $1;
      }

    |
      '(' bool_expr ')'
      {
          $$ = $2;
      }
    ;

relation
    :
      expr LT expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "<",
              $3
          );

          $$ = t;
      }

    |
      expr LE expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "<=",
              $3
          );

          $$ = t;
      }

    |
      expr GT expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              ">",
              $3
          );

          $$ = t;
      }

    |
      expr GE expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              ">=",
              $3
          );

          $$ = t;
      }

    |
      expr EQ expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "==",
              $3
          );

          $$ = t;
      }

    |
      expr NE expr
      {
          char *t = newTemp();

          emitBinary(
              t,
              $1,
              "!=",
              $3
          );

          $$ = t;
      }
    ;

%%

void yyerror(const char *s)
{
    fprintf(stderr,
            "Error: %s\n",
            s);
}

int main()
{
    printf("Enter statements:\n");

    yyparse();

    return 0;
}