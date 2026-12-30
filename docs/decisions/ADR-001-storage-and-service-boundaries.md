# ADR-001: Custom chunk storage and service-owned metadata

- **Status:** Accepted for the initial learning implementation
- **Date:** 2026-12-30

## Context

The project should demonstrate distributed storage fundamentals rather than delegating all object persistence to a managed object store. It also needs clear ownership so services can evolve independently.

## Decision

- Implement chunk persistence on storage-node local disks.
- Store metadata and manifests in PostgreSQL.
- Separate control plane and data plane.
- Use Python + FastAPI for initial services.
- Use random UUID chunk IDs and SHA-256 integrity hashes.
- Start with replication factor 3 and write quorum 2.
- Run locally using Docker Compose with separate storage volumes.
- Keep each service's tables in a service-owned schema with separate credentials.

## Consequences

Positive:
- Core chunking, checksumming, placement, replication, and failover remain visible and testable.
- Clear service ownership encourages explicit API contracts.
- Local development does not require a cloud account.

Trade-offs:
- The team must implement safe disk writes, cleanup, node health, and recovery.
- A single PostgreSQL instance remains a metadata single point of failure.
- Multiple local containers do not provide independent physical failure domains.
- Direct HTTP orchestration requires idempotency and reconciliation.

## Revisit when

- Multi-host tests reveal operational bottlenecks.
- Metadata availability requirements exceed a single PostgreSQL instance.
- Storage capacity or throughput requires a different on-disk layout.
- Event-driven repair is introduced.
