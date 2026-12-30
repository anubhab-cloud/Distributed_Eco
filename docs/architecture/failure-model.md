# Failure Model

## Failure assumptions

- Nodes can stop unexpectedly.
- Networks can delay, drop, or duplicate requests.
- A request can time out even when the remote operation succeeded.
- Processes can restart while persistent volumes survive.
- Data can be corrupted or truncated.
- PostgreSQL may be unavailable.
- Multiple nodes on one host share a host-level failure domain.

## Required behaviour

| Failure | Detection | Required response |
|---|---|---|
| Node heartbeat timeout | Health monitor | Mark suspect/offline; exclude from placement |
| Storage PUT timeout | Upload coordinator | Treat result as unknown; retry idempotently |
| Checksum mismatch | Storage node | Reject write; remove temp file |
| Read corruption | Download service | Do not return bytes; try another replica |
| Quorum not reached | Upload coordinator | Do not commit chunk/file |
| Metadata transaction failure | Metadata service | Do not report upload complete |
| Duplicate request | Idempotency layer | Return prior result or conflict |
| Capacity exhausted | Placement service | Reject node; choose other eligible node |
| Two nodes unavailable | Placement service | Reject new write if quorum impossible |

## Retry rules

- Use bounded retries with exponential backoff and jitter.
- Every network call has a timeout.
- Use idempotency keys for upload and chunk writes.
- After timeout, query state or retry with the same idempotency identity.
- Never assume timeout means the remote side did nothing.

## Consistency guarantees (initial target)

- A file is visible as AVAILABLE only after all chunks meet write quorum and metadata commits.
- Only checksum-verified replicas can serve content.
- Acknowledged write quorum is not equal to full replication factor.
- A file may be UNDER_REPLICATED after node loss.
- If no verified replica remains for a chunk, download fails explicitly.

## Chaos / fault-injection tests

1. Stop one node during upload; upload succeeds only if quorum is still achieved.
2. Stop two nodes before upload; upload is rejected.
3. Kill a node after a chunk write but before response; retry is idempotent.
4. Corrupt a replica on disk; download falls back.
5. Fail metadata commit after chunk writes; file remains unavailable and orphan cleanup is safe.
6. Restart node container with persistent volume; chunk remains readable.
7. Exhaust node capacity; placement excludes it.
8. Introduce latency and dropped requests; timeouts and retries remain bounded.
