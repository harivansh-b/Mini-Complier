#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <stdarg.h>

#define MAXLINES 64
#define MAXLEN   128

static char tac[MAXLINES][MAXLEN];
static int  nlines = 0;

static char var_name[32][32];     
static char var_reg[32][32];      
static int  nvars    = 0;
static char lit_reg[32][32];
static char lit_val[32][16];
static int  nlits    = 0;
static int  next_reg = 0;

static char out[MAXLINES][MAXLEN];
static int  nout = 0;

static void emit(const char *fmt, ...)
{
    va_list ap;
    if (nout >= MAXLINES) return;
    va_start(ap, fmt);
    vsnprintf(out[nout], MAXLEN, fmt, ap);
    va_end(ap);
    nout++;
}

static const char *reg_of_var(const char *v)
{
    int i;
    for (i = 0; i < nvars; i++)
        if (!strcmp(var_name[i], v)) return var_reg[i];
    if (nvars < 32) {
        strcpy(var_name[nvars], v);
        sprintf(var_reg[nvars], "R%d", next_reg++);
        return var_reg[nvars++];
    }
    return "?";
}

static int is_number(const char *s)
{
    int i;
    if (!*s) return 0;
    for (i = 0; s[i]; i++)
        if (!isdigit((unsigned char)s[i])) return 0;
    return 1;
}

static const char *reg_of_operand(const char *o)
{
    int i;
    if (is_number(o)) {
        for (i = 0; i < nlits; i++)
            if (!strcmp(lit_val[i], o)) return lit_reg[i];
        if (nlits < 32) {
            strcpy(lit_val[nlits], o);
            sprintf(lit_reg[nlits], "R%d", next_reg++);
            emit("MOV %s,#%s", lit_reg[nlits], o);
            return lit_reg[nlits++];
        }
        return "#";
    }
    return reg_of_var(o);
}

static void emit_arith(char op, const char *rd,
                       const char *ra, const char *rb)
{
    const char *m = (op == '*') ? "MUL" :
                    (op == '-') ? "SUB" :
                    (op == '/') ? "DIV" : "ADD";
    if (!strcmp(ra, rd)) {
        emit("%s %s,%s", m, rd, rb);
    } else if (!strcmp(rb, rd) && (op == '+' || op == '*')) {
        emit("%s %s,%s", m, rd, ra);
    } else {
        emit("MOV %s,%s", rd, ra);
        emit("%s %s,%s", m, rd, rb);
    }
}

