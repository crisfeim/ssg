#include <stdio.h>

typedef struct Closure Closure;
struct Closure {
	int x;
	int (*call)(Closure *ctx, int y);
};

int call_impl(Closure *ctx, int y) {
	return y + ctx->x;
}

Closure add_function(int x) {
	return (Closure){ x, call_impl };
}

int main(int argc, char *argv[]) {
	Closure add = add_function(10);
	int result = add.call(&add, 5);
	printf("%d", result);
}