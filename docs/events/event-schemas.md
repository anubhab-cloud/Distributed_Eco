# Event Schemas

Kafka is planned for M3. Contracts are defined now to avoid incompatible service boundaries.

## Standard envelope

```json
{
  "event_id": "uuid",
  "event_type": "FileUploaded",
  "event_version": 1,
  "occurred_at": "2026-12-30T10:00:00Z",
  "producer": "upload-service",
  "correlation_id": "uuid",
  "aggregate_id": "file-uuid",
  "payload": {}
}
```

## Events

| Event | Producer | Consumers | Partition key |
|---|---|---|---|
| FileUploadStarted | Upload | Metadata, audit | file_id |
| ChunkStored | Storage node / Upload | Upload, metadata | chunk_id |
| FileUploaded | Upload | Metadata, monitoring | file_id |
| StorageNodeFailed | Node monitor | Recovery, monitoring | node_id |
| ReplicaCreated | Recovery | Metadata, monitoring | chunk_id |
| ChunkCorrupted | Storage node / Download | Recovery, monitoring | chunk_id |
| RepairRequested | Node monitor | Recovery | chunk_id |
| FileDeleted | Metadata | GC, audit | file_id |

## FileUploaded payload

```json
{
  "file_id": "uuid",
  "total_chunks": 5,
  "file_size": 52428800,
  "replication_factor": 3,
  "write_quorum": 2
}
```

## StorageNodeFailed payload

```json
{
  "node_id": "node-a",
  "last_heartbeat": "2026-12-30T09:59:00Z",
  "reason": "HEARTBEAT_TIMEOUT"
}
```

## ChunkCorrupted payload

```json
{
  "chunk_id": "uuid",
  "node_id": "node-a",
  "expected_checksum": "hex",
  "observed_checksum": "hex"
}
```

## Delivery semantics

- Assume at-least-once delivery.
- Consumers must deduplicate by `event_id`.
- Use retry with bounded backoff and a dead-letter topic.
- Use transactional outbox for events derived from database state changes.
- Partition by aggregate ID when per-file or per-node ordering is required.
- Schema changes are additive where possible; breaking changes increment `event_version`.
- Kafka transactions do not automatically make external disk writes or PostgreSQL transactions exactly-once.
