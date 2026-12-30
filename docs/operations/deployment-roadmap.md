# Deployment Roadmap

## Stage 1 – Local Docker Compose

- One host for development.
- Separate containers and volumes for storage nodes.
- Private Docker network.
- PostgreSQL for metadata.
- Resource limits and health checks.
- Clearly document that one host is one physical failure domain.

## Stage 2 – AWS staging

Suggested topology:
- EC2 instances for storage nodes (separate hosts).
- EBS volumes for node-local persistence.
- Private subnets and security groups.
- API entry point behind a load balancer.
- RDS PostgreSQL for managed metadata.
- CloudWatch for host logs/metrics.
- Secrets Manager or SSM Parameter Store for secrets.

Keep storage-node APIs private. Use TLS and service authentication. Validate backup/restore and disk recovery.

## Stage 3 – Container orchestration

- EKS or self-managed Kubernetes.
- StatefulSets or explicit node workloads for storage nodes.
- PersistentVolumes with suitable storage classes.
- Pod anti-affinity and topology spread.
- Pod disruption budgets.
- Readiness/liveness probes.
- Helm charts and Terraform.

Do not assume Kubernetes rescheduling alone recovers data. Persistent volume attachment, node failure, replication and repair must be tested.

## Stage 4 – Multi-cloud

Potential placement:
- AWS storage nodes.
- GCP storage nodes.
- Azure storage nodes.

Requirements:
- private connectivity or mutually authenticated TLS;
- regional/failure-domain metadata;
- bandwidth and egress cost awareness;
- encryption in transit and at rest;
- replica placement policy;
- cross-cloud failure tests;
- data residency policy;
- explicit consistency and recovery objectives.

## Cost and safety controls

- Start with small instances and short-lived staging.
- Set cloud budgets and billing alerts.
- Use infrastructure destroy plans for temporary environments.
- Never commit cloud credentials.
- Avoid storing personal or sensitive files in experiments.
- Use synthetic test data.
