-- Initial logical schema reference.
-- In M1, apply each service's tables in its own PostgreSQL schema.
-- This file is a design aid; production migrations are owned by each service.

CREATE SCHEMA IF NOT EXISTS metadata;
CREATE SCHEMA IF NOT EXISTS placement;

CREATE TABLE metadata.files (
    file_id UUID PRIMARY KEY,
    filename TEXT NOT NULL,
    size_bytes BIGINT NOT NULL CHECK (size_bytes >= 0),
    content_type TEXT,
    status TEXT NOT NULL CHECK (status IN
      ('PENDING', 'UPLOADING', 'COMMITTING', 'AVAILABLE',
       'UNDER_REPLICATED', 'FAILED', 'DELETING', 'DELETED')),
    chunk_size_bytes INTEGER NOT NULL CHECK (chunk_size_bytes > 0),
    total_chunks INTEGER NOT NULL CHECK (total_chunks >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    version INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE metadata.file_chunks (
    chunk_id UUID PRIMARY KEY,
    file_id UUID NOT NULL REFERENCES metadata.files(file_id),
    chunk_index INTEGER NOT NULL CHECK (chunk_index >= 0),
    size_bytes INTEGER NOT NULL CHECK (size_bytes >= 0),
    sha256 CHAR(64) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (file_id, chunk_index)
);

CREATE TABLE metadata.replicas (
    replica_id UUID PRIMARY KEY,
    chunk_id UUID NOT NULL REFERENCES metadata.file_chunks(chunk_id),
    node_id TEXT NOT NULL,
    status TEXT NOT NULL CHECK (status IN
      ('PENDING', 'HEALTHY', 'SUSPECT', 'MISSING', 'CORRUPT', 'DELETING')),
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (chunk_id, node_id)
);

CREATE INDEX idx_files_status ON metadata.files(status);
CREATE INDEX idx_chunks_file ON metadata.file_chunks(file_id, chunk_index);
CREATE INDEX idx_replicas_chunk_status ON metadata.replicas(chunk_id, status);

CREATE TABLE placement.storage_nodes (
    node_id TEXT PRIMARY KEY,
    endpoint TEXT NOT NULL,
    failure_domain TEXT,
    status TEXT NOT NULL CHECK (status IN ('JOINING', 'HEALTHY', 'SUSPECT', 'OFFLINE', 'DRAINING')),
    capacity_bytes BIGINT NOT NULL CHECK (capacity_bytes >= 0),
    used_bytes BIGINT NOT NULL DEFAULT 0 CHECK (used_bytes >= 0),
    last_heartbeat TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE placement.reservations (
    reservation_id UUID PRIMARY KEY,
    node_id TEXT NOT NULL REFERENCES placement.storage_nodes(node_id),
    chunk_id UUID NOT NULL,
    reserved_bytes BIGINT NOT NULL CHECK (reserved_bytes > 0),
    expires_at TIMESTAMPTZ NOT NULL,
    state TEXT NOT NULL CHECK (state IN ('ACTIVE', 'COMMITTED', 'RELEASED', 'EXPIRED')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_nodes_status_capacity ON placement.storage_nodes(status, capacity_bytes);
CREATE INDEX idx_reservations_expiry ON placement.reservations(state, expires_at);
