const std = @import("std");
const Io = std.Io;

const msg = @import("msg");

const UNAuthorizationOptions = enum(c_uint) {
    UNAuthorizationOptionBadge = (1 << 0),
    UNAuthorizationOptionSound = (1 << 1),
    UNAuthorizationOptionAlert = (1 << 2),
    UNAuthorizationOptionCarPlay = (1 << 3),
};

pub fn main(_: std.process.Init) !void {
    const NSProcessInfo = objc.getClass("NSProcessInfo").?;
    const info = NSProcessInfo.msgSend(objc.Object, "processInfo", .{});
    const r = info.msgSend(bool, "isOperatingSystemAtLeastVersion:", .{
        NSOperatingSystemVersion{ .major = 14, .minor = 1, .patch = 1 },
    });
    std.log.info("info={any}", .{r});

    // UNUserNotificationCenter *un = [UNUserNotificationCenter currentNotificationCenter];
    const un = objc.getClass("UNUserNotificationCenter");
    if (un == null) {
        std.log.info("Lookup UNUserNotificationCenter failed.", .{});
        return;
    } else {
        std.log.info("Found UNUserNotificationCenter.", .{});
    }
    const cnc = un.?.msgSend(objc.Object, "currentNotificationCenter", .{});

    // https://developer.apple.com/documentation/usernotifications/unauthorizationoptions
    const options = @intFromEnum(UNAuthorizationOptions.UNAuthorizationOptionAlert) +
        @intFromEnum(UNAuthorizationOptions.UNAuthorizationOptionBadge) +
        @intFromEnum(UNAuthorizationOptions.UNAuthorizationOptionSound);

    const Response = objc.Block(struct { granted: bool, err: *anyopaque }, .{}, void);
    var completionHandler = Response.init(.{ .granted = false, .err = undefined }, (struct {
        fn addFn(_: *const Response.Context) callconv(.c) void {
            std.log.info("approved: {any}", .{true});
            return; // block.x + block.y;
        }
    }).addFn);

    //[un requestAuthorizationWithOptions:(UNAuthorizationOptions) options
    //    completionHandler:(void (^)(BOOL granted, NSError *error)) completionHandler];
    const result = cnc.msgSend(objc.Object, "requestAuthorizationWithOptions:completionHandler:", .{
        options,
        &completionHandler, // Can this be just a function?
    });
    std.log.info("response={any}", .{result});
    // What is the appropriate way to wait/pause for the callback?
}

//pub fn completionHandler(approved: bool, _: *objc.Object) void {
//    std.log.info("approved: {any}", .{approved});
//}

/// This extern struct matches the Cocoa headers for layout.
const NSOperatingSystemVersion = extern struct {
    major: i64,
    minor: i64,
    patch: i64,
};

test "simple test" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(i32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!
    try list.append(gpa, 42);
    try std.testing.expectEqual(@as(i32, 42), list.pop());
}

test "fuzz example" {
    const Context = struct {
        fn testOne(context: @This(), input: []const u8) anyerror!void {
            _ = context;
            // Try passing `--fuzz` to `zig build test` and see if it manages to fail this test case!
            try std.testing.expect(!std.mem.eql(u8, "canyoufindme", input));
        }
    };
    try std.testing.fuzz(Context{}, Context.testOne, .{});
}

const objc = @import("objc");
