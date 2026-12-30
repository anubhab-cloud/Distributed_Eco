# Service Boundaries and Ownership

## Principles

- Each service owns its data and state transitions.
- Other services interact through documented APIs or versioned events.
- No service reads another service's private database schema.
- PostgreSQL may be shared physically in M1, but schemas and credentials are separate.
- Storage nodes own chunk bytes; metadata service owns manifests.

## Proposed services

| Service | Owns | Key APIs |
|---|---|---|
| API Gateway | Routing, auth, rate limits, request IDs | Public ingress |
| Upload | Upload sessions and per-chunk progress | Create, upload chunk, complete |
| Metadata | File manifests and replica records | Create pending file, commit, get manifest |
| Placement | Node registry, health, capacity, reservations | Register, heartbeat, allocate, release |
| Storage Node | Chunk bytes, local index, checksums | PUT, GET, HEAD, health |
| Download | Download orchestration | Metadata lookup, chunk streaming |
| Recovery (M2) | Repair jobs and retries | Enqueue repair, execute, report |

## Data ownership

- Metadata schema: files, file_chunks, replicas, upload state if owned by metadata.
- Placement schema: storage_nodes, capacity_snapshots, placement_reservations.
- Storage node local disk: chunk data and local integrity index.
- Upload service state: upload sessions and idempotency records.
- Recovery state: repair jobs and outcomes.

## Cross-service operations

Upload orchestration is a workflow, not one distributed database transaction. It must record progress and reconcile partial outcomes. Node writes are idempotent. Metadata commit is a distinct final step after quorum acknowledgements. If the coordinator crashes, the session can resume or expire through reconciliation.

## Deployment note

Do not claim three independent failure domains when all three storage containers run on one laptop. Local Compose validates process/container failure behaviour and volume persistence, not host-level fault tolerance.
