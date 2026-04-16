typedef struct {
    void *ctx;
    void (*on_complete)(void *ctx, int result);
} Completion;

void fetch(Completion completion) {
    int result = 10;
    completion.on_complete(completion.ctx, result);
}

typedef struct { int value; } State;

void on_fetch(void *ctx, int result) {
    State *state = (State *)ctx;
    state->value = result;
}

int main() {
    State state = {0};
    fetch((Completion){ &state, on_fetch });
}