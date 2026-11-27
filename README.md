# GitOps Synapse

A modular 3-stage (`dev` → `staging` → `prod`) Helm + ArgoCD GitOps pipeline for the **Synapse** platform.

## Services

| Service | Image | Purpose |
| :--- | :--- | :--- |
| `gameserver` | `docker.io/example-org/gameserver` *(placeholder)* | Game session server (UDP `7777` + HTTP `8080`) |
| `gateway` | `docker.io/example-org/gateway` *(placeholder)* | API / WebSocket edge gateway (`8080`, Ingress) |
| `pgbouncer` | `docker.io/example-org/pgbouncer` *(placeholder)* | PostgreSQL connection pooler (`6432`) |
| `worker` | `docker.io/example-org/worker` *(placeholder)* | Background worker (`9090` metrics/health) |
| `livekit-sfu` | `livekit/livekit-server:v1.8.0` *(official)* | LiveKit WebRTC SFU (`7880` HTTP/WS, `7881` RTC TCP, `50000-50020` UDP) |

## Repository Structure

```text
├── argocd/
│   ├── project.yaml          # AppProject scoping namespaces & repos
│   ├── applicationset.yaml   # ApplicationSet for dev (auto-sync), staging & prod (manual)
│   ├── reloader.yaml         # Stakater Reloader for automatic rolling restarts on Secret/ConfigMap changes
│   └── bootstrap.yaml        # Root App-of-Apps bootstrap manifest
├── charts/
│   ├── common/               # Shared Helm library chart (Deployment, Service, HPA, PDB, etc.)
│   └── synapse/              # Umbrella chart + 5 service subcharts
├── envs/
│   ├── dev/values.yaml       # Dev overrides (1 replica, debug, plain Secrets)
│   ├── staging/values.yaml   # Staging overrides (2 replicas, TLS, HPA)
│   └── prod/values.yaml      # Prod overrides (3+ replicas, PDB, hostNetwork LiveKit, ExternalSecrets)
└── .github/workflows/
    ├── ci.yaml               # Helm lint + template validation for all 3 stages
    ├── update-dev-tag.yaml   # Reusable workflow to bump dev image tags from Docker Hub CI
    └── promote.yaml          # PR-based promotion (dev -> staging -> prod)
```

## Extending Your Existing Docker Hub CI Pipeline

After your CI pipeline builds and pushes a container image to Docker Hub, add one of the following to automatically update `envs/dev/values.yaml` (which triggers ArgoCD auto-sync on `synapse-dev`):

### Option A: Call the reusable workflow (if in the same GitHub org/repo)
```yaml
  update-gitops-dev:
    needs: build-and-push
    uses: <your-org>/gitops-synapse/.github/workflows/update-dev-tag.yaml@main
    with:
      service: gateway
      image_tag: ${{ github.sha }}
```

### Option B: Inline step in your existing Docker Hub workflow
```yaml
- name: Bump image tag in gitops-synapse
  run: |
    git clone https://x-access-token:${{ secrets.GITOPS_TOKEN }}@github.com/<your-org>/gitops-synapse.git
    cd gitops-synapse
    yq -i '.gateway.image.tag = "${{ github.sha }}"' envs/dev/values.yaml
    git config user.name "ci-bot"
    git config user.email "ci-bot@example.com"
    git commit -am "chore(dev): bump gateway to ${{ github.sha }}"
    git push
```

## Quickstart

1. **Replace placeholders**:
   - Update `repoURL` / `sourceRepos` in `argocd/project.yaml`, `argocd/applicationset.yaml`, and `argocd/bootstrap.yaml`.
   - Update `docker.io/example-org/<service>` in `charts/synapse/charts/*/values.yaml` with your Docker Hub namespace.
   - Update external PostgreSQL/Redis hosts and Ingress domains in `envs/{dev,staging,prod}/values.yaml`.

2. **Validate locally with Helm**:
   ```bash
   helm dependency build charts/synapse
   for env in dev staging prod; do
     helm lint charts/synapse -f envs/$env/values.yaml
     helm template synapse-$env charts/synapse -n synapse-$env -f envs/$env/values.yaml > /dev/null
   done
   ```

3. **Bootstrap ArgoCD**:
   ```bash
   kubectl apply -f argocd/bootstrap.yaml
   ```

