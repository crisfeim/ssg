#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <netdb.h>
#include <unistd.h>

// --- Tipos ---

typedef struct {
    int userId;
    int id;
    char title[256];
    int completed;
} Todo;

typedef struct {
    Todo *items;
    int count;
} TodoList;

typedef void (*FetchTodos)(void (*completion)(TodoList *));

typedef struct {
    FetchTodos fetch;
} Core;

typedef struct {
    TodoList todos;
} State;

// --- HTTP GET ---

char *http_get(const char *host, const char *path) {
    struct addrinfo hints = {0}, *res;
    hints.ai_family = AF_INET;
    hints.ai_socktype = SOCK_STREAM;
    getaddrinfo(host, "80", &hints, &res);

    int fd = socket(res->ai_family, res->ai_socktype, 0);
    connect(fd, res->ai_addr, res->ai_addrlen);
    freeaddrinfo(res);

    char request[512];
    snprintf(request, sizeof(request),
        "GET %s HTTP/1.0\r\nHost: %s\r\nConnection: close\r\n\r\n",
        path, host);
    send(fd, request, strlen(request), 0);

    size_t size = 0, cap = 4096;
    char *buf = malloc(cap);
    char tmp[1024];
    int n;
    while ((n = recv(fd, tmp, sizeof(tmp), 0)) > 0) {
        if (size + n >= cap) { cap *= 2; buf = realloc(buf, cap); }
        memcpy(buf + size, tmp, n);
        size += n;
    }
    buf[size] = '\0';
    close(fd);

    // saltar headers HTTP
    char *body = strstr(buf, "\r\n\r\n");
    if (body) body += 4;
    return body ? strdup(body) : strdup(buf);
}

// --- Parser JSON ---

TodoList parse_todos(const char *json) {
    TodoList list = {0};
    int capacity = 200;
    list.items = malloc(sizeof(Todo) * capacity);

    const char *p = json;
    while ((p = strstr(p, "\"userId\"")) != NULL) {
        Todo t = {0};
        sscanf(p, "\"userId\": %d", &t.userId);

        const char *id = strstr(p, "\"id\":");
        sscanf(id, "\"id\": %d", &t.id);

        const char *title = strstr(id, "\"title\": \"") + strlen("\"title\": \"");
        int i = 0;
        while (title[i] != '"' && i < 255) { t.title[i] = title[i]; i++; }

        const char *comp = strstr(title, "\"completed\":");
        char compStr[10];
        sscanf(comp, "\"completed\": %s", compStr);
        t.completed = strncmp(compStr, "true", 4) == 0;

        list.items[list.count++] = t;
        p = comp + 1;
    }
    return list;
}

// --- Fetch impl ---

void fetch_impl(void (*completion)(TodoList *)) {
    char *body = http_get("jsonplaceholder.typicode.com", "/todos");
    TodoList todos = parse_todos(body);
    free(body);
    completion(&todos);
}

// --- Estado y core ---

State state = {};
Core core = { fetch_impl };

void update_state(State newState) {
    state = newState;
    
    for (int i = 0; i < state.todos.count; i++) {
        Todo t = state.todos.items[i];
        printf("[%d] %s (completed: %s)\n", t.id, t.title, t.completed ? "yes" : "no");
    }
}

void on_fetch(TodoList *todos) {
    State updated = { *todos };
    update_state(updated);
}

int main() {
    core.fetch(on_fetch);
    free(state.todos.items);
    return 0;
}