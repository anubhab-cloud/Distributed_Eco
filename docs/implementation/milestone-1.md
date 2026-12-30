# Milestone 1 – Distributed Storage Foundation

## Objective

Build a working local distributed storage cluster with three independent storage-node containers, custom chunk persistence, placement, replication, metadata commit, and file reconstruction.

## Scope

Included:
- Storage node FastAPI app.
- Upload API/service.
- Metadata API/service.
- Placement API/service.
- Download API/service.
- PostgreSQL with service-owned schemas.
- Docker Compose with three separate storage volumes.
- SHA-256 checksums.
- Replication factor 3, write quorum 2.
- Unit and integration tests.

Not included:
- Kafka, Redis, Kubernetes, automatic repair, multi-cloud, production auth, Raft.

## Suggested repository implementation layout

```text
services/
  storage-node/
    app/
      main.py
      config.py
      storage.py
      schemas.py
      paths.py
    tests/
    Dockerfile
  metadata/
    app/
    migrations/
    tests/
  placement/
    app/
    migrations/
    tests/
  upload/
    app/
    tests/
  download/
    app/
    tests/
infra/compose/docker-compose.yml
shared/
  contracts/
  logging/
tests/integration/
```

## Work breakdown

### M1.1 – Foundation
- Create Python project configuration.
- Add pinned dependencies.
- Add lint/format/test configuration.
- Add `.env.example`.
- Create Docker network and PostgreSQL service.
- Add health endpoints.

### M1.2 – Storage node
- Validate UUID chunk ID.
- Stream request body to temp file.
- Enforce configured max chunk size.
- Compute SHA-256 while streaming.
- Compare caller-provided expected hash.
- fsync and atomic rename.
- Implement GET/HEAD.
- Implement idempotent same-content PUT and conflicting-content 409.
- Add disk usage statistics.

### M1.3 – Metadata
- Add SQLAlchemy models and Alembic migrations.
- Create pending file.
- Register chunk and confirmed replicas.
- Commit manifest transactionally only after all chunks meet quorum.
- Enforce legal state transitions.

### M1.4 – Placement
- Register nodes.
- Check health and capacity.
- Select distinct nodes.
- Reserve capacity transactionally with expiry.
- Release or finalize reservation.

### M1.5 – Upload
- Create upload session.
- Split file into configured chunks.
- Hash each chunk.
- Allocate nodes.
- Write to nodes concurrently with bounded concurrency and timeouts.
- Record only verified acknowledgements.
- Require quorum for each chunk.
- Commit manifest after all chunks succeed.
- Clean temporary/orphan state safely.

### M1.6 – Download
- Read committed manifest.
- Select healthy replica.
- Retry another replica on timeout or checksum failure.
- Verify each chunk.
- Stream chunks in correct order.
- Return explicit error if no valid replica exists.

### M1.7 – Integration
- Compose three nodes with separate named volumes.
- Upload and download binary files.
- Verify original and reconstructed SHA-256.
- Stop one node and test read failover.
- Stop two nodes and verify upload is rejected if quorum cannot be met.
- Restart a node and verify volume persistence.
- Inject corrupted chunk and verify fallback.
- Test metadata commit failure.

## Acceptance checklist

- [ ] Three storage containers have distinct volumes.
- [ ] Each node has unique NODE_ID and endpoint.
- [ ] Chunk writes are atomic.
- [ ] Storage node independently verifies checksum.
- [ ] Same ID/same bytes is idempotent.
- [ ] Same ID/different bytes returns 409.
- [ ] Placement excludes unhealthy/insufficient-capacity nodes.
- [ ] Placement returns distinct node IDs.
- [ ] Upload requires 2 successful replicas per chunk.
- [ ] Metadata manifest is not committed on partial failure.
- [ ] Download reconstructs exact original bytes.
- [ ] Download fails over to another replica.
- [ ] Incomplete uploads are not downloadable.
- [ ] Restart preserves data on persistent volume.
- [ ] Unit and integration test suite passes.

## Test matrix

| Test | Expected |
|---|---|
| 1-byte file | Exact round trip |
| Empty file | Valid zero-chunk manifest or documented empty chunk policy |
| 1 MiB file | Exact round trip |
| 50 MiB file | Exact round trip across multiple chunks |
| Random binary file | Exact round trip |
| Wrong checksum | 422/400; no final chunk |
| Node A down | Write succeeds only if two other nodes available |
| Nodes A and B down | Write rejected |
| One replica missing after quorum | File commits with under-replication recorded |
| One read replica down | Download falls back |
| All replicas for a chunk unavailable | Explicit 503 |
| Duplicate identical PUT | Idempotent success |
| Duplicate conflicting PUT | 409 |
| Container restart | Chunk remains present |
| Metadata commit failure | No committed file response |

## Implementation notes

- Avoid `await file.read()` for arbitrarily large files.
- Use streaming and bounded concurrency.
- Use timeouts on all inter-service calls.
- Use idempotency keys for retryable writes.
- Do not delete chunk data until metadata ownership and garbage-collection rules are safe.
- Record actual replica acknowledgements, not intended placement.
- M1 may use direct HTTP calls; Kafka comes in M3.
