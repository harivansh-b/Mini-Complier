#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>

#define MAXLINES 64
#define MAXLEN   128

typedef struct {
    char raw[MAXLEN];       
    char lhs[32];           
    char op1[32], opr[8], op2[32];
    char opt[MAXLEN];       
    char note[80];          
    int alive;             
} Tac;

static Tac lines[MAXLINES];
static int nlines = 0;

static int is_number(const char *s)
{
    int i;
    if (*s == '\0') return 0;
    for (i = 0; s[i]; i++)
        if (!isdigit((unsigned char)s[i]))
            return 0;
    return 1;
}

static void squeeze(char *dst, const char *src)
{
    int n = 0;
    for (; *src; src++)
        if (!isspace((unsigned char)*src))
            dst[n++] = *src;
    dst[n] = '\0';
}

static int find_op(const char *rhs, char *opr)
{
    static const char *ops[] = { "**", "*", "/", "+", "-", NULL };
    int i;
    for (i = 0; ops[i]; i++) {
        const char *p = strchr(rhs, ops[i][0]);
        if (ops[i][1]) {
            p = strstr(rhs, "**");
            if (p) { strcpy(opr, "**"); return (int)(p - rhs); }
            continue;
        }
        if (p && ((i >= 1) || !p)) {
            opr[0] = ops[i][0]; opr[1] = '\0';
            return (int)(p - rhs);
        }
    }
    return -1;
}

int main(int argc, char *argv[])
{
    const char *fname = (argc > 1) ? argv[1] : "input.txt";
    FILE *fp = fopen(fname, "r");
    char buf[MAXLEN];
    int  i, j;

    if (!fp) { perror(fname); return 2; }

    while (fgets(buf, sizeof buf, fp)) {
        char sq[MAXLEN], *eq;
        if (nlines >= MAXLINES) break;
        sq[0]='\0'; squeeze(sq, buf);
        if (sq[0] == '\0') continue;
        eq = strchr(sq, '=');
        if (!eq) continue;
        *eq = '\0';
        strcpy(lines[nlines].raw, sq);
        strcat(lines[nlines].raw, "=");
        strcat(lines[nlines].raw, eq + 1);
        strcpy(lines[nlines].lhs, sq);
        strcpy(lines[nlines].opt, eq + 1);
        lines[nlines].alive = 1;
        nlines++;
    }
    fclose(fp);

    for (i = 0; i < nlines; i++) {
        char opr[8]; int p;
        char *rhs = lines[i].opt;

        p = strstr(rhs, "**") ? (int)(strstr(rhs, "**") - rhs) : -1;
        if (p >= 0) {
            strcpy(lines[i].opr, "**");
        } else if ((p = find_op(rhs, opr)) >= 0) {
            strcpy(lines[i].opr, opr);
        }
        if (p >= 0) {
            strncpy(lines[i].op1, rhs, p); lines[i].op1[p] = '\0';
            strcpy(lines[i].op2, rhs + p + strlen(lines[i].opr));
        } else {
            lines[i].opr[0] = '\0';
            strcpy(lines[i].op1, rhs);
            lines[i].op2[0] = '\0';
        }

        if (!strcmp(lines[i].opr, "**") &&
            !strcmp(lines[i].op2, "2")) {
            char t[32];
            strcpy(t, lines[i].op1);
            snprintf(lines[i].opt, MAXLEN, "%s*%s", t, t);
            strcpy(lines[i].op1, t);
            strcpy(lines[i].opr, "*");
            strcpy(lines[i].op2, t);
            strcpy(lines[i].note,
                   "strength reduction (x**2 replaced by x*x)");
            continue;
        }

        if (lines[i].opr[0] && is_number(lines[i].op1) &&
            is_number(lines[i].op2)) {
            long a = atol(lines[i].op1), b = atol(lines[i].op2), r = 0;
            char o = lines[i].opr[0];
            int bad = 0;
            switch (o) {
            case '+': r = a + b; break;
            case '-': r = a - b; break;
            case '*': r = a * b; break;
            case '/': if (b) r = a / b; else bad = 1; break;
            default : bad = 1;
            }
            if (!bad) {
                snprintf(lines[i].opt, MAXLEN, "%ld", r);
                lines[i].opr[0] = '\0';
                lines[i].op2[0] = '\0';
                strcpy(lines[i].note, "constant folding");
                continue;
            }
        }

        if (lines[i].opr[0]) {
            char o  = lines[i].opr[0];
            char *x = lines[i].op1, *y = lines[i].op2;
            if ((!strcmp(y, "0") && (o == '+' || o == '-')) ||
                (!strcmp(y, "1") && (o == '*' || o == '/'))) {
                strcpy(lines[i].opt, x);
                lines[i].opr[0] = '\0';
                lines[i].op2[0] = '\0';
                strcpy(lines[i].note, "algebraic identity");
                continue;
            }
            if ((!strcmp(x, "0") && o == '+') ||
                (!strcmp(x, "1") && o == '*')) {
                strcpy(lines[i].opt, y);
                lines[i].opr[0] = '\0';
                lines[i].op1[0] = '\0';
                strcpy(lines[i].opt, y);
                strcpy(lines[i].note, "algebraic identity");
                continue;
            }
            strcpy(lines[i].note, "no optimization applicable");
        } else if (!lines[i].note[0]) {
            strcpy(lines[i].note, "simple assignment");
        }
    }

    for (i = 0; i < nlines; i++) {
        if (!lines[i].alive) continue;
        for (j = 0; j < i; j++) {
            if (lines[j].alive &&
                !strcmp(lines[j].opt, lines[i].opt) &&
                strcmp(lines[i].opt, "")) {
                lines[i].alive = 0;
                strcpy(lines[i].note,
                       "dead code eliminated (duplicate of earlier "
                       "computation)");
                break;
            }
        }
    }

    printf("Input Three Address Code:\n");
    printf("--------------------------\n");
    for (i = 0; i < nlines; i++)
        printf("%s\n", lines[i].raw);

    printf("\nOptimized Three Address Code:\n");
    printf("-----------------------------\n");
    for (i = 0; i < nlines; i++)
        if (lines[i].alive)
            printf("%s=%s\n", lines[i].lhs, lines[i].opt);

    printf("\nTechniques applied:\n");
    printf("-------------------\n");
    for (i = 0; i < nlines; i++)
        printf("%-12s %s : %s\n", lines[i].raw,
               lines[i].alive ? "kept   " : "removed",
               lines[i].note);

    return 0;
}
