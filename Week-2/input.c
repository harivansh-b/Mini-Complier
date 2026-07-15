#include <stdio.h>

// This program tests many lexical constructs
/* Multi line
   comment block */
   
struct Point {
    int x;
    int y;
};

float pi = 3.14;
int hex_val = 0x1A3F;
char msg[20] = "Hello, World!";

int compute(int a, int b) {
    int result = a + b;
    result -= 1;
    result *= 2;
    if (a >= b && b != 0) {
        result = result << 2;
    } else if (a <= b || !flag) {
        result = result >> 1;
    }
    result++;
    --result;
    result = result & mask | flags ^ toggle;
    return result;
}

void main() {
    int a=10,b=20;
    if(a>b)
        printf("a is greater");
    else
        printf("b is greater");
    scanf("%d", &a);
    getch();
    clrscr();
}