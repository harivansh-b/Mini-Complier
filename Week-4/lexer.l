%{
#include "y.tab.h"
#include <string.h>
#include <stdlib.h>
%}

%%

[ \t\r]+                    ;

\n                          return NEWLINE;

":="                        return ASSIGN;
"="                         return EQUAL;

"or"                        return OR;
"and"                       return AND;

"<="                        return LE;
">="                        return GE;
"=="                        return EQ;
"!="                        return NE;
"<"                         return LT;
">"                         return GT;

"+"                         return '+';
"-"                         return '-';
"*"                         return '*';
"/"                         return '/';

"("                         return '(';
")"                         return ')';

[a-zA-Z_][a-zA-Z0-9_]*      {
                                yylval.str = strdup(yytext);
                                return ID;
                            }

[0-9]+                      {
                                yylval.str = strdup(yytext);
                                return ID;
                            }

.                           {
                                printf("Unknown character: %s\n", yytext);
                            }

%%

int yywrap()
{
    return 1;
}