# malloy-mojo

Malloy SDK and compile service, both in Mojo (pinned to Mojo 1.3).

## Why

The PyPI `malloy` package bundles a 2024 compiler and has not been updated since early 2025. We need the current Malloy compiler (`@malloydata/malloy`) without Node on any host that runs Malloy.

## Design

- **Compiler**: upstream [`malloydata/malloy-cli`](https://github.com/malloydata/malloy-cli) (`@malloydata/cli`, built on the current `@malloydata/malloy`). We do not fork or wrap `malloy-service`, which is stale. The CLI is built into a single binary in CI (Node is a build-time dependency of upstream's binary only), so hosts need no Node. Updating Malloy means bumping the CLI version.
- **SDK** (`src/malloy/`, Mojo): `Runtime`, model loading and `get_sql`, implemented by running `malloy-cli compile <model> "<query>" -j` and parsing its JSON.
- **Service** (`service/`, Mojo): supervises CLI processes (a pool, to avoid per-compile startup) and serves compile requests.
- **Python access**: for linear-inbox, decided in the roadmap issues.

Checked: `malloy-cli compile table_columns.malloy "columns -> by_position"` compiles `duckdb.table('information_schema.columns')` to SQL with the unmodified model.

## Build

```
uv sync
uv run mojo build -I src service/main.mojo -o build/malloy-mojo-service
```

Roadmap: see the GitHub issues.
