# malloy-mojo

Malloy SDK and compile service, both in Mojo (pinned to Mojo 1.3).

## Why

The PyPI `malloy` package bundles a 2024 compiler and has not been updated since early 2025. We need the current Malloy compiler (`@malloydata/malloy`) without Node on any host that runs Malloy.

## Design

- **Compiler**: the TypeScript compiler, built in CI from our `malloy-service` fork into a self-contained binary (the Node runtime is inside it). Node is a build-time dependency only.
- **Service** (`service/`, Mojo): owns the compiler process, its lifecycle and the protocol with it.
- **SDK** (`src/malloy/`, Mojo): `Runtime`, model loading, `get_sql`, and a `Connection` trait that answers the compiler's schema requests.
- **Protocol**: the compiler asks the client for table schemas mid-compile, so it is bidirectional. Mojo has no gRPC, so the fork's service switches to newline-delimited JSON over stdio.

## Build

```
uv sync
uv run mojo build -I src service/main.mojo -o build/malloy-mojo-service
```

Roadmap: see the GitHub issues.
