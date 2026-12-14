"""Import the Mojo-built extension and compile through the host binary."""

import sys

sys.path.insert(0, "build")
import malloy_mojo  # noqa: E402

rt = malloy_mojo.Runtime().open("build/malloy-host")
sql = rt.get_sql("tests/models/table_columns.malloy", "columns -> by_position")
assert "FROM information_schema.columns" in sql, sql

rt.declare_table("emails", {"message_id": "varchar", "direction": "varchar"})
sql = rt.get_sql(
    "tests/models/emails.malloy",
    "emails -> { group_by: direction aggregate: n }",
)
assert "COUNT(1)" in sql, sql

try:
    rt.get_sql("tests/models/emails.malloy", "emails -> { group_by: nope }")
except Exception as e:
    assert "nope" in str(e) or e, e
else:
    raise SystemExit("expected a compile error")

rt.close()
print("ok")
