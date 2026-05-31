@module("path") external join2: (string, string) => string = "join"
@module("path") external dirname: string => string = "dirname"
@module("path") external relative: (string, string) => string = "relative"
