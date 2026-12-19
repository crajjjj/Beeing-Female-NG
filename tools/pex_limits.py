"""Check compiled Papyrus scripts against the engine's per-script count limits.

The VM packs a script's counts into bit fields of its type info
(CommonLibSSE-NG RE/O/ObjectTypeInfo.h). A script over one of them links as
invalid: the Papyrus log says "overflowed the named state count field(s) while
linking. The class is marked as invalid", every property read on it fails, and
a SkyUI MCM built on it can crash the game on load. FWSystemConfig hit the
named-state limit in 3.6.13 (128 of 127).

Usage: python tools/pex_limits.py [file.pex ...]
       (default: every dist/Core/scripts/*.pex; exit code 1 when one is over)
"""
import glob
import os
import struct
import sys

# field: (max, bits) as packed by the 1.6 VM
LIMITS = {
    "variables": 1023,          # variableCount: 10
    "properties": 1023,         # propertyCount: 10
    "emptyStateFunctions": 2047,  # emptyStateMemberFunctionCount: 11
    "namedStates": 127,         # namedStateCount: 7
    "lastStateOffset": 511,     # per state memberFunctionOffset: 9
    "functionsPerState": 511,   # per state memberFunctionCount: 9
}
WARN_MARGIN = 3

# operand count per opcode; 23-25 (call*) also carry a counted vararg list
OPS = [0, 3, 3, 3, 3, 3, 3, 3, 3, 3, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 1, 2, 2,
       3, 2, 3, 1, 3, 3, 3, 2, 2, 3, 3, 4, 4]
VARARGS = (23, 24, 25)


class Reader:
    def __init__(self, data):
        self.b, self.p = data, 0

    def u8(self):
        v = self.b[self.p]
        self.p += 1
        return v

    def u16(self):
        v = struct.unpack_from(">H", self.b, self.p)[0]
        self.p += 2
        return v

    def u32(self):
        v = struct.unpack_from(">I", self.b, self.p)[0]
        self.p += 4
        return v

    def skip(self, n):
        self.p += n

    def wstring(self):
        n = self.u16()
        s = self.b[self.p:self.p + n].decode("latin-1")
        self.p += n
        return s

    def value(self):
        t = self.u8()
        if t in (1, 2):      # identifier, string: string-table index
            self.skip(2)
        elif t in (3, 4):    # int, float
            self.skip(4)
        elif t == 5:         # bool
            self.skip(1)
        elif t != 0:         # 0 = none
            raise ValueError("bad value type %d at %d" % (t, self.p))

    def function(self):
        self.skip(2 + 2 + 4)  # return type, docstring, user flags
        flags = self.u8()
        for _ in range(self.u16()):  # parameters
            self.skip(4)
        for _ in range(self.u16()):  # locals
            self.skip(4)
        if flags & 2:  # native: no code
            return
        for _ in range(self.u16()):
            op = self.u8()
            for _ in range(OPS[op]):
                self.value()
            if op in VARARGS:
                self.u8()  # int type tag
                for _ in range(self.u32()):
                    self.value()


def measure(path):
    r = Reader(open(path, "rb").read())
    if r.u32() != 0xFA57C0DE:
        raise ValueError("not a Skyrim .pex")
    r.skip(1 + 1 + 2 + 8)
    r.wstring(); r.wstring(); r.wstring()
    strings = [r.wstring() for _ in range(r.u16())]
    if r.u8():  # debug info
        r.skip(8)
        for _ in range(r.u16()):
            r.skip(2 + 2 + 2 + 1)
            r.skip(2 * r.u16())
    for _ in range(r.u16()):  # user flag names
        r.skip(3)
    found = []
    for _ in range(r.u16()):
        r.skip(2 + 4 + 2 + 2 + 4 + 2)  # name, size, parent, doc, flags, auto state
        counts = {"variables": r.u16()}
        for _ in range(counts["variables"]):
            r.skip(2 + 2 + 4)
            r.value()
        counts["properties"] = r.u16()
        for _ in range(counts["properties"]):
            r.skip(2 + 2 + 2 + 4)
            flags = r.u8()
            if flags & 4:
                r.skip(2)
            else:
                if flags & 1:
                    r.function()
                if flags & 2:
                    r.function()
        named = offset = last = most = empty = 0
        for _ in range(r.u16()):
            name = strings[r.u16()]
            n = r.u16()
            for _ in range(n):
                r.skip(2)
                r.function()
            if name:
                named += 1
                last = offset
                offset += n
                most = max(most, n)
            else:
                empty = n
        counts.update(namedStates=named, lastStateOffset=last,
                      functionsPerState=most, emptyStateFunctions=empty)
        found.append(counts)
    return found


def main(paths):
    if not paths:
        here = os.path.dirname(os.path.abspath(__file__))
        paths = sorted(glob.glob(os.path.join(here, "..", "dist", "Core", "scripts", "*.pex")))
    over = False
    for path in paths:
        name = os.path.basename(path)
        try:
            objects = measure(path)
        except Exception as e:  # a reader gap is not a limit problem: say so and go on
            print("%s: not read (%s)" % (name, e))
            continue
        for counts in objects:
            notes = []
            for key, top in LIMITS.items():
                v = counts[key]
                if v > top:
                    notes.append("OVER %s %d/%d" % (key, v, top))
                    over = True
                elif v > top - WARN_MARGIN:
                    notes.append("near %s %d/%d" % (key, v, top))
            if notes or len(paths) == 1:
                print("%s: %s" % (name, ", ".join(notes) or
                                  ", ".join("%s %d/%d" % (k, counts[k], t) for k, t in LIMITS.items())))
    return 1 if over else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
