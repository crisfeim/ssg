let src = Bun.import_meta_dir

type request =
    | Asset
    | Index

let parse = req => {
    let url = Bun.makeURL(req->Bun.url)
    let pathname = url->Bun.pathname
    let isAsset = pathname->Regex.match(Regex.makeRegex(`\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$`, ""))->Nullable.toOption->Option.isSome
    if isAsset { Asset }
    else { Index }
}

Bun.serve({
  port: 3000,
  idleTimeout: 255,
  fetch: async req => {
    let url = Bun.makeURL(req->Bun.url)
    let pathname = url->Bun.pathname

    switch req->parse {
    | Asset =>
        let file = Bun.file(src ++ pathname)
        if (await file->Bun.exists) {
            Bun.makeResponse("", {"status": 200})
        } else {
            Bun.makeResponse("Not found", {"status": 404})
        }
    | Index => Bun.makeResponse("hello", {"status": 200})
    }
  },
})
