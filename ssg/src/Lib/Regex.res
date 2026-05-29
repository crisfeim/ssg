@send external replaceRegExpBy: (string, RegExp.t, string) => string = "replace"
@new external makeRegex: (string, string) => RegExp.t = "RegExp"
@send external match: (string, RegExp.t) => Nullable.t<array<string>> = "match"
