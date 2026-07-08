#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

#define MAX_SYMBOLS 100

typedef struct
{
    char name[50];
    char type[20];
    int bytes;
    int address;
    char value[50];
} Symbol;

Symbol table[MAX_SYMBOLS];
int symbolCount = 0;
int nextAddress = 1000;

char *keywords[] = {
    "auto","break","case","char","const","continue","default","do","double",
    "else","enum","extern","float","for","goto","if","int","long","register",
    "return","short","signed","sizeof","static","struct","switch","typedef",
    "union","unsigned","void","volatile","while"
};

int keywordCount = sizeof(keywords)/sizeof(keywords[0]);

int isKeyword(char *str)
{
    for(int i=0;i<keywordCount;i++)
        if(strcmp(str,keywords[i])==0)
            return 1;
    return 0;
}

char *functions[]={"printf","scanf","getch","clrscr"};

int isFunction(char *str)
{
    for(int i=0;i<4;i++)
        if(strcmp(str,functions[i])==0)
            return 1;
    return 0;
}

int exists(char *name)
{
    for(int i=0;i<symbolCount;i++)
        if(strcmp(table[i].name,name)==0)
            return i;
    return -1;
}

void insertSymbol(char *name,char *type,char *value)
{
    if(exists(name)!=-1)
        return;

    strcpy(table[symbolCount].name,name);
    strcpy(table[symbolCount].type,type);

    if(strcmp(type,"char")==0)
        table[symbolCount].bytes=1;
    else
        table[symbolCount].bytes=2;

    table[symbolCount].address=nextAddress;
    nextAddress+=table[symbolCount].bytes;

    strcpy(table[symbolCount].value,value);

    symbolCount++;
}

int main()
{
    FILE *fp=fopen("input.c","r");

    if(fp==NULL)
    {
        printf("Cannot open input file\n");
        return 0;
    }

    char ch;
    char token[100];
    char currentType[20]="";
    char lastIdentifier[50]="";

    while((ch=fgetc(fp))!=EOF)
    {
        if(isspace(ch))
            continue;

        if(ch=='#')
        {
            printf("# - Preprocessor Directive\n");
            while((ch=fgetc(fp))!='\n' && ch!=EOF);
        }

        else if(isalpha(ch)||ch=='_')
        {
            int i=0;
            token[i++]=ch;

            while((ch=fgetc(fp)),isalnum(ch)||ch=='_')
                token[i++]=ch;

            token[i]='\0';
            ungetc(ch,fp);

            if(isKeyword(token))
            {
                printf("%s -> Keyword\n",token);
                strcpy(currentType,token);
            }
            else if(isFunction(token))
            {
                printf("%s -> Function Call\n",token);
            }
            else
            {
                printf("%s -> Identifier\n",token);
                strcpy(lastIdentifier,token);
            }
        }

        else if(isdigit(ch))
        {
            int i=0;
            int isFloat=0;

            token[i++]=ch;

            while((ch=fgetc(fp)),isdigit(ch)||ch=='.')
            {
                if(ch=='.')
                    isFloat=1;
                token[i++]=ch;
            }

            token[i]='\0';
            ungetc(ch,fp);

            if(isFloat)
                printf("%s -> Double Constant\n",token);
            else
            {
                printf("%s -> Integer Constant\n",token);

                if(strlen(lastIdentifier)>0)
                {
                    insertSymbol(lastIdentifier,currentType,token);
                    lastIdentifier[0]='\0';
                }
            }
        }

        else if(ch=='"')
        {
            int i=0;

            while((ch=fgetc(fp))!='"' && ch!=EOF && ch!='\n')
                token[i++]=ch;

            if(ch!='"')
                printf("Error: Unterminated String\n");
            else
            {
                token[i]='\0';
                printf("\"%s\" -> String Constant\n",token);
            }
        }

        else if(ch=='/')
        {
            char next=fgetc(fp);

            if(next=='/')
            {
                printf("// -> Single Line Comment\n");
                while((ch=fgetc(fp))!='\n'&&ch!=EOF);
            }
            else if(next=='*')
            {
                printf("/* */ -> Multi Line Comment\n");

                int found=0;
                char prev=' ';

                while((ch=fgetc(fp))!=EOF)
                {
                    if(prev=='*'&&ch=='/')
                    {
                        found=1;
                        break;
                    }
                    prev=ch;
                }

                if(!found)
                    printf("Error: Unterminated Comment\n");
            }
            else if(next=='=')
                printf("/= -> Arithmetic Assignment Operator\n");
            else
            {
                printf("/ -> Arithmetic Operator\n");
                ungetc(next,fp);
            }
        }

        else
        {
            char next=fgetc(fp);

            if((ch=='+'&&next=='+')||(ch=='-'&&next=='-'))
                printf("%c%c -> Unary Operator\n",ch,next);

            else if((ch=='+'||ch=='-'||ch=='*'||ch=='%'||ch=='/')&&next=='=')
                printf("%c= -> Arithmetic Assignment Operator\n",ch);

            else if((ch=='='&&next=='=')||(ch=='!'&&next=='=')||
                    (ch=='<'&&next=='=')||(ch=='>'&&next=='='))
                printf("%c%c -> Relational Operator\n",ch,next);

            else if((ch=='&'&&next=='&')||(ch=='|'&&next=='|'))
                printf("%c%c -> Logical Operator\n",ch,next);

            else if((ch=='<'&&next=='<')||(ch=='>'&&next=='>'))
                printf("%c%c -> Bitwise Operator\n",ch,next);

            else
            {
                ungetc(next,fp);

                switch(ch)
                {
                    case '+':
                    case '-':
                    case '*':
                    case '%':
                        printf("%c -> Arithmetic Operator\n",ch);
                        break;

                    case '=':
                        printf("= -> Assignment Operator\n");
                        break;

                    case '<':
                    case '>':
                        printf("%c -> Relational Operator\n",ch);
                        break;

                    case '&':
                    case '|':
                    case '^':
                    case '!':
                        printf("%c -> Logical/Bitwise Operator\n",ch);
                        break;

                    case ';':
                    case ',':
                    case '(':
                    case ')':
                    case '{':
                    case '}':
                    case '[':
                    case ']':
                    case '.':
                        printf("%c -> Special Character\n",ch);
                        break;
                }
            }
        }
    }

    fclose(fp);

    printf("\n\nSYMBOL TABLE\n");
    printf("---------------------------------------------------------------\n");
    printf("%-10s %-10s %-10s %-10s %-10s\n",
           "Name","Type","Bytes","Address","Value");
    printf("---------------------------------------------------------------\n");

    for(int i=0;i<symbolCount;i++)
    {
        printf("%-10s %-10s %-10d %-10d %-10s\n",
               table[i].name,
               table[i].type,
               table[i].bytes,
               table[i].address,
               table[i].value);
    }

    return 0;
}