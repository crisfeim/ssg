#include <stdio.h>

void ejecutar(void (*f)(void *context), void *ctx) {
	f(ctx);
}

void imprimir(void *ctx) {
	int *x = (int *)ctx;
	printf("%d\n", *x);
}

int main(int argc, char *argv[]) {
	int valor = 42;
	ejecutar(imprimir, &valor);
}