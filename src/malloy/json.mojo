"""Just enough JSON for the host's line protocol."""


def quote(s: String) -> String:
    var out = String('"')
    for c in s.codepoints():
        var v = c.to_u32()
        if v == 34:
            out += '\\"'
        elif v == 92:
            out += "\\\\"
        elif v == 10:
            out += "\\n"
        elif v == 13:
            out += "\\r"
        elif v == 9:
            out += "\\t"
        elif v < 32:
            out += "\\u00" + hex2(Int(v))
        else:
            out += String(c)
    out += '"'
    return out


def hex2(v: Int) -> String:
    var digits = "0123456789abcdef"
    return String(digits[byte=v // 16]) + String(digits[byte = v % 16])


def string_field(line: String, key: String) raises -> Optional[String]:
    """The decoded value of a top-level string field `key`, if present."""
    var marker = '"' + key + '":"'
    var found = line.find(marker)
    if not found:
        return None
    var at = found.value()
    var out = String()
    var i = at + marker.byte_length()
    var n = line.byte_length()
    while i < n:
        var ch = String(line[byte=i : i + 1])
        if ch == '"':
            return out
        if ch == "\\" and i + 1 < n:
            var e = String(line[byte = i + 1 : i + 2])
            i += 2
            if e == "n":
                out += "\n"
            elif e == "t":
                out += "\t"
            elif e == "r":
                out += "\r"
            elif e == "u" and i + 4 <= n:
                out += chr(Int(atol(String(line[byte=i : i + 4]), base=16)))
                i += 4
            else:
                out += e
            continue
        out += ch
        i += 1
    return None