int main(int argc, char *argv[])
{
    const char *fname = (argc > 1) ? argv[1] : "input.txt";
    FILE *fp = fopen(fname, "r");
    char buf[MAXLEN];
    int  i;

    if (!fp) { perror(fname); return 2; }
    while (fgets(buf, sizeof buf, fp) && nlines < MAXLINES) {
        buf[strcspn(buf, "\r\n")] = '\0';
        if (buf[0]) strcpy(tac[nlines++], buf);
    }
    fclose(fp);

    for (i = 0; i < nlines; i++) {
        char line[MAXLEN], *p;
        char label[16] = "";
        int  lnum = 0, off = 0;

        strcpy(line, tac[i]);
        p = line;

        if (line[0] == 'L' && isdigit((unsigned char)line[1]) &&
            sscanf(line, "L%d:%n", &lnum, &off) == 1) {
            snprintf(label, sizeof label, "L%d", lnum);
            p = line + off;
            while (*p == ' ' || *p == '\t') p++;
            if (!*p) { emit("%s:", label); continue; }
        }

        if (!strncmp(p, "goto", 4)) {
            char lab[16];
            if (sscanf(p + 4, " %15s", lab) == 1) {
                if (label[0]) emit("%s:", label);
                emit("JMP %s", lab);
                continue;
            }
        }

        {
            char a[32], rel[4] = "", b[32], lab[16];
            char op1[64], op2[64];
            const char *ra, *rb;
            char j[8] = "JNE";
            if (sscanf(p, "if %63[^<>=!] %2[<>=!] %63[^ ] goto %15s",
                       op1, rel, op2, lab) == 4) {
                char *e = op2 + strlen(op2);
                (void)e;
                sscanf(op2, "%31s", b);
                strcpy(a, op1);
                ra = reg_of_operand(a);
                rb = reg_of_operand(b);
                if      (!strcmp(rel, "<"))  strcpy(j, "JL");
                else if (!strcmp(rel, "<=")) strcpy(j, "JLE");
                else if (!strcmp(rel, ">"))  strcpy(j, "JG");
                else if (!strcmp(rel, ">=")) strcpy(j, "JGE");
                else if (!strcmp(rel, "==")) strcpy(j, "JE");
                if (label[0]) emit("%s:", label);
                emit("CMP %s,%s", ra, rb);
                emit("%s %s", j, lab);
                continue;
            }
        }

        {
            char lhs[32], rhs[MAXLEN];
            char *eq = strchr(p, '=');
            if (eq) {
                size_t n = (size_t)(eq - p);
                strncpy(lhs, p, n); lhs[n] = '\0';
                {  
                    char *t = lhs + strlen(lhs) - 1;
                    while (t >= lhs && (*t==' '||*t=='\t')) *t-- = '\0';
                }
                strcpy(rhs, eq + 1);
                while (*rhs == ' ' || *rhs == '\t')
                    memmove(rhs, rhs + 1, strlen(rhs));

                if (!is_number(rhs)) {
                    size_t k; int opos = -1;
                    for (k = 0; rhs[k]; k++) {
                        if (strchr("+-*/", rhs[k])) {
                            if (k == 0) continue;
                            opos = (int)k; break;
                        }
                    }
                    if (opos > 0) {
                        char r1[32], r2[32], op = rhs[opos];
                        char xl[32] = "", xr[32] = "";
                        const char *rd, *ra, *rb;
                        int coalesced = 0;

                        strncpy(r1, rhs, opos); r1[opos] = '\0';
                        strcpy(r2, rhs + opos + 1);

                        if (i + 1 < nlines) {
                            char nxt[MAXLEN], *xeq;
                            strcpy(nxt, tac[i + 1]);
                            xeq = strchr(nxt, '=');
                            if (xeq) {
                                size_t m = (size_t)(xeq - nxt);
                                char nx[MAXLEN];
                                strncpy(nx, nxt, m); nx[m] = '\0';
                                strcpy(xl, nx);
                                strcpy(xr, xeq + 1);
                                if (!strcmp(xr, lhs) && strcmp(xl, lhs)) {
                                    rd = reg_of_var(xl);
                                    ra = reg_of_operand(r1);
                                    rb = reg_of_operand(r2);
                                    emit_arith(op, rd, ra, rb);
                                    coalesced = 1;
                                }
                            }
                        }
                        if (!coalesced) {
                            rd = reg_of_var(lhs);
                            ra = reg_of_operand(r1);
                            rb = reg_of_operand(r2);
                            emit_arith(op, rd, ra, rb);
                        } else {
                            i++;            
                        }
                        continue;
                    }
                }

                {
                    const char *rd = reg_of_var(lhs);
                    if (is_number(rhs))
                        emit("MOV %s,#%s", rd, rhs);
                    else {
                        const char *rs = reg_of_var(rhs);
                        if (strcmp(rd, rs)) emit("MOV %s,%s", rd, rs);
                    }
                    continue;
                }
            }
        }

        if (label[0]) emit("%s:", label);
        emit("%.60s", p);
    }

    printf("Input Three Address Code:\n-------------------------\n");
    for (i = 0; i < nlines; i++) printf("%s\n", tac[i]);
    printf("\nGenerated Target Code:\n----------------------\n");
    for (i = 0; i < nout; i++) printf("%s\n", out[i]);
    return 0;
}
