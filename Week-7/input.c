#include <stdio.h>

int main()
{
    int a = 10, b = 20;
    int result = a + b * 2;

    if (result > 40)
        printf("result is greater");
    else
        printf("result is smaller or equal");

    return result;
}
