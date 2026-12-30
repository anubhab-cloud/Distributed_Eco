# Architecture Diagrams

The diagrams describe the planned target architecture. Keep them updated as the implementation evolves.

## 1. High-level component view

```mermaid
flowchart TB
  Client[Web / CLI client] --> Gateway[API Gateway]
  subgraph ControlPlane[Control plane]
    Gateway --> Upload[Upload Coordinator]
    Gateway --> Download[Download Coordinator]
    Upload --> Metadata[Metadata Service]
    Download --> Metadata
    Upload --> Placement[Placement Service]
    Placement --> Registry[(Node Registry / Capacity)]
    Metadata --> DB[(PostgreSQL metadata)]
  end
  subgraph DataPlane[Data plane]
    Upload --> A[Storage Node A]
    Upload --> B[Storage Node B]
    Upload --> C[Storage Node C]
    Download --> A
    Download --> B
    Download --> C
  end
  A --- DiskA[(Local volume A)]
  B --- DiskB[(Local volume B)]
  C --- DiskC[(Local volume C)]
  Monitor[Node Health Monitor] --> Placement
  Monitor --> Repair[Recovery / Repair Worker]
  Repair --> A
  Repair --> B
  Repair --> C
```

## 2. Upload sequence and quorum

```mermaid
sequenceDiagram
  participant C as Client
  participant U as Upload
  participant P as Placement
  participant N1 as Node A
  participant N2 as Node B
  participant N3 as Node C
  participant M as Metadata
  C->>U: Create upload
  U->>P: Reserve 3 eligible nodes
  P-->>U: Node assignments
  par Replicate chunk
    U->>N1: PUT chunk + expected hash
    N1-->>U: Verified durable ACK
  and
    U->>N2: PUT chunk + expected hash
    N2-->>U: Verified durable ACK
  and
    U->>N3: PUT chunk + expected hash
    N3-->>U: Verified durable ACK
  end
  Note over U: Require 2 verified ACKs
  U->>M: Commit manifest and confirmed replicas
  M-->>U: File AVAILABLE
  U-->>C: Upload complete
```

## 3. Download and replica failover

```mermaid
flowchart TD
  Start([Download request]) --> Manifest[Fetch committed manifest]
  Manifest --> Select[Choose healthy confirmed replica]
  Select --> Fetch[Fetch chunk]
  Fetch --> Verify{SHA-256 matches?}
  Verify -->|Yes| Append[Append chunk to stream]
  Verify -->|No| Mark[Mark replica suspect]
  Fetch -->|Timeout / unavailable| Mark
  Mark --> Another{Another replica?}
  Another -->|Yes| Select
  Another -->|No| Fail[Return explicit unavailable error]
  Append --> More{More chunks?}
  More -->|Yes| Select
  More -->|No| Done([Complete file stream])
```

## 4. Node failure and repair

```mermaid
flowchart TD
  Heartbeat[Heartbeat missed] --> Suspect[Mark node SUSPECT]
  Suspect --> Confirm{Failure threshold reached?}
  Confirm -->|No| Heartbeat
  Confirm -->|Yes| Offline[Mark node OFFLINE]
  Offline --> Exclude[Exclude from new placement]
  Offline --> Impact[Find affected chunks]
  Impact --> Under[Mark under-replicated]
  Under --> Source[Select verified surviving replica]
  Source --> Copy[Copy to replacement node]
  Copy --> Verify{Checksum verified?}
  Verify -->|No| Retry[Retry / escalate]
  Verify -->|Yes| Register[Register new replica]
  Register --> Healthy[Restore target replica count]
```

## 5. Deployment view

```mermaid
flowchart TB
  Client --> LB[Load balancer / API entry]
  subgraph PrivateNetwork[Private service network]
    API[FastAPI services]
    PG[(PostgreSQL)]
    N1[Storage Node A]
    N2[Storage Node B]
    N3[Storage Node C]
  end
  API --> PG
  API --> N1
  API --> N2
  API --> N3
  N1 --> V1[(Persistent volume A)]
  N2 --> V2[(Persistent volume B)]
  N3 --> V3[(Persistent volume C)]
  Obs[Prometheus / Grafana / OTel] -. metrics and traces .-> API
  Obs -.-> N1
  Obs -.-> N2
  Obs -.-> N3
```

## 6. File lifecycle

```mermaid
stateDiagram-v2
  [*] --> PENDING
  PENDING --> UPLOADING
  UPLOADING --> COMMITTING: all chunks meet quorum
  COMMITTING --> AVAILABLE: manifest transaction succeeds
  UPLOADING --> FAILED: unrecoverable chunk failure
  COMMITTING --> FAILED: metadata commit fails
  AVAILABLE --> UNDER_REPLICATED: replica/node loss
  UNDER_REPLICATED --> AVAILABLE: repair reaches target
  AVAILABLE --> DELETING: authorized delete
  DELETING --> DELETED: safe garbage collection
```
