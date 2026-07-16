const std = @import("std");
const ffi = @import("ffi.zig");

pub const Pattern = []const ?u8;

const assembly_address_start = 6;
const assembly_address_len = 8;
const assembly_bytes_start = 15;
const assembly_bytes_end = 29;
const assembly_special_marker_column = 82;
const assembly_reference_byte_count = 4;

fn isHexDigit(char: u8) bool {
    return switch (char) {
        '0'...'9', 'a'...'f', 'A'...'F' => true,
        else => false,
    };
}

fn hexValue(char: u8) u8 {
    return switch (char) {
        '0'...'9' => char - '0',
        'a'...'f' => char - 'a' + 10,
        'A'...'F' => char - 'A' + 10,
        else => unreachable,
    };
}

fn parseHexByte(line: []const u8, offset: usize) ?u8 {
    if (offset + 1 >= line.len) return null;
    if (!isHexDigit(line[offset]) or !isHexDigit(line[offset + 1])) return null;
    return (hexValue(line[offset]) << 4) | hexValue(line[offset + 1]);
}

fn hasAddress(line: []const u8) bool {
    if (line.len < assembly_address_start + assembly_address_len) return false;
    for (line[assembly_address_start..][0..assembly_address_len]) |char| {
        if (!isHexDigit(char)) return false;
    }
    return true;
}

fn hasBytes(line: []const u8) bool {
    return parseHexByte(line, assembly_bytes_start) != null;
}

fn hasSpecialMarker(line: []const u8) bool {
    return line.len > assembly_special_marker_column and line[assembly_special_marker_column] != ' ';
}

fn isIdentifierChar(char: u8) bool {
    return switch (char) {
        'a'...'z', 'A'...'Z', '0'...'9', '_' => true,
        else => false,
    };
}

fn offsetMarkerName(line: []const u8) ?[]const u8 {
    if (line.len <= assembly_special_marker_column or line[assembly_special_marker_column] != '.') return null;

    var end = assembly_special_marker_column + 1;
    while (end < line.len and isIdentifierChar(line[end])) {
        end += 1;
    }

    if (end == assembly_special_marker_column + 1) {
        @compileError("assembly offset marker must include an identifier name");
    }

    for (line[end..]) |char| {
        if (char != ' ') {
            @compileError("assembly offset marker must be the last text on its line");
        }
    }

    return line[assembly_special_marker_column + 1 .. end];
}

fn countLineBytes(line: []const u8) usize {
    var count: usize = 0;
    var offset: usize = assembly_bytes_start;
    const end = @min(line.len, assembly_bytes_end);
    while (offset + 1 < end) : (offset += 3) {
        if (parseHexByte(line, offset) == null) break;
        count += 1;
    }
    return count;
}

fn countAssemblyPatternBytes(comptime assembly: []const u8) usize {
    @setEvalBranchQuota(assembly.len * 20 + 1000);

    var total: usize = 0;
    var line_start: usize = 0;

    while (line_start <= assembly.len) {
        const line_end = std.mem.indexOfScalarPos(u8, assembly, line_start, '\n') orelse assembly.len;
        const line = assembly[line_start..line_end];

        if (hasAddress(line) or hasBytes(line)) {
            total += countLineBytes(line);
        }

        if (line_end == assembly.len) break;
        line_start = line_end + 1;
    }

    return total;
}

fn countAssemblyOffsetMarkers(comptime assembly: []const u8) usize {
    @setEvalBranchQuota(assembly.len * 20 + 1000);

    var total: usize = 0;
    var line_start: usize = 0;

    while (line_start <= assembly.len) {
        const line_end = std.mem.indexOfScalarPos(u8, assembly, line_start, '\n') orelse assembly.len;
        const line = assembly[line_start..line_end];

        if (hasAddress(line) and offsetMarkerName(line) != null) {
            total += 1;
        }

        if (line_end == assembly.len) break;
        line_start = line_end + 1;
    }

    return total;
}

