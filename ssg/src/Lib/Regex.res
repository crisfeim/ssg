@send external match: (string, RegExp.t) => Nullable.t<array<string>> = "match"
@send external replace: (string, RegExp.t, (string, string, string) => string) => string = "replace"

let exec = (pattern, string) => RegExp.exec(pattern, string)
let make = (pattern: string, ~flags: string = "") => RegExp.fromStringWithFlags(pattern, ~flags)
