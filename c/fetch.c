#include <stdio.h>

typedef void (*FetchInt)(void (*completion)(int));

typedef struct {
    FetchInt fetch;
} Core;

typedef struct {
    int value;
} State;

void fetch_impl(void (*completion)(int)) {
    completion(10);
}

State state = {};
Core core = { fetch_impl };

void update_state(State newState) {
    state = newState;
    printf("%d\n", state.value);
}

void on_fetch(int x) {
    State updated = { x };
    update_state(updated);
}

int main() {
    core.fetch(on_fetch);
    return 0;
}