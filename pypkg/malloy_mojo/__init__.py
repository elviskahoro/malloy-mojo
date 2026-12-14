"""Compile Malloy to SQL. Mojo-built extension plus the bundled compiler host."""

from pathlib import Path

from . import _native

HOST = str(Path(__file__).with_name("malloy-host"))


class Runtime:
    """`open()`, `declare_table(name, {col: duckdb_type})`, `get_sql(model_path, query)`, `close()`."""

    def __init__(self) -> None:
        self._rt = _native.Runtime()

    def open(self, host: str = HOST) -> "Runtime":
        self._rt.open(host)
        return self

    def declare_table(self, name: str, columns: dict[str, str]) -> None:
        self._rt.declare_table(name, columns)

    def get_sql(self, model_path: str, query: str) -> str:
        return self._rt.get_sql(model_path, query)

    def close(self) -> None:
        self._rt.close()

    def __enter__(self) -> "Runtime":
        return self.open()

    def __exit__(self, *exc: object) -> None:
        self.close()


__all__ = ["Runtime", "HOST"]
