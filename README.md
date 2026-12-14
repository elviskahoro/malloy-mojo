# malloy-mojo

Malloy SDK and compile service, both in Mojo (pinned to Mojo 1.3).

## Why

The PyPI `malloy` package bundles a 2024 compiler and has not been updated since early 2025. We need the current Malloy compiler (`@malloydata/malloy`) without Node on any host that runs Malloy.

## Design

We own the whole stack except the compiler itself. No `malloy-cli`, no `malloy-service` fork.

- **Compiler**: the unmodified `@malloydata/malloy` npm package (current), pinned by version. Updating Malloy means bumping that version.
- **Host** (`host/`, a few dozen lines of TypeScript, ours): loads the compiler, answers the compiler's schema lookups from connections we define, compiles a model plus a query to SQL and replies. Built in CI into one self-contained binary with the compiler inside (Node is a build-time dependency only; hosts need no Node). It is long-lived and event driven: it reads a request from stdin and writes the reply to stdout, with no polling.
- **Service** (`service/`, Mojo): starts the host once, restarts it if it exits, and serves compile requests.
- **SDK** (`src/malloy/`, Mojo): `Runtime`, model loading, `get_sql`, and a `Connection` trait.
- **Python access**: decided in the roadmap issues.

Why not `malloy-cli`: stub-table and connection handling, caching and process lifetime are the parts we need control of, and the CLI's config model is not ours.

## Build

```
uv sync
uv run mojo build -I src service/main.mojo -o build/malloy-mojo-service
```

Roadmap: see the GitHub issues.
