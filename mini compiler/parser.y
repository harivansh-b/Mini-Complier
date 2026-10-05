%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

int yylex(void);
void yyerror(const char *s){
    printf("Syntax error : %s\n" , s);
}

typedef struct { char *p; } Expr;
typedef struct { char *start , *end; } Flow;
typedef struct { char op[8] , a[32] , b[32] , r[32]; } Quad;

Quad q[300];
int n = 0 , t = 0 , l = 0 , saving = 0;
char *step[20];
int ns = 0;

char *dup(const char *s){
    char *p = malloc(strlen(s) + 1);
    strcpy(p , s);
    return p;
}

char *temp(void){
    char s[20];
    sprintf(s , "t%d" , ++t);
    return dup(s);
}

char *label(void){
    char s[20];
    sprintf(s , "L%d" , ++l);
    return dup(s);
}

void put(const char *op , const char *a , const char *b , const char *r){
    if(saving){
        char s[100];
        sprintf(s , "%s|%s|%s|%s" , op , a , b , r);
        step[ns++] = dup(s);
        return;
    }
    strcpy(q[n].op , op);
    strcpy(q[n].a , a);
    strcpy(q[n].b , b);
    strcpy(q[n].r , r);
    n++;
}

void add_step(void){
    int i;
    char op[8] , a[32] , b[32] , r[32];
    for(int i = 0;i < ns;i++){
        sscanf(step[i] , "%7[^|]|%31[^|]|%31[^|]|%31[^|]" , op , a , b , r);
        saving = 0;
        put(op , a , b , r);
        free(step[i]);    
    }
    ns = 0;
}

Expr E(const char *p){
    Expr e;
    e.p = dup(p);
    return e;
}

Expr bin(Expr x , const char *op , Expr y){
    char *z = temp();
    put(op , x.p , y.p , z);
    return E(z);
}

void print_tac(void){
    for(int i = 0; i < n; i++){
        const char *op = q[i].op;
        if(!strcmp(op , "LABEL"))
            printf("%s :\n" , q[i].r);
        else if(!strcmp(op , "GOTO"))
            printf("goto %s\n" , q[i].r);
        else if(!strcmp(op , "IF0"))
            printf("ifFalse %s goto %s\n" , q[i].a , q[i].r);
        else if(!strcmp(op , "DECL"))  
            printf("declare %s\n" , q[i].r);
        else if(!strcmp(op , "MOV"))
            printf("%s = %s\n" , q[i].r , q[i].a);
        else if(!strcmp(op , "NEG"))
            printf("%s = - %s\n" , q[i].r , q[i].a);
        else if(!strcmp(op , "NOT"))
            printf("%s = ! %s\n" , q[i].r , q[i].a);            
        else
            printf("%s = %s %s %s\n" , q[i].r , q[i].a , q[i].op  , q[i].b);
    }
}

void target_code(void){
    for(int i = 0; i < n; i++){
        const char *op = q[i].op;
        if(!strcmp(op , "LABEL"))
            printf("%s :\n" , q[i].r);
        else if(!strcmp(op , "GOTO"))
            printf("JMP %s\n" , q[i].r);
        else if(!strcmp(op , "IF0"))
            printf("CMP %s , 0\nJE %s\n", q[i].a , q[i].r);
        else if(!strcmp(op , "DECL"))  
            printf("; reserve %s\n" , q[i].r);
        else if (!strcmp(q[i].op,"MOV")) 
            printf("MOV %s, %s\n",q[i].r,q[i].a);
        else if(!strcmp(op , "SHL"))
            printf("SHL %s , %s , %s\n" , q[i].r , q[i].a , q[i].b);
        else if(!strcmp(op , "NEG"))
            printf("NEG %s , %s\n" , q[i].r , q[i].a);
        else if(!strcmp(op , "NOT"))
            printf("NOT %s , %s\n" , q[i].r , q[i].a);
        else if(!strcmp(op , "<") || !strcmp(op , ">") || !strcmp(op , "<=") || !strcmp(op , ">=") || !strcmp(op , "==") || !strcmp(op , "!="))
            printf("CMP %s , %s\nSET%s %s\n" , q[i].a , q[i].b , q[i].op , q[i].r);
        else{
            if(!strcmp(op , "+")) op = "ADD";
            else if(!strcmp(op , "-")) op = "SUB";
            else if(!strcmp(op , "*")) op = "MUL";
            else if(!strcmp(op , "/")) op = "DIV";
            else if(!strcmp(op , "%")) op = "MOD"; 
            else if(!strcmp(op , "**")) op = "POW";
            else if(!strcmp(op , "&&")) op = "AND";
            else if(!strcmp(op , "||")) op = "OR";
            printf("%s %s , %s , %s\n",op , q[i].r , q[i].a, q[i].b);
        }
    }
}

