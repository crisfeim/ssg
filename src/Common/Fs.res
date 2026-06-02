@module("fs") external readdirSync: string => array<string> = "readdirSync"
@module("fs") external readFileSync: (string, string) => string = "readFileSync"

type statResult
@module("fs") external statSync: string => statResult = "statSync"
@send external isFile: statResult => bool = "isFile"
