type request
type response

type config = {
  port: int,
  idleTimeout: int,
  fetch: request => promise<response>,
}

@module("bun") @val external serve: config => unit = "serve"

@send external url: request => string = "url"
@new external makeResponse: (string, {..}) => response = "Response"
