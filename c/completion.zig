const std = @import("std");

const Closure = struct {
    x: i32,
    call: *const fn(*Closure, i32) i32,
    
    fn invoke(self: *Closure, y: i32) i32 {
        return self.call(self, y);
    }
};

fn call_impl(ctx: *Closure, y: i32) i32 {
    return y + ctx.x;
}

fn make_closure(x: i32) Closure {
    return Closure{ .x = x, .call = call_impl };
}

pub fn main() void {
    var c = make_closure(10);
    const result = c.invoke(5);
    std.debug.print("{d}\n", .{result});
}