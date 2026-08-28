#include <stdio.h>
#include <string.h>
#include <stdlib.h>

void vulnerable_function(char *input) {
    char buffer[10];
    strcpy(buffer, input);  // CWE-120: Buffer overflow
}

void command_injection(char *cmd) {
    system(cmd);  // CWE-78: Command injection
}

int main(int argc, char **argv) {
    if (argc > 1) {
        vulnerable_function(argv[1]);
        command_injection(argv[1]);
    }
    return 0;
}