# System Design Document (SDD)

## 1. Architecture summary

DistributedFS separates the **control plane** (upload coordination, metadata, placement, download coordination) from the **data plane** (storage nodes that persist chunk bytes).

```mermaid
flowchart TB
  Client[Web / CLI Client] --> Entry[API Entry]
  subgraph ControlPlane[Control plane]
    Upload[Upload Service]
    Metadata[Metadata Service]
    Placement[Placement Scheduler]
    Download[Download Service]
    PG[(PostgreSQL)]
  end
  subgraph DataPlane[Data plane]
    A[Storage Node A]
    B[Storage Node B]
    C[Storage Node C]
  end
  Entry --> Upload
  Entry --> Download
  Upload --> Metadata
  Upload --> Placement
  Placement --> Metadata
  Upload --> A
  Upload --> B
  Upload --> C
  Download --> Metadata
  Download --> A
  Download --> B
  Download --> C
  Metadata --> PG
```

## 2. Service responsibilities and ownership

| Service | Owns | Must not do |
|---|---|---|
| Upload | Upload sessions, chunk operation progress | Own binary storage or metadata manifest |
| Metadata | Files, chunk manifests, replica records | Read/write storage-node disks |
| Placement | Node registry, capacity reservations, placement decisions | Store file bytes |
| Storage node | Local chunk bytes and local index | Own global file manifest |
| Download | Download sessions and transfer orchestration | Mutate another service's database |
| API entry | Routing, request IDs, rate limits | Contain storage business logic |
| Recovery (later) | Repair jobs and recovery workflow | Claim replicas healthy without verification |

For M1, PostgreSQL may be one physical instance, but services use separate schemas and separate credentials. Placement tables belong to Placement Service; metadata tables belong to Metadata Service. Cross-service updates happen through APIs.

## 3. Storage model

- A file is represented by a manifest containing ordered chunk records.
- Default chunk size: 10 MiB; configurable within bounded limits.
- Each chunk has a UUID, index, size, and SHA-256 checksum.
- Default replication factor: 3.
- Default write quorum: 2 distinct nodes.
- Replicas should be placed in distinct failure domains when known.
- Local development nodes use separate Docker volumes, but share one physical host failure domain.
- Storage path is derived from chunk ID, not user-supplied filename.
- Binary content is stored on node-local disk, not PostgreSQL.

## 4. Chunk identity

Use a random UUID as the chunk ID in M1. Store the checksum as content integrity metadata. Do not use checksum as the public chunk ID initially; content-addressable deduplication introduces privacy, collision-handling, and lifecycle complexity and can be considered later.

## 5. Write protocol

1. Upload service creates an upload session and reserves a file ID.
2. For each chunk, calculate SHA-256.
3. Placement service reserves capacity on distinct eligible nodes with an expiry.
4. Upload service sends chunk bytes and expected checksum to each selected node.
5. Each node streams to a temporary file, calculates its own hash, compares, flushes/fsyncs, atomically renames, and returns an acknowledgement.
6. Upload service records each acknowledgement.
7. If fewer than write quorum acknowledgements arrive, chunk is not committed; session remains incomplete or fails according to policy.
8. If quorum succeeds, metadata records only confirmed replicas.
9. After every chunk meets quorum, metadata transaction commits the file manifest and marks the file AVAILABLE.
10. Any write beyond quorum is tracked as an extra replica, not assumed.

A quorum write is not the same as three durable copies. The system must expose under-replication and repair it later.

## 6. Read protocol

1. Download service fetches the committed manifest.
2. For each chunk, select a healthy replica.
3. Fetch bytes with timeout and bounded retry.
4. Verify SHA-256 before returning that chunk.
5. If a replica is unavailable or corrupt, try another confirmed replica and emit a repair signal.
6. Stream chunks in manifest order.
7. If no valid replica exists for any chunk, fail explicitly; never return a silently truncated file.

## 7. Failure handling

| Failure | Expected behaviour |
|---|---|
| One node unavailable before upload | Place on remaining nodes only if write quorum can be satisfied |
| Two nodes unavailable | Reject write if quorum cannot be met |
| Node fails after quorum commit | File remains readable from surviving replica; mark under-replicated |
| Corrupt replica | Reject it, try another, schedule repair |
| Metadata unavailable | Fail closed for new commits and manifest lookup |
| Upload client disconnects | Expire or resume session according to idempotency policy |
| Duplicate chunk PUT | Same ID + same checksum is idempotent; different checksum is conflict |
| Partial node write | Temporary file cleaned; never register as a replica |

## 8. Consistency and concurrency

- Manifest visibility is atomic: a file becomes AVAILABLE only after all chunks meet quorum.
- Per-file metadata transitions use database transactions and optimistic versioning.
- Capacity reservations have expiry and are reconciled.
- API requests accept idempotency keys for retryable operations.
- Replication is asynchronous beyond the write quorum.
- At-least-once events are assumed in later milestones; consumers deduplicate.

## 9. Security

- Authenticate clients and internal services before production.
- Keep storage-node ports on private networks.
- Enforce size quotas, chunk limits, and timeouts.
- Never use original filenames as storage paths.
- Encrypt traffic in transit and define encryption-at-rest policy before real data.
- Avoid logging credentials, content, or sensitive metadata.
- Validate all ownership before read/delete.
- Define authorization and retention before implementing sharing and deletion.

## 10. Observability

Initial metrics:
- upload bytes and duration;
- download bytes and duration;
- chunk write success/failure;
- replica count per chunk;
- node capacity and free bytes;
- checksum mismatch count;
- repair queue size and age;
- request latency and error rate.

Use Prometheus metrics, Grafana dashboards, structured logs, and OpenTelemetry traces in later milestones. Never fabricate metrics.

## 11. Deployment evolution

1. Docker Compose: API, PostgreSQL, and three storage-node containers with separate volumes.
2. Multi-host staging: storage nodes on independent VMs and private networking.
3. Kubernetes: Stateful workloads and persistent volumes only after recovery semantics are tested.
4. Multi-cloud: topology-aware placement, network cost controls, and explicit data residency.

## 12. Trade-offs and deferred work

- Python + FastAPI favours iteration and readable service boundaries.
- PostgreSQL is the metadata authority; object bytes stay on storage nodes.
- Direct HTTP is sufficient for M1; Kafka is deferred until async recovery/event workflows need it.
- Redis is not required for correctness and should not become the source of truth.
- Erasure coding, deduplication, Raft, global namespace federation, and multi-cloud replication are deferred.
- One PostgreSQL instance is not a highly available metadata system.
- Local containers do not demonstrate host-level failure tolerance.

## Alternatives considered

- Use S3/MinIO as the only storage backend: simpler, but hides core storage-node implementation.
- Use Go for storage nodes: attractive for systems programming, but Python is selected for a consistent initial backend stack.
- Start with Kubernetes: deferred because it adds operational complexity before core correctness is established.
