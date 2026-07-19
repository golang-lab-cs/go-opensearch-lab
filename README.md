# go-opensearch-lab

A production-oriented learning project for building an idiomatic Go document search service with the official OpenSearch Go client. The course assumes senior-level backend and Java architecture experience; it focuses on Go runtime behavior, explicit dependency wiring, data access, HTTP APIs, transactions across system boundaries, testing, and operations—not syntax drills.

## Module 1: project setup

This initial module deliberately contains only the five files authorized by the course rules. It establishes a runnable Go process, repeatable verification commands, and an isolated local OpenSearch service. Application packages, the OpenSearch client, index initialization, seed data, REST resources, and numbered documentation will be added incrementally after `add practice`.

### Concepts and internal architecture

`main.go` is currently the composition root and process-lifecycle owner. It creates a structured JSON logger, registers a liveness endpoint, starts `net/http`, observes operating-system termination signals, and performs bounded graceful shutdown. Later modules will move composition to `cmd/server` and domain code under `internal`.

Go favors explicit construction over a runtime dependency-injection container. A small `main` function makes ownership and shutdown order visible. The buffered server-error channel allows the serving goroutine to report startup or runtime failure without becoming stuck if shutdown wins the `select`.

### Java comparison

| Go setup | Spring Boot equivalent | Important difference |
|---|---|---|
| `main.go` composition root | `@SpringBootApplication` | Dependencies will be wired explicitly, not discovered through component scanning. |
| `http.Server` | Embedded Tomcat/Jetty/Netty | Server timeouts and lifecycle are ordinary values owned by the application. |
| `slog` JSON handler | SLF4J + Logback JSON encoder | Structured fields are part of the standard library API. |
| `signal.NotifyContext` + `Shutdown` | Spring graceful shutdown lifecycle | Cancellation and deadlines flow through `context.Context`. |
| Docker Compose OpenSearch | Test/local infrastructure profile | Infrastructure is separate from the Go process and pinned to a reproducible version. |

There is intentionally no repository, service interface, annotation, ORM, or DI framework yet. Adding Java-style layers before behavior exists would hide rather than clarify dependencies.

### Runtime behavior

The process listens on `HTTP_ADDR` or `:8080`, exposes `GET /health/live`, and emits JSON logs to standard output. SIGINT or SIGTERM initiates a graceful shutdown with a ten-second upper bound. The liveness endpoint does not claim that OpenSearch is ready; a dependency-aware readiness check will be introduced with database connectivity.

### Performance

The standard HTTP server handles requests concurrently in goroutines. `ReadHeaderTimeout` limits slow-header resource consumption. The endpoint performs no allocation-heavy serialization or remote I/O. Full request, idle, and response timeouts will be selected alongside middleware because those values must align with endpoint semantics rather than be guessed globally.

OpenSearch runs as a single local node with a 512 MiB initial and maximum JVM heap. That sizing is suitable for learning and deterministic local development, not production capacity planning.

### Common pitfalls

- Treating liveness as readiness and making process restarts depend on a temporarily unavailable search cluster.
- Starting background goroutines without a cancellation or error path.
- Calling `log.Fatal` from helper packages, which bypasses deferred cleanup.
- Using an unpinned `latest` container image and receiving an unexpected cluster upgrade.
- Treating OpenSearch as a transactional system of record. The final architecture will use PostgreSQL or MongoDB as the source of truth and OpenSearch as a derived search and analytics projection.

### Best practices

- Keep process startup, signal handling, and shutdown ownership at the composition root.
- Emit structured logs to standard output and let the runtime platform collect them.
- Pin infrastructure versions and persist local data in a named volume.
- Keep the first module dependency-free; add the official client only when its configuration, lifecycle, and tests are taught.
- Carry request cancellation and deadlines through every later OpenSearch operation.

### OpenSearch versus SQL

OpenSearch provides inverted indexes, relevance scoring, full-text queries, aggregations, highlighting, and distributed search. PostgreSQL provides authoritative relational constraints, durable multi-row ACID transactions, joins, and a transactional consistency model. OpenSearch is not a PostgreSQL replacement.

A common production flow is:

1. Write and commit business data in PostgreSQL or MongoDB.
2. Publish the committed change through an outbox or change-data-capture pipeline.
3. Build an idempotent OpenSearch projection asynchronously.
4. Serve search and analytics from OpenSearch while resolving authoritative state from the system of record when required.

This creates eventual consistency. Later transaction coverage will focus on reliable publication and idempotency—not pretending one local transaction spans the primary database and OpenSearch.

### Commands used

```text
go version
gofmt -w main.go
go vet ./...
go test -v ./...
go test -race ./...
docker compose config
```

`gofmt` formats files rather than Go package patterns, so the executable command is `gofmt -w main.go`; `gofmt ./...` is not a valid recursive-package invocation. As the project grows, the Make target will enumerate tracked Go files portably.

### Run locally

Prerequisites: Go 1.24 or newer, Docker, Docker Compose V2, and GNU Make if using the convenience targets.

```text
docker compose up -d --wait
go run .
```

Then request `http://localhost:8080/health/live`. Stop infrastructure with `docker compose down`. The named volume is retained intentionally; `docker compose down -v` would delete local OpenSearch data.

### Practice completed

- Established a Go module and a minimal composition root.
- Added structured logging and bounded graceful shutdown.
- Added a precise liveness endpoint without overstating dependency readiness.
- Pinned a single-node local OpenSearch 3.7.0 environment.
- Added repeatable format, analysis, test, race, run, and infrastructure commands.

### Interview questions

1. Why should readiness and liveness be separate when OpenSearch is a dependency?
2. What happens to in-flight HTTP requests when `Server.Shutdown` is called?
3. Why is explicit dependency construction often preferred to a Spring-style DI container in Go?
4. Why should a server error channel be buffered in this lifecycle design?
5. Why is OpenSearch unsuitable as the authoritative store for many transactional domains?
6. How do an outbox and idempotent indexing consumer reduce dual-write risk?

## Course roadmap

The planned numbered documentation is:

1. Project Setup
2. Configuration
3. Database Connection
4. Schema and Seed
5. Repository
6. Service
7. REST API
8. Transactions
9. Testing
10. Production

Each module will leave the application working and will be explained, implemented, tested, and verified before the next begins. Say `add practice` to authorize the next module, or `move all` to complete all remaining modules in order.
