# DistributedFS — Fault-Tolerant Distributed Cloud Storage

DistributedFS is a learning-oriented implementation of a custom, chunk-based distributed storage system. It explores metadata management, chunk placement, replication, integrity verification, failure handling, and file reconstruction across storage nodes.

> **Project status:** Architecture and implementation plan. The documents define the intended system; they do not claim that the services are already implemented.

## Start here: implementation and testing

- [Antigravity master prompt](ANTIGRAVITY_MASTER_PROMPT.md): copy the entire file into the coding agent for a single autonomous implementation run.
- [M1 execution baseline and acceptance gates](docs/implementation/m1-execution-baseline.md): concrete decisions resolving the initial design; use A01–A13 to verify the local cluster, A14 for repair.

The project is currently documentation-first. Build and verify M1 before adding infrastructure or claiming production readiness.

## Documentation

| Document | Purpose |
|---|---|
| [Product Requirements](PRD.md) | Scope, personas, requirements, and acceptance criteria |
| [System Design](DESIGN.md) | Architecture, components, APIs, data flows, and trade-offs |
| [Project Goal](GOAL.md) | Learning outcomes and delivery goals |
| [Agent Instructions](AGENT.md) | Working rules for AI coding agents and contributors |
| [Skills and Engineering Practices](SKILLS.md) | Required concepts, tools, and quality practices |
| [Architecture diagrams](docs/architecture/diagrams.md) | Mermaid diagrams for key flows and failure cases |
| [Documentation index](docs/README.md) | Guide to supporting technical documents |

## Proposed core capabilities

- Split files into configurable chunks and reconstruct them on download.
- Store chunks across independently managed storage nodes.
- Maintain metadata separately from chunk bytes.
- Replicate chunks (initial target: replication factor 3) and acknowledge writes after a quorum (initial target: 2).
- Verify content integrity using SHA-256 checksums.
- Detect unavailable nodes and support replica-based reads and recovery workflows.
- Expose versioned HTTP APIs and structured operational telemetry.

## Architecture at a glance

```mermaid
flowchart LR
    C[Client] --> G[API Gateway]
    G --> M[Metadata Service]
    G --> U[Upload Coordinator]
    U --> P[Placement Engine]
    P --> N1[Storage Node A]
    P --> N2[Storage Node B]
    P --> N3[Storage Node C]
    M --> DB[(PostgreSQL metadata)]
    N1 -->|replicas / checksums| R[Recovery and repair]
    N2 --> R
    N3 --> R
```

See [the detailed diagrams](docs/architecture/diagrams.md) for upload, download, failure, recovery, and deployment views.

## Proposed technology direction

- **Services:** Python and FastAPI.
- **Metadata:** PostgreSQL; metadata only, not the file payload store.
- **Storage:** custom chunk files on node-local disks.
- **Initial development:** Docker Compose.
- **Later infrastructure:** event transport/worker processing, Prometheus, Grafana, and OpenTelemetry.

These are design choices for the project roadmap and can be revisited through architecture decision records.

## Suggested implementation sequence

1. Build a single-node chunk store with checksums and a metadata API.
2. Add multiple storage nodes and deterministic placement.
3. Add replication and quorum-aware writes.
4. Add node health, replica failover, and repair/rebalancing.
5. Add observability, load tests, security hardening, and deployment automation.

## Development principles

Correctness before optimization; explicit failure states; idempotent APIs; bounded resource usage; tested recovery; documented decisions; and no claims of durability without tests that demonstrate it.

## License

No license has been selected yet. See [LICENSE-DECISION.md](LICENSE-DECISION.md). Until a license is added, do not assume the repository grants permission for reuse.
