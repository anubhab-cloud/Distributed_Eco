# Agent Instructions – DistributedFS

These instructions apply to coding agents and contributors working in this repository.

## Mission

Implement DistributedFS as a real, custom, chunk-based distributed storage system. Prioritize correctness, explicit ownership, testability, and observable behaviour.

## Read first

1. `GOAL.md`
2. `PRD.md`
3. `DESIGN.md`
4. `SKILLS.md`
5. Relevant API, event, database, and milestone documents under `docs/`

## Non-negotiable architecture rules

- Python + FastAPI backend.
- Each service is independently runnable and containerizable.
- Storage nodes persist bytes on their own local volume.
- PostgreSQL stores metadata only, never file bytes.
- Services do not access another service's private schema.
- Storage node verifies checksum itself.
- Writes use temporary file + checksum + fsync + atomic rename.
- A replica is healthy only after a verified acknowledgement.
- File is committed only after every chunk reaches configured write quorum.
- Default replication factor 3; default write quorum 2.
- No public exposure of storage-node internal endpoints.
- No fake live metrics or simulated state presented as real infrastructure.

## Implementation workflow

1. Inspect the existing repository before editing.
2. Identify the relevant milestone and acceptance criteria.
3. Propose a small plan and list files to change.
4. Implement one service boundary at a time.
5. Add unit tests and integration tests.
6. Run formatting, linting, type checks where configured, and tests.
7. Update API contracts and diagrams when behaviour changes.
8. Document migrations and environment variables.
9. Summarize changed files, commands run, test results, and known limitations.

## Code standards

- Use type hints.
- Use async I/O where it improves network handling; do not mix blocking file operations carelessly into the event loop.
- Stream large request bodies and downloads; avoid loading whole files into memory.
- Use Pydantic request/response models.
- Use SQLAlchemy 2.x and Alembic for database access/migrations.
- Keep business logic out of route handlers.
- Use structured logs with request/correlation IDs.
- Use explicit timeouts and bounded retries with jitter.
- Make retryable operations idempotent.
- Never swallow exceptions or return success after partial writes.
- Validate UUIDs, file sizes, chunk sizes, and checksums.
- Do not log secrets or file contents.
- Add tests for error paths, not only happy paths.

## Database rules

- Use migrations; do not rely on `create_all` in production.
- Each service gets its own schema and credentials.
- Use transactions for state transitions and capacity reservations.
- Avoid cross-service foreign keys.
- Include indexes for lookup and state queries.
- Define constraints for status values and uniqueness.

## Storage rules

- Chunk IDs are generated UUIDs in M1.
- Never derive paths from user-provided filenames.
- Prevent path traversal.
- Enforce maximum chunk size and node capacity.
- Same chunk ID + same checksum is an idempotent success.
- Same chunk ID + different checksum is a conflict.
- Temporary files must be cleaned after failure.
- Verify on read as well as write.
- Do not delete data based only on an untrusted request.

## Security rules

- Never commit `.env`, secrets, tokens, certificates, or credentials.
- Provide `.env.example` with safe placeholders only.
- Require internal authentication before production deployment.
- Use TLS for remote service communication.
- Apply file quotas, upload limits, and request timeouts.
- Do not add public file sharing without explicit authorization design.

## Documentation and diagrams

- Use Mermaid diagrams in Markdown for sequence, flow, component, and deployment diagrams.
- Keep diagrams consistent with implemented behaviour.
- Label planned features as planned; do not imply they are implemented.
- Document API changes and event schema version changes.

## Completion report format

- Summary
- Architecture impact
- Files changed
- Database migrations
- Tests executed and results
- Manual verification
- Known limitations
- Next milestone