fn assemblyPatternOffsetsType(comptime assembly: []const u8) type {
    @setEvalBranchQuota(assembly.len * 20 + 1000);

    const marker_count = comptime countAssemblyOffsetMarkers(assembly);
    comptime var field_names: [marker_count][]const u8 = undefined;
    comptime var field_types: [marker_count]type = undefined;
    comptime var field_attrs: [marker_count]std.builtin.Type.StructField.Attributes = undefined;

    comptime var field_index: usize = 0;
    comptime var line_start: usize = 0;
    inline while (line_start <= assembly.len) {
        const line_end = comptime std.mem.indexOfScalarPos(u8, assembly, line_start, '\n') orelse assembly.len;
        const line = assembly[line_start..line_end];

        if (comptime hasAddress(line)) {
            if (comptime offsetMarkerName(line)) |marker_name| {
                inline for (field_names[0..field_index]) |field_name| {
                    if (std.mem.eql(u8, field_name, marker_name)) {
                        @compileError("duplicate assembly offset marker name");
                    }
                }

                field_names[field_index] = marker_name;
                field_types[field_index] = usize;
                field_attrs[field_index] = .{};
                field_index += 1;
            }
        }

        if (line_end == assembly.len) break;
        line_start = line_end + 1;
    }

    const final_names = field_names;
    const final_types = field_types;
    const final_attrs = field_attrs;
    return @Struct(.auto, null, &final_names, &final_types, &final_attrs);
}

fn patternMatches(addr: [*]u8, pattern: Pattern) bool {
    for (pattern, 0..) |byte, i| {
        if (byte) |goal| {
            if (goal != addr[i]) {
                return false;
            }
        }
    }
    return true;
}

pub fn findPatternAddress(range: ffi.Range, pattern: Pattern) ?[*]u8 {
    for (range.start..range.end - pattern.len) |base| {
        const addr = ffi.asPointer(base);
        if (patternMatches(addr, pattern)) {
            return addr;
        }
    }
    return null;
}

fn assemblyPatternExtractedDataType(comptime types: []const struct { []const u8, type }) type {
    comptime var field_names: [types.len][]const u8 = undefined;
    comptime var field_types: [types.len]type = undefined;
    comptime var field_attrs: [types.len]std.builtin.Type.StructField.Attributes = undefined;

    inline for (types, 0..) |entry, i| {
        const name = entry[0];
        const ty = entry[1];

        inline for (field_names[0..i]) |field_name| {
            if (std.mem.eql(u8, field_name, name)) {
                @compileError("duplicate assembly pattern extract name");
            }
        }

        field_names[i] = name;
        field_types[i] = @Pointer(.one, .{}, ty, null); // because the value is inside a load instruction it is impossible for it to not be a pointer
        field_attrs[i] = .{};
    }

    return @Struct(.auto, null, &field_names, &field_types, &field_attrs);
}

fn assemblyPatternResultType(comptime assembly: []const u8) type {
    return struct {
        pattern: Pattern,
        offsets: assemblyPatternOffsetsType(assembly),

        pub fn findPattern(self: @This(), range: ffi.Range) ?[*]u8 {
            return findPatternAddress(range, self.pattern);
        }

        pub fn extractValues(self: @This(), addr: [*]u8, comptime types: []const struct { []const u8, type }) !assemblyPatternExtractedDataType(types) {
            var result: assemblyPatternExtractedDataType(types) = undefined;

            inline for (types) |entry| {
                const name = entry[0];

                const offset = @field(self.offsets, name);
                if (offset >= self.pattern.len) {
                    return error.InvalidOffset;
                }

                const bytes = addr[offset..][0..4]; // TODO: it'd be good if this worked better with other address sizes i think
                const pointer: *entry.@"1" = @ptrFromInt(std.mem.readInt(u32, bytes, .little));
                @field(result, name) = pointer;
            }

            return result;
        }
    };
}

