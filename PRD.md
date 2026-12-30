# Product Requirements Document – DistributedFS

## 1. Product overview

DistributedFS is a learning-oriented distributed file storage platform. It accepts files from a client, splits them into chunks, places replicas across storage nodes, tracks metadata separately, and reconstructs the original file on download.

The project is intended to demonstrate the engineering concepts behind distributed storage rather than wrapping an existing object-storage service as the main implementation.

## 2. Problem statement

A single-machine file store is easy to build but has a single point of failure and limited capacity. A distributed store must handle node failures, partial writes, corrupted data, network timeouts, metadata consistency, and recovery while keeping file operations understandable and verifiable.

## 3. Goals

- Upload and download files through versioned APIs.
- Split large files into ordered chunks.
- Store chunk bytes on independent storage nodes.
- Keep file manifests and replica metadata in PostgreSQL.
- Replicate chunks with configurable placement and quorum.
- Verify bytes using SHA-256 on write and read.
- Fail over between replicas and expose under-replication.
- Provide operational visibility and reproducible failure tests.

## 4. Non-goals for M1

- Production public cloud storage.
- Multi-region consensus or globally linearizable metadata.
- Erasure coding, deduplication, or compression.
- Multi-cloud deployment.
- Full enterprise IAM, billing, sharing, or compliance features.
- Kubernetes before local and multi-host storage semantics are tested.

## 5. Users and use cases

**Developer / operator:** configures nodes, observes health/capacity, tests failures, and diagnoses repair.

**Client application:** uploads files, receives file IDs/status, lists metadata, and downloads exact original bytes.

**Learner / reviewer:** explores component boundaries, failure handling, consistency guarantees, and deployment trade-offs.

## 6. Functional requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-01 | Accept a file upload using a versioned API | Must |
| FR-02 | Split file into bounded-size chunks | Must |
| FR-03 | Generate a file manifest with ordered chunk references | Must |
| FR-04 | Calculate SHA-256 for every chunk | Must |
| FR-05 | Select distinct healthy nodes with sufficient capacity | Must |
| FR-06 | Persist each chunk on node-local storage | Must |
| FR-07 | Verify checksum independently on storage node | Must |
| FR-08 | Require configurable write quorum before commit | Must |
| FR-09 | Mark file AVAILABLE only when every chunk meets quorum | Must |
| FR-10 | Download and reconstruct file in correct order | Must |
| FR-11 | Retry another replica after timeout or checksum failure | Must |
| FR-12 | Expose node health and capacity | Should |
| FR-13 | Record under-replicated chunks | Should |
| FR-14 | Repair missing replicas | Later |
| FR-15 | Emit versioned domain events | Later |
| FR-16 | Provide metrics, logs, and traces | Should |

## 7. Non-functional requirements

- **Integrity:** never return a chunk whose checksum does not match its manifest.
- **Durability:** acknowledge only after configured quorum of verified storage-node acknowledgements.
- **Availability:** reads should use surviving verified replicas when metadata and network are reachable.
- **Consistency:** incomplete files must not appear as downloadable/AVAILABLE.
- **Scalability:** stream file bytes and bound concurrency/memory.
- **Security:** authenticate clients and internal services before production; keep storage nodes private.
- **Operability:** expose health, capacity, request IDs, and meaningful error codes.
- **Portability:** local environment runs with Docker Compose.

## 8. Initial system parameters

| Parameter | Initial value | Notes |
|---|---:|---|
| Chunk size | 10 MiB | Configurable |
| Max chunk size | 20 MiB | Initial safeguard |
| Replication factor | 3 | Three distinct nodes |
| Write quorum | 2 | Verified acknowledgements |
| Checksum | SHA-256 | Hash bytes at node |
| Metadata DB | PostgreSQL | Metadata only |
| API framework | FastAPI | Python |

Values are defaults for the learning implementation, not production sizing recommendations.

## 9. Key user journeys

### Upload

1. Client creates an upload.
2. Upload service creates a session and file ID.
3. File is read as bounded chunks.
4. Placement reserves eligible nodes.
5. Storage nodes persist and verify chunk bytes.
6. Upload service waits for the configured quorum per chunk.
7. Metadata commits manifest only after all chunks meet quorum.
8. Client receives file ID and AVAILABLE status.

### Download

1. Client requests a file ID.
2. Download service retrieves the committed manifest.
3. For each chunk, it selects a healthy confirmed replica.
4. It fetches and verifies bytes.
5. If a replica fails verification or times out, another replica is tried.
6. Chunks are streamed in order to the client.

### Node failure

1. Node monitor marks a node unavailable after health timeout.
2. Placement avoids it for new writes.
3. Reads use other confirmed replicas.
4. Under-replication is visible.
5. A later recovery worker recreates the missing copy and verifies it.

## 10. Acceptance criteria

- Upload/download round trip matches original SHA-256.
- Large files are streamed and do not require whole-file memory buffering.
- A chunk is committed only after two independent node acknowledgements by default.
- A file is not AVAILABLE when any chunk misses quorum.
- Corrupted bytes are detected and not silently delivered.
- A read can fall back to a healthy replica.
- Node restart preserves its chunks on persistent storage.
- Automated tests cover node loss, partial write, duplicate request, checksum mismatch, and metadata failure.

## 11. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Metadata says replica exists when bytes are absent | Record only verified acknowledgements |
| Partial writes leave corrupt chunks | Temp file + checksum + fsync + atomic rename |
| Duplicate retries create inconsistent state | Idempotency key and chunk identity rules |
| Node failure reduces redundancy | Track under-replication and add repair milestone |
| One host mistaken for true distribution | Document shared failure domain; add multi-host staging |
| Storage exhaustion | Reservations, quotas, and capacity checks |
| Untrusted filename causes path traversal | Derive paths from UUIDs only |

## 12. Release milestones

- **M1:** working local cluster, chunk storage, replication, upload/download, and failure tests.
- **M2:** node health, repair worker, replica rebalancing, and safer cleanup.
- **M3:** event-driven workflows, outbox, Kafka, and Redis only where justified.
- **M4:** observability, load testing, security hardening, and multi-host staging.
- **M5:** Kubernetes/multi-cloud experiments after storage semantics are proven.