int number(const char*s){
    char *end;
    if(!s[0]) return 0;
    strtod(s , &end);
    return *end == '\0';
}

int power_two(const char *s , int *shift){
    int n = atoi(s) , k = 0;
    if(n <= 0) return 0;
    while(n > 1 && n % 2 == 0){
        n /= 2;
        k++;
    }
    if(n != 1) return 0;
    *shift = k;
    return 1;
}

void optimize_local(){
    int shift;
    for(int i = 0;i < n;i++){
        double x , y , z;
        const char *op = q[i].op;

        if(number(q[i].a) && number(q[i].b) && (
            !strcmp(op , "+") || !strcmp(op , "-") || !strcmp(op , "*") || !strcmp(op , "/") || !strcmp(op , "**")) 
        ){
            x = strtod(q[i].a , 0);
            y = strtod(q[i].b , 0);
            if(!strcmp(op , "+")) z = x + y;
            else if(!strcmp(op , "-")) z = x - y;
            else if(!strcmp(op , "*")) z = x * y;
            else if(!strcmp(op , "**")) z = pow(x , y);
            else if(y != 0) z = x / y;
            else continue;
            sprintf(q[i].a , "%.10g" , z);
            q[i].b[0] = '\0';
            strcpy(q[i].op , "MOV");
        }

        else if((!strcmp(op , "+") || !strcmp(op , "-")) && !strcmp(q[i].b , "0")){
            q[i].b[0] = '\0';
            strcpy(q[i].op , "MOV");
        }

        else if((!strcmp(op , "*") || !strcmp(op , "/")) && !strcmp(q[i].b , "1")){
            q[i].b[0] = '\0';
            strcpy(q[i].op , "MOV");
        }

        else if(!strcmp(op , "*") && !strcmp(q[i].b , "0")){
            strcpy(q[i].a , "0");
            q[i].b[0] = '\0';
            strcpy(q[i].op , "MOV");
        }

        else if(!strcmp(op , "*") && power_two(q[i].b , &shift)){
            sprintf(q[i].b , "%d" , shift);
            strcpy(q[i].op , "SHL");
        }

        else if(!strcmp(op , "/") && power_two(q[i].b , &shift)){
            sprintf(q[i].b , "%d" , shift);
            strcpy(q[i].op , "SHR");
        }

        else if (!strcmp(op, "**") && number(q[i].b)) {
            int p = atoi(q[i].b);

            if (p == 2) {
                strcpy(q[i].op, "*");
                strcpy(q[i].b, q[i].a);
            }
            else if (p == 3 && n < 299) {
                char base[32], result[32];
                int j;

                strcpy(base, q[i].a);
                strcpy(result, q[i].r);

                /* Make space for one extra instruction */
                for (j = n; j > i; j--) {
                    q[j + 1] = q[j];
                }
                n++;

                char *z = temp();

                strcpy(q[i].op, "*");
                strcpy(q[i].a, base);
                strcpy(q[i].b, base);
                strcpy(q[i].r, z);

                strcpy(q[i + 1].op, "*");
                strcpy(q[i + 1].a, z);
                strcpy(q[i + 1].b, base);
                strcpy(q[i + 1].r, result);
            }
            if(power_two(q[i].b , &shift)){
                char base[32] , result[32];
                int j;
                strcpy(base , q[i].a);
                strcpy(result , q[i].r);
                for(j = n - 1;j > i;j--) q[j + shift - 1] = q[j];
                n += shift - 1;
                char *z = temp();
                strcpy(q[i].op , "*");
                strcpy(q[i].a , base);
                strcpy(q[i].b , base);
                strcpy(q[i].r , z);
                for(int k = 1; k < shift - 1;k++){    
                    char *z1 = temp();
                    strcpy(q[i + k].op , "*");
                    strcpy(q[i + k].a , z);
                    strcpy(q[i + k].b , z);
                    strcpy(q[i + k].r , z1);
                    z = z1;
                }
                strcpy(q[i + shift - 1].op , "*");
                strcpy(q[i + shift - 1].a , z);
                strcpy(q[i + shift - 1].b , z);
                strcpy(q[i + shift - 1].r , result);
            }
        }
    }   
}

