"""A child process with its stdin and stdout piped, over libc (no Python)."""

from std.ffi import external_call


struct Child(Movable):
    var pid: Int32
    var to_child: Int32
    var from_child: Int32
    var pending: String  # bytes read past the last newline

    def __init__(out self, path: String) raises:
        # Writing to a dead host must raise, not kill us with SIGPIPE.
        _ = external_call["signal", Int](Int32(13), Int(1))
        var p1 = List[Int32](length=2, fill=0)
        var p2 = List[Int32](length=2, fill=0)
        if external_call["pipe", Int32](p1.unsafe_ptr()) != 0:
            raise Error("pipe failed")
        if external_call["pipe", Int32](p2.unsafe_ptr()) != 0:
            raise Error("pipe failed")
        var cpath = path.copy()
        var argv = List[Int](length=2, fill=0)
        argv[0] = Int(cpath.unsafe_ptr())
        var pid = external_call["fork", Int32]()
        if pid < 0:
            raise Error("fork failed")
        if pid == 0:
            _ = external_call["dup2", Int32](p1[0], Int32(0))
            _ = external_call["dup2", Int32](p2[1], Int32(1))
            _ = external_call["close", Int32](p1[0])
            _ = external_call["close", Int32](p1[1])
            _ = external_call["close", Int32](p2[0])
            _ = external_call["close", Int32](p2[1])
            _ = external_call["execvp", Int32](cpath.unsafe_ptr(), argv.unsafe_ptr())
            _ = external_call["_exit", Int32](Int32(127))
        _ = external_call["close", Int32](p1[0])
        _ = external_call["close", Int32](p2[1])
        self.pid = pid
        self.to_child = p1[1]
        self.from_child = p2[0]
        self.pending = String()

    def write_line(self, line: String) raises:
        var data = line + "\n"
        var total = data.byte_length()
        var done = 0
        while done < total:
            var n = external_call["write", Int](
                self.to_child, data.unsafe_ptr() + done, total - done
            )
            if n <= 0:
                raise Error("host closed its stdin")
            done += n

    def read_line(mut self) raises -> String:
        """Block until the child writes a full line; raise if it exits first."""
        var buf = List[UInt8](length=4096, fill=0)
        while True:
            var nl = self.pending.find("\n")
            if nl:
                var at = nl.value()
                var line = String(self.pending[byte=0:at])
                var rest = String(self.pending[byte = at + 1 :])
                self.pending = rest^
                return line
            var n = external_call["read", Int](
                self.from_child, buf.unsafe_ptr(), 4096
            )
            if n <= 0:
                raise Error("host exited before replying")
            var chunk = buf.copy()
            chunk.shrink(n)
            self.pending += String(unsafe_from_utf8=chunk)

    def close(mut self):
        """Close the child's stdin (it exits on EOF) and reap it."""
        if self.to_child >= 0:
            _ = external_call["close", Int32](self.to_child)
            self.to_child = -1
            _ = external_call["close", Int32](self.from_child)
            var status = List[Int32](length=1, fill=0)
            _ = external_call["waitpid", Int32](self.pid, status.unsafe_ptr(), Int32(0))
