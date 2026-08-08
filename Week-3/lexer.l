%{
#include "y.tab.h"
#include <stdio.h>
#include <stdlib.h>
%}

%%

"int"           { return INT; }
"if"            { return IF; }
"else"          { return ELSE; }
"while"         { return WHILE; }

[0-9]+          { yylval.num = atoi(yytext); return NUMBER; }

[a-zA-Z_][a-zA-Z0-9_]*    { return ID; }

"=="|"<="|">="|"!="|"<"|">"   { return RELOP; }

"+"             { return '+'; }
"-"             { return '-'; }
"*"             { return '*'; }
"/"             { return '/'; }
"="             { return '='; }
";"             { return ';'; }
","             { return ','; }
"("             { return '('; }
")"             { return ')'; }
"{"             { return '{'; }
"}"             { return '}'; }

[ \t\n]+        ;

.               { return yytext[0]; }

%%

int yywrap()
{
    return 1;
}