# API Contracts (Initial Proposal)

All endpoints are versioned under `/api/v1`. These contracts are an initial design and should be updated alongside implementation.

## Upload service

### Create upload

`POST /api/v1/uploads`

Request:
```json
{
  "filename": "archive.bin",
  "size_bytes": 52428800,
  "content_type": "application/octet-stream",
  "idempotency_key": "client-generated-key"
}
```

Response: `201 Created`
```json
{
  "upload_id": "uuid",
  "file_id": "uuid",
  "status": "PENDING",
  "chunk_size_bytes": 10485760,
  "expected_chunks": 5
}
```

### Upload chunk

`PUT /api/v1/uploads/{upload_id}/chunks/{chunk_index}`

Headers: `Content-SHA256: <hex>`

Body: raw chunk bytes.

Response includes chunk ID, accepted size, checksum, and replica acknowledgements. The API must not return success unless write quorum is reached.

### Complete upload

`POST /api/v1/uploads/{upload_id}/complete`

Returns file state only after manifest commit. Incomplete or failed sessions remain unavailable for download.

## Download service

### Get file metadata

`GET /api/v1/files/{file_id}`

### Download file

`GET /api/v1/files/{file_id}/content`

Streams reconstructed bytes. If no valid replica exists for a chunk, return a clear service error; do not return truncated content as a successful response.

## Storage node internal API

These endpoints are private to service networks.

- `PUT /internal/v1/chunks/{chunk_id}` – stream, verify, and atomically persist.
- `GET /internal/v1/chunks/{chunk_id}` – stream stored bytes.
- `HEAD /internal/v1/chunks/{chunk_id}` – metadata and integrity status.
- `GET /internal/v1/health` – liveness/readiness.
- `GET /internal/v1/capacity` – capacity snapshot.

## Common error model

```json
{
  "error": {
    "code": "CHECKSUM_MISMATCH",
    "message": "Chunk integrity verification failed",
    "request_id": "uuid",
    "retryable": false
  }
}
```

Use appropriate HTTP status codes: 400 validation, 401/403 auth, 404 missing resource, 409 conflicting idempotent operation, 413 size limit, 422 integrity/semantic validation, 429 rate limit, 500 internal error, 503 unavailable dependency.

## Contract rules

- Use UUIDs for public resource identifiers.
- Bound request sizes and timeouts.
- Use idempotency keys on retryable create/write operations.
- Do not expose storage-node internals to public clients.
- Document pagination and stable ordering for list endpoints.
- Never claim a replica exists until the node has acknowledged verified persistence.
