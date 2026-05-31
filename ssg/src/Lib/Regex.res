@send external replaceRegExpBy: (string, RegExp.t, string) => string = "replace"
@send external match: (string, RegExp.t) => Nullable.t<array<string>> = "match"

@send external exec: (RegExp.t, string) => Nullable.t<RegExp.Result.t> = "exec"
@send external replace: (string, RegExp.t, (string, string, string) => string) => string = "replace"

let make = (pattern: string, ~flags: string = "") => RegExp.fromStringWithFlags(pattern, ~flags)
