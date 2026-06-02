type request
type response

type config = {
  port: int,
  idleTimeout: int,
  fetch: request => promise<response>,
}

@module("bun") @val external serve: config => unit = "serve"

type url

@new external makeURL: string => url = "URL"
@get external pathname: url => string = "pathname"
@get external url: request => string = "url"

@new external makeResponse: (string, {..}) => response = "Response"

type bunFile
@module("bun") @val external file: string => bunFile = "file"
@send external exists: bunFile => promise<bool> = "exists"
@new external makeFileResponse: bunFile => response = "Response"
@val external import_meta_dir: string = "import.meta.dir"

external toResponse: bunFile => response = "%identity"

@val external import: string => promise<dict<'a>> = "import"
