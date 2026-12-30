# Project Goal – DistributedFS

## North-star goal

Build and explain a custom, fault-tolerant, chunk-based distributed file storage system that demonstrates the fundamentals of distributed systems through working code, measurable failure tests, and clear architecture documentation.

## Learning outcomes

By completing the project, contributors should be able to explain and implement:

1. File chunking, manifests, and reconstruction.
2. Metadata versus data-plane separation.
3. Node registration, health, capacity, and placement.
4. Replication factor, write quorum, and replica selection.
5. Checksums, corruption detection, and integrity verification.
6. Idempotency, retries, timeouts, and partial failure.
7. Atomic writes and persistent local storage.
8. Recovery, repair, and rebalancing.
9. Observability, load testing, and operational trade-offs.
10. Containerized deployment and multi-host failure domains.

## Initial success criteria

- Three independent storage-node processes can run locally.
- A file larger than one chunk can be uploaded and reconstructed byte-for-byte.
- Every stored chunk is independently checksummed by its node.
- Each committed chunk has at least two verified replicas by default.
- A file does not become visible as AVAILABLE if any chunk misses quorum.
- Reads can fail over from an unavailable or corrupt replica.
- Tests demonstrate behaviour when one or two nodes are stopped.
- Restarting a node preserves data through its persistent volume.
- Logs and metrics make failures diagnosable.

## Explicit non-goals for the first milestone

- Production-grade public cloud service.
- Infinite scale or benchmark claims.
- Multi-region consensus.
- Erasure coding or deduplication.
- Multi-cloud orchestration.
- User-facing sharing, billing, or enterprise IAM.
- Kubernetes before local correctness and multi-host behaviour are demonstrated.

## Engineering principles

Correctness over feature count; explicit trade-offs over vague claims; reproducible tests over screenshots; security and privacy by design; small milestones; and documentation that distinguishes implemented, experimental, and planned features.
