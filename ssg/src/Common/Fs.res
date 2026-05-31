@module("fs") external readdirSync: string => array<string> = "readdirSync"

type statResult
@module("fs") external statSync: string => statResult = "statSync"
@send external isFile: statResult => bool = "isFile"