pub fn assemblyPattern(comptime assembly: []const u8) assemblyPatternResultType(assembly) {
    @setEvalBranchQuota(assembly.len * 20 + 1000);

    const Result = assemblyPatternResultType(assembly);
    const pattern_len = comptime countAssemblyPatternBytes(assembly);
    comptime var pattern: [pattern_len]?u8 = undefined;
    comptime var pattern_offset: usize = 0;
    comptime var instruction_start: usize = 0;
    comptime var instruction_has_reference = false;
    comptime var instruction_offset_marker: ?[]const u8 = null;
    var result: Result = undefined;

    comptime var line_start: usize = 0;
    inline while (line_start <= assembly.len) {
        const line_end = std.mem.indexOfScalarPos(u8, assembly, line_start, '\n') orelse assembly.len;
        const line = assembly[line_start..line_end];
        const line_has_address = hasAddress(line);
        const line_has_bytes = hasBytes(line);

        if (!line_has_address and !line_has_bytes) {
            if (line_end == assembly.len) break;
            line_start = line_end + 1;
            continue;
        }

        if (line_has_address) {
            if (instruction_has_reference) {
                if (pattern_offset - instruction_start < assembly_reference_byte_count) {
                    @compileError("assembly reference instruction has fewer than 4 bytes");
                }
                const wildcard_start = pattern_offset - assembly_reference_byte_count;
                inline for (wildcard_start..pattern_offset) |i| {
                    pattern[i] = null;
                }
                if (instruction_offset_marker) |marker_name| {
                    @field(result.offsets, marker_name) = wildcard_start;
                }
            }

            instruction_start = pattern_offset;
            instruction_has_reference = hasSpecialMarker(line);
            instruction_offset_marker = offsetMarkerName(line);
        }

        comptime var byte_offset: usize = assembly_bytes_start;
        const byte_end = @min(line.len, assembly_bytes_end);
        inline while (byte_offset + 1 < byte_end) : (byte_offset += 3) {
            const byte = parseHexByte(line, byte_offset) orelse break;
            pattern[pattern_offset] = byte;
            pattern_offset += 1;
        }

        if (line_end == assembly.len) break;
        line_start = line_end + 1;
    }

    if (instruction_has_reference) {
        if (pattern_offset - instruction_start < assembly_reference_byte_count) {
            @compileError("assembly reference instruction has fewer than 4 bytes");
        }
        const wildcard_start = pattern_offset - assembly_reference_byte_count;
        inline for (wildcard_start..pattern_offset) |i| {
            pattern[i] = null;
        }
        if (instruction_offset_marker) |marker_name| {
            @field(result.offsets, marker_name) = wildcard_start;
        }
    }

    const final = pattern;
    result.pattern = &final;
    return result;
}

test "assemblyPattern parses bytes and wildcards references" {
    const parsed = assemblyPattern(
        \\      00439831 8b ec         MOV       EBP,ESP
        \\                         LAB_00439866                              XREF[1]:   00439859(j)  
        \\      00439835 8b 3d 1c      MOV       EDI,dword ptr [CAnyContainerBanList]       = NaP
        \\               fc 21 01
        \\      00439842 e8 69 d3      CALL      FUN_00446bb0                               undefined FUN_00446bb0(list<
        \\               00 00
    );

    try std.testing.expectEqualSlices(?u8, &.{
        0x8b, 0xec,
        0x8b, 0x3d,
        null, null,
        null, null,
        0xe8, null,
        null, null,
        null,
    }, parsed.pattern);
}

test "assemblyPattern exposes named reference offsets" {
    const parsed = assemblyPattern(
        \\      00439835 8b 3d 1c      MOV       EDI,dword ptr [CAnyContainerBanList]       .ban_list
        \\               fc 21 01
        \\      00439842 e8 69 d3      CALL      FUN_00446bb0                               .constructor
        \\               00 00
    );

    try std.testing.expectEqualSlices(?u8, &.{
        0x8b, 0x3d,
        null, null,
        null, null,
        0xe8, null,
        null, null,
        null,
    }, parsed.pattern);
    try std.testing.expectEqual(@as(usize, 2), parsed.offsets.ban_list);
    try std.testing.expectEqual(@as(usize, 7), parsed.offsets.constructor);
}
