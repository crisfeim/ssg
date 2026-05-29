// BunTest.res
@module("bun:test") external test: (string, unit => unit) => unit = "test"
@module("bun:test") external testAsync: (string, unit => promise<unit>) => unit = "test"
@module("bun:test") external beforeAll: (unit => unit) => unit = "beforeAll"
@module("bun:test") external afterAll: (unit => unit) => unit = "afterAll"

type expectation<'a>
@module("bun:test") external expect: 'a => expectation<'a> = "expect"
@send external toBe: (expectation<'a>, 'a) => unit = "toBe"
@send external toEqual: (expectation<'a>, 'a) => unit = "toEqual"
@send external toContain: (expectation<'a>, 'b) => unit = "toContain"
@send external toBeLessThan: (expectation<int>, int) => unit = "toBeLessThan"
@get external not_: expectation<'a> => expectation<'a> = "not"
@send external toHaveLength: (expectation<array<'a>>, int) => unit = "toHaveLength"
@send external toBeUndefined: expectation<'a> => unit = "toBeUndefined"
