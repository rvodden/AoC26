const std = @import("std");
const Io = std.Io;
const testing = std.testing;

fn IntStreamFromLineStream(comptime T: type, comptime ReaderType: type) type {
    return struct {
        reader: ReaderType,

        const Self = @This();

        pub fn next(self: *Self) !?T {

            // read up to the newline character, return null if we hit EOF at the start of a line
            const raw_line = (try self.reader.interface.takeDelimiter('\n')) orelse return null;

            // read up to the newline character and nuke trailing whitespace
            const line = std.mem.trim(u8, raw_line, " \t\r");

            // note will fail to parse empty lines - need to handle this later

            return try std.fmt.parseInt(T, line, 10);
        }
    };
}

pub fn intStreamFromLineStream(comptime T: type, reader: anytype) IntStreamFromLineStream(T, @TypeOf(reader)) {
    return .{ .reader = reader };
}

pub fn i32StreamFromFileName(io: std.Io, fileName: []const u8, buffer: []u8) !IntStreamFromLineStream(i32, std.Io.File.Reader) {
    var inputFile = try std.Io.Dir.cwd().openFile(io, fileName, .{});

    return intStreamFromLineStream(i32, inputFile.reader(io, buffer));
}

test "parsing test input returns expected values" {
    var buffer: [32]u8 = undefined;
    var stream = try i32StreamFromFileName(std.testing.io, "test_input.txt", &buffer);

    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(55, stream.next());
    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(76, stream.next());
    try testing.expectEqual(78, stream.next());
    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(45, stream.next());
    try testing.expectEqual(43, stream.next());
    try testing.expectEqual(78, stream.next());
    try testing.expectEqual(43, stream.next());
    try testing.expectEqual(76, stream.next());
    try testing.expectEqual(43, stream.next());
    try testing.expectEqual(78, stream.next());
    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(45, stream.next());
    try testing.expectEqual(57, stream.next());
    try testing.expectEqual(76, stream.next());
    try testing.expectEqual(43, stream.next());
    try testing.expectEqual(43, stream.next());
    try testing.expectEqual(76, stream.next());
    try testing.expectEqual(null, stream.next());
}

pub fn part1(io: std.Io, fileName: []const u8, allocator: std.mem.Allocator) !i32 {
    var buffer: [32]u8 = undefined; // fixed buffer length is fine for this example, will break later
    var stream = try i32StreamFromFileName(io, fileName, &buffer);
    var counts = std.AutoHashMap(i32, u32).init(allocator);
    defer counts.deinit();

    while (try stream.next()) |num| {
        const existing = counts.get(num) orelse 0;
        _ = try counts.put(num, existing + 1);
    }

    const TopEntry = struct { val: ?i32 = null, count: usize = 0 };
    var top = [3]TopEntry{ .{}, .{}, .{} };

    var it = counts.iterator();
    while (it.next()) |kv| {
        const val = kv.key_ptr.*;
        const count = kv.value_ptr.*;

        if (count > top[0].count) {
            top[2] = top[1];
            top[1] = top[0];
            top[0] = .{ .val = val, .count = count };
        } else if (count > top[1].count) {
            top[2] = top[1];
            top[1] = .{ .val = val, .count = count };
        } else if (count > top[2].count) {
            top[2] = .{ .val = val, .count = count };
        }
    }

    return (top[0].val orelse 0) * (top[1].val orelse 0) * (top[2].val orelse 0);
}

test "part1 returns expected result for test input" {
    try testing.expectEqual(186276, part1(std.testing.io, "test_input.txt", std.testing.allocator));
}

pub fn part2(io: std.Io, fileName: []const u8, allocator: std.mem.Allocator) !i32 {
    var buffer: [32]u8 = undefined; // fixed buffer length is fine for this example, will break later
    var stream = try i32StreamFromFileName(io, fileName, &buffer);
    var counts = std.AutoHashMap(i32, u32).init(allocator);
    defer counts.deinit();

    while (try stream.next()) |num| {
        const existing = counts.get(num) orelse 0;
        _ = try counts.put(num, existing + 1);
    }

    const BottomEntry = struct { val: ?i32 = null, count: usize = std.math.maxInt(usize) };
    var bottom = [3]BottomEntry{ .{}, .{}, .{} };

    var it = counts.iterator();
    while (it.next()) |kv| {
        const val = kv.key_ptr.*;
        const count = kv.value_ptr.*;

        if (count < bottom[0].count) {
            bottom[2] = bottom[1];
            bottom[1] = bottom[0];
            bottom[0] = .{ .val = val, .count = count };
        } else if (count < bottom[1].count) {
            bottom[2] = bottom[1];
            bottom[1] = .{ .val = val, .count = count };
        } else if (count < bottom[2].count) {
            bottom[2] = .{ .val = val, .count = count };
        }
    }

    return (bottom[0].val orelse 0) * (bottom[1].val orelse 0) * (bottom[2].val orelse 0);
}

test "part2 returns expected result for test input" {
    try testing.expectEqual(193050, part2(std.testing.io, "test_input.txt", std.testing.allocator));
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const result1 = try part1(io, "input.txt", init.gpa);
    std.debug.print("Part 1: {}\n", .{result1});

    const result2 = try part2(io, "input.txt", init.gpa);
    std.debug.print("Part 2: {}\n", .{result2});
}
