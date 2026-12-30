# Skills and Engineering Practices

This project is a practical distributed-systems learning path. Build the features in sequence and demonstrate each with tests.

## Core concepts

| Area | Concepts to learn | Where applied |
|---|---|---|
| Python backend | FastAPI, Pydantic, async I/O, SQLAlchemy 2.x | Service APIs |
| Storage | File I/O, streaming, chunking, fsync, atomic rename | Storage node |
| Data integrity | SHA-256, checksum verification | Upload and download |
| Distributed systems | Replication, quorum, partial failure, consistency | Upload coordinator |
| Scheduling | Node health, capacity, placement, failure domains | Placement service |
| Database | PostgreSQL, transactions, indexes, Alembic | Metadata and reservations |
| Reliability | Timeouts, retries, idempotency, backoff | Service-to-service calls |
| Containers | Docker, Docker Compose, volumes, networking | Local cluster |
| Messaging (later) | Kafka, outbox, at-least-once delivery | Recovery workflows |
| Observability | Prometheus, Grafana, OpenTelemetry | M4 operations |
| Testing | pytest, integration tests, fault injection, load tests | All milestones |
| Cloud (later) | AWS networking, EC2, EBS, RDS, IAM | Staging |

## Suggested learning order

1. HTTP APIs, Python typing, Pydantic, and pytest.
2. Streaming files, chunk boundaries, and checksums.
3. PostgreSQL schema design, transactions, and migrations.
4. Docker networks, containers, and persistent volumes.
5. Replication, quorum, and failure-domain-aware placement.
6. Idempotency, retries, timeouts, and partial failure.
7. Replica selection, repair, and rebalancing.
8. Metrics, tracing, load testing, and operational readiness.
9. Event-driven architecture and cloud deployment.

## Quality gates

- Unit tests for pure logic.
- Integration tests across service boundaries.
- Fault tests that stop nodes and corrupt chunks.
- Property-style tests for arbitrary file sizes and chunk boundaries.
- Load tests with recorded environment and reproducible parameters.
- Static checks, formatting, type checking, and dependency review.

## Tools

Use Python, FastAPI, PostgreSQL, SQLAlchemy, Alembic, pytest, Docker Compose, GitHub Actions, Prometheus, Grafana, and OpenTelemetry as milestones justify them. Do not add Redis, Kafka, Kubernetes, or multiple cloud providers merely for technology count; introduce each when a concrete requirement and operational test exist.
