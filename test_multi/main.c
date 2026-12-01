#include <stdio.h>
#include "func.h"

int main(void)
{
    printf("multi-file demo\n");
    printf("add(10, 20) = %d\n", add(10, 20));
    greet("VSCode + GCC");
    return 0;
}