void propagate_constants(void){
    for(int i = 0;i < n;i++){
        if(!strcmp(q[i].op , "MOV") && number(q[i].a) && q[i].r[0] == 't'){
            for(int j = i + 1;j < n;j++){
                if(!strcmp(q[j].a , q[i].r)) strcpy(q[j].a , q[i].a);
                if(!strcmp(q[j].b , q[i].r)) strcpy(q[j].b , q[i].a);
            }
        }
    }
}

int writes(int i , const char *name){
    return !strcmp(q[i].r , name) && strcmp(q[i].op , "LABEL") && strcmp(q[i].op , "GOTO") && strcmp(q[i].op , "IF0");
}

void code_motion(void){
    int i , j , k , m , back , shift , safe;
    for(i = 0; i < n;i++){
        if(!strcmp(q[i].op , "LABEL")){
            for(j = i + 1 ; j < n && strcmp(q[j].op , "IF0"); j++);
            if(j == n) continue;
            back = -1;
            for(k = j + 1; k < n;k++){
                if(!strcmp(q[k].op , "GOTO") && !strcmp(q[k].r , q[i].r)){
                    back = k;
                    break;
                }
            }
            if(back < 0) continue;
            for(k = j + 1;k < back;k++){
                if (strcmp(q[k].op,"+") && strcmp(q[k].op,"-") && strcmp(q[k].op,"*") && strcmp(q[k].op,"/") && strcmp(q[k].op,"SHL") && strcmp(q[k].op , "SHR")) continue;
                safe = 1;
                for(m = j + 1; m < back; m++){
                    if(writes(m , q[k].a) || writes(m , q[k].b)) safe = 0; break;
                }
                if(!safe) continue;
                Quad candidate = q[k];  
                for(shift = k; shift > i;shift--) q[shift] = q[shift - 1];
                q[i] = candidate;
                return;
            }
        }
    }
}

void optimize(void){
    optimize_local();
    propagate_constants();
    optimize_local();
    code_motion();
}
%}

%union { char *text; Expr expr; Flow flow; }

%token <text> TYPE ID NUMBER REAL_NUMBER CHAR_LITERAL
%token IF ELSE FOR WHILE POWER INC DEC EQ NE GE LE AND OR UNKNOWN

%type <expr> expression
%type <flow> if_start while_start for_start for_prefix

%right '='
%left OR
%left AND
%left EQ NE
%left '<' '>' LE GE
%left '+' '-'
%left '*' '/' '%'
%right POWER
%right '!' UMINUS

%nonassoc IFX
%nonassoc ELSE

%%

program : statements {
    printf("\n [YACC] Syntax analysis completed successfully\n");
    printf("\n--- ORIGINAL THREE-ADDRESS CODE ---\n");
    print_tac();
    optimize();
    printf("\n--- OPTIMIZED THREE-ADDRESS CODE ---\n");
    print_tac();
    printf("\n--- TARGET CODE ---\n");
    target_code();
} ;

