open BunTest

type request =
    | Asset
    | Index

module RequestParser = {
    let parse = pathname => {
        let isAsset = pathname->Regex.match(Regex.makeRegex(`\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$`, ""))->Nullable.toOption->Option.isSome
        if isAsset { Asset }
        else { Index }
    }
}

test("request parser correctly parses assets", () => {
    expect(RequestParser.parse("some.png"))->toBe(Asset)
})

test("request parser correctyl parsers index", () => {
    expect(RequestParser.parse("src/some/"))->toBe(Index)
})
