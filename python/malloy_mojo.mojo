"""Python extension module: `import malloy_mojo` then `Runtime().open(host).get_sql(...)`."""

from std.os import abort
from std.python import PythonObject
from std.python.bindings import PythonModuleBuilder

from malloy import Runtime


struct PyRuntime(Defaultable, Movable, Writable):
    var rt: Optional[Runtime]

    def __init__(out self):
        self.rt = None

    def write_repr_to(self, mut writer: Some[Writer]):
        writer.write("malloy_mojo.Runtime")

    def write_to(self, mut writer: Some[Writer]):
        writer.write("malloy_mojo.Runtime")

    @staticmethod
    def open(py_self: PythonObject, host_path: PythonObject) raises -> PythonObject:
        var self_ptr = py_self.downcast_value_ptr[Self]()
        self_ptr[].rt = Runtime(String(host_path))
        return py_self

    @staticmethod
    def declare_table(
        py_self: PythonObject, name: PythonObject, columns: PythonObject
    ) raises -> PythonObject:
        """columns: a dict (or list of pairs) of column name -> DuckDB type."""
        var self_ptr = py_self.downcast_value_ptr[Self]()
        if not self_ptr[].rt:
            raise Error("Runtime is not open")
        var cols = List[Tuple[String, String]]()
        for item in columns.items():
            cols.append((String(item[0]), String(item[1])))
        self_ptr[].rt.value().declare_table(String(name), cols)
        return PythonObject(None)

    @staticmethod
    def get_sql(
        py_self: PythonObject, model_path: PythonObject, query: PythonObject
    ) raises -> PythonObject:
        var self_ptr = py_self.downcast_value_ptr[Self]()
        if not self_ptr[].rt:
            raise Error("Runtime is not open")
        return PythonObject(self_ptr[].rt.value().get_sql(String(model_path), String(query)))

    @staticmethod
    def close(py_self: PythonObject) raises -> PythonObject:
        var self_ptr = py_self.downcast_value_ptr[Self]()
        if self_ptr[].rt:
            self_ptr[].rt.value().close()
            self_ptr[].rt = None
        return PythonObject(None)


@export
def PyInit_malloy_mojo() -> PythonObject:
    try:
        var m = PythonModuleBuilder("malloy_mojo")
        _ = (
            m.add_type[PyRuntime]("Runtime")
            .def_init_defaultable[PyRuntime]()
            .def_method[PyRuntime.open]("open")
            .def_method[PyRuntime.declare_table]("declare_table")
            .def_method[PyRuntime.get_sql]("get_sql")
            .def_method[PyRuntime.close]("close")
        )
        return m.finalize()
    except e:
        abort(String("failed to create module: ", e))