statements : /* empty */ | statements statement ;

statement : ';'
    | TYPE ID ';' { put("DECL" , "" , "" , $2); }
    | TYPE ID '=' expression ';' 
        { put("DECL" , "" , "" , $2); put("MOV" , $4.p , "" , $2); }
    | ID '=' expression ';' { put("MOV" , $3.p , "" , $1); }
    | ID INC ';' { put("ADD" , $1 , "1" , $1); }
    | ID DEC ';' { put("SUB" , $1 , "1" , $1); }
    | '{' statements '}'
    | if_start statement %prec IFX { put("LABEL" , "" , "" , $1.end); }
    | if_start statement ELSE { $<flow>$=$1; put("GOTO" , "" , "" , $1.end); put("LABEL" , "" ,"" , $1.start); } statement { put("LABEL" , "" , "" , $<flow>4.end); }
    | while_start statement { put("GOTO" , "" , "" , $1.start); put("LABEL" , "" , "" , $1.end);}
    | for_start statement { add_step(); put("GOTO" , "" , "" , $1.start); put("LABEL" , "" , "" , $1.end);}
    ;

if_start : IF '(' expression ')' { $$.start = label(); $$.end = label(); put("IF0" , $3.p , "" , $$.start);} ;

while_start : WHILE { $<flow>$.start = label(); $<flow>$.end = label(); put("LABEL" , "" ,"" , $<flow>$.start);} '(' expression ')' {put("IF0" , $4.p , "" , $<flow>2.end); $$ = $<flow>2;} ;

for_prefix : FOR '(' ID '=' expression ';' {
    put("MOV" , $5.p , "" , $3);
    $$.start = label(); $$.end = label();
    put("LABEL" , "" , "" ,$$.start);
};
for_start : for_prefix expression ';' { put("IF0" , $2.p , "" , $1.end); saving = 1; } for_step ')' { saving = 0; $$ = $1; } ;
for_step : ID '=' expression { put("MOV" , $3.p , "" , $1); }
    | ID INC  { put("ADD" , $1 , "1" , $1); }
    | ID DEC  { put("SUB" , $1 , "1" , $1); }
    ;

expression
    : ID {$$ = E($1);}
    | NUMBER {$$ = E($1);}
    | REAL_NUMBER {$$ = E($1);}
    | CHAR_LITERAL {$$ = E($1);}
    | '(' expression ')' { $$=$2; }
    | '-' expression %prec UMINUS { char *z = temp(); put("NEG" , $2.p , "" , z); $$=E(z); }
    | '!' expression %prec UMINUS { char *z = temp(); put("NOT" , $2.p , "" , z); $$=E(z); }
    | expression '+' expression {$$ = bin($1 , "+" , $3);}
    | expression '-' expression {$$ = bin($1 , "-" , $3);}
    | expression '*' expression {$$ = bin($1 , "*" , $3);}
    | expression '/' expression {$$ = bin($1 , "/" , $3);}
    | expression '%' expression {$$ = bin($1 , "%" , $3);}
    | expression POWER expression {$$ = bin($1 , "**" , $3);}
    | expression '<' expression {$$ = bin($1 , "<" , $3);}
    | expression '>' expression {$$ = bin($1 , ">" , $3);}
    | expression LE expression {$$ = bin($1 , "<=" , $3);}
    | expression GE expression {$$ = bin($1 , ">=" , $3);}
    | expression NE expression {$$ = bin($1 , "!=" , $3);}
    | expression EQ expression {$$ = bin($1 , "==" , $3);}
    | expression AND expression {$$ = bin($1 , "&&" , $3);}
    | expression OR expression {$$ = bin($1 , "||" , $3);}
    ;

%%

int main(){
    printf("TOKEN          LEXEME\n");
    yyparse();
    return 0;
}