"""Compile Malloy to SQL by talking to the malloy-host binary over stdio."""

from .json import quote, string_field
from .process import Child


struct Runtime(Movable):
    """One long-lived host process; each call is one request and one reply."""

    var host: Child
    var next_id: Int

    def __init__(out self, host_path: String) raises:
        self.host = Child(host_path)
        self.next_id = 0

    def declare_table(mut self, name: String, columns: List[Tuple[String, String]]) raises:
        """Declare a table's schema (column name, DuckDB type); nothing executes."""
        var cols = String("{")
        for i in range(len(columns)):
            if i > 0:
                cols += ","
            cols += quote(columns[i][0]) + ":" + quote(columns[i][1])
        cols += "}"
        _ = self._call('"op":"init","tables":{' + quote(name) + ":" + cols + "}")

    def get_sql(mut self, model_path: String, query: String) raises -> String:
        """SQL for `query` (bare form, e.g. `columns -> by_position`) on a model file."""
        var full = query.copy()
        if not query.startswith("run:") and not query.startswith("query:"):
            full = "run: " + query
        var reply = self._call(
            '"op":"compile","modelPath":' + quote(model_path) + ',"query":' + quote(full)
        )
        var err = string_field(reply, "error")
        if err:
            raise Error(err.value())
        var sql = string_field(reply, "sql")
        if not sql:
            raise Error("host reply had no sql: " + reply)
        return sql.value()

    def _call(mut self, body: String) raises -> String:
        self.next_id += 1
        self.host.write_line("{" + '"id":' + String(self.next_id) + "," + body + "}")
        var reply = self.host.read_line()
        var err = string_field(reply, "error")
        if err:
            raise Error(err.value())
        return reply

    def close(mut self):
        self.host.close()
