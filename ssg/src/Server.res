BunBindings.serve({
  port: 3000,
  idleTimeout: 255,
  fetch: async req => {
    BunBindings.makeResponse("hello", {"status": 200})
  },
})
