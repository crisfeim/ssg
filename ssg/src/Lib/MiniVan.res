// Helpers
@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"
let () = globalThis["van"] = miniVan

open Component
let render = (comp, props): string => (comp.implementation->Obj.magic)(props)->render
