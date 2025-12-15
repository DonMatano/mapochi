const std = @import("std");
const testing = std.testing;
const log = std.log.scoped(.base_58);
const debugPrint = std.debug.print;
pub const EncodeError = error{
    InputLengthTooLong,
    InvalidCharacter,
    InvalidType,
};
const base_58_char = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz";

// TODO: Input can only be a string for now. In the future if needed we will handle number input like 0x0001

pub fn encode(in: []const u8, alloc: std.mem.Allocator) ![]const u8 {
    const max_256_size: u16 = 256;
    if (in.len > max_256_size) {
        log.err("input length is more than {d}, got {d}", .{ max_256_size, in.len });
        return EncodeError.InputLengthTooLong;
    }
    // var b58_bytes_buffer: [max_256_size]usize = undefined;
    var b58_encording = try std.ArrayList(u8).initCapacity(alloc, @intCast(max_256_size));
    errdefer b58_encording.deinit(alloc);
    var b58_bytes = try std.ArrayList(usize).initCapacity(alloc, @intCast(max_256_size));
    defer b58_bytes.deinit(alloc);

    var zero_counter: u8 = 0;
    var zero_ended = false;
    var carry: u2048 = 0;

    core_loop: for (in) |byte_value| {
        if (!zero_ended and byte_value == 0) {
            zero_counter += 1;
            continue :core_loop;
        }
        zero_ended = true;
        carry = (carry * max_256_size) + byte_value;
    }
    while (carry > 0) {
        const v = carry % 58;
        carry = carry / 58;
        try b58_bytes.append(alloc, @intCast(v));
    }

    const len = if (b58_bytes.items.len == 0) 0 else b58_bytes.items.len - 1;
    var ind: isize = @intCast(len);
    if (zero_counter > 0) {
        try b58_encording.appendNTimes(alloc, '1', zero_counter);
    }
    while (ind >= 0 and b58_bytes.items.len > 0) {
        const v = b58_bytes.items[@intCast(ind)];
        const char = base_58_char[@intCast(v)];
        try b58_encording.append(alloc, char);
        ind -= 1;
    }

    log.debug("encoded: input {s} -- {s}\n", .{ in, b58_encording.items });
    return b58_encording.toOwnedSlice(alloc);
}
test "encode a" {
    const input = "a";
    const expect = "2g";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encode abc" {
    const input = "abc";
    const expect = "ZiCa";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encode Hello World" {
    const input = "Hello World";
    const expect = "JxF12TrwUP45BMd";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encode Hello World!" {
    const input = "Hello World!";
    const expect = "2NEpo7TZRRrLZSi2U";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encode the lazy fox" {
    const input = "The quick brown fox jumps over the lazy dog.";
    const expect = "USm3fpXnKG5EUBx2ndxBDMPVciP5hGey2Jh4NDv6gmeo1LkMeiKrLJUUBk6Z";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encode the empty string should return empty string" {
    const input = "";
    const expect = "";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
test "encoding long string over 256 char should return an error " {
    const input = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnop";
    const alloc = testing.allocator;

    try testing.expectError(EncodeError.InputLengthTooLong, encode(input, alloc));
}
test "encoding longest string of 256 char" {
    const input = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789abcdefgh";
    const expect = "5W4R5HzxT3SG9pzRfUMku2imunuNSLm2v1wtDDsHCgCsYhZiDnJpcrRaGPZjm2pA66AsjkPcS4F9itJCpTPMjEY7c7vY2PaavWQN4rvwUb53mFfYCKuvPHz328x86mhweVdSrfwvkSb2w8aUnnehFCWFWzSQsdDKwep5frPAGaeh9WZZdLWpXWuFEND2n2kmRzVsTyqXx1MDwFvbEbgrZc2QPiGSVRgL5BsjW1NgHUsBsvBnoSkGvKiwvPwmwBUxPk2VwQX5jW33MSWAw8TmVnRxq3jTPgAPPNSQR3rMZKuEvy3SEyP6boGgvVP5pfhwnJbb6oefDjpjh6MMFKHwTEPsNAKZbu";
    const alloc = testing.allocator;
    const res = try encode(input, alloc);
    defer alloc.free(res);
    try testing.expectEqualStrings(expect, res);
}
