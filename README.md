# claude-skill-autodeploy

**Claude Code deployment skill** — enables Claude to deploy applications to Coolify or Dokploy through a structured workflow with human-in-the-loop approval.

## Purpose

This skill provides Claude Code with deployment automation capabilities. It guides Claude through a structured deploy intent workflow: analyzing the codebase, generating a `deploy.intent.yaml` manifest, selecting the appropriate platform adapter, and executing the deployment with preflight checks and post-deploy verification.

## Why It Exists

Deploying applications through AI assistants is powerful but risky. Without structured guidance, an AI might:

- Deploy to the wrong platform
- Skip health checks
- Leave secrets in manifests
- Misconfigure resource limits
- Ignore external dependencies

This skill enforces a disciplined approach: inspect → detect → manifest → platform selection → human approval → preflight checks → execute → post-deploy verification.

## Key Features

- **Structured workflow** — 5-phase deployment process with clear checkpoints
- **Human-in-the-loop** — manifest presented for approval before any mutation
- **Project detection** — analyzes codebase to determine deployment type and platform
- **Deploy intent manifest** — portable `deploy.intent.yaml` format across all repos
- **Preflight checks** — validation before execution
- **Post-deploy verification** — health checks and log analysis
- **Security guardrails** — no secret values, no .env reading, explicit visibility defaults

## Architecture Summary

```
┌─────────────────────────────────────────────────────────────┐
│  CLAUDE CODE                                                 │
│  ┌───────────────────────────────────────────────────────┐  │
│  │  claude-skill-autodeploy                               │  │
│  │                                                        │  │
│  │  PHASE 1: Project Analysis → PHASE 2: Platform Select │  │
│  │  PHASE 3: Manifest Generation → PHASE 4: Human Review │  │
│  │  PHASE 5: Execution (via MCP) → PHASE 6: Verification │  │
│  └───────────────────────────────────────────────────────┘  │
│                            │                                 │
│                            ▼                                 │
│  ┌──────────────┐   ┌──────────────────┐   ┌────────────┐  │
│  │ coolify-mcp  │   │  deploy.intent   │   │dokploy-mcp │  │
│  │              │◄──│     .yaml        │──►│            │  │
│  └──────────────┘   └──────────────────┘   └────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### Skill Components

| Component | Location | Purpose |
|-----------|----------|---------|
| Instructions | `skill/instructions/` | Phase-by-phase deployment guides |
| Checklists | `skill/checklists/` | Preflight and security checklists |
| Playbooks | `skill/playbooks/` | Deployment workflows by type |
| Examples | `skill/examples/` | Complete deployment examples |

## Supported Deployment Types

| Kind | Build Strategy | Platform |
|------|---------------|----------|
| `SourceApp` | Nixpacks | Coolify, Dokploy |
| `DockerfileApp` | Dockerfile | Either |
| `ComposeApp` | Docker Compose | Dokploy (prod), Coolify (dev) |
| `StaticSite` | Nixpacks | Coolify |
| Monorepo sub-package | Nixpacks | Coolify, Dokploy |

## Project Structure

```
claude-skill-autodeploy/
├── skill/
│   ├── SKILL.md                     # Skill activation and overview
│   ├── instructions/
│   │   ├── project-analysis.md     # Phase 1: Codebase inspection
│   │   ├── deploy-planning.md      # Phase 2-3: Platform + manifest
│   │   ├── platform-selection.md    # Phase 2: Platform decision tree
│   │   └── post-deploy-verification.md  # Phase 6: Health + logs
│   ├── checklists/
│   │   ├── preflight-checklist.md  # Pre-deployment validation
│   │   └── security-checklist.md   # Security guardrails
│   ├── playbooks/
│   │   ├── node-app.md            # Node.js deployment workflow
│   │   ├── static-site.md         # Static site workflow
│   │   ├── dockerfile-app.md      # Dockerfile workflow
│   │   ├── compose-stack.md       # Compose stack workflow
│   │   └── monorepo-app.md       # Monorepo sub-package workflow
│   └── examples/
│       └── workflow-examples.md    # Complete conversation examples
├── docs/
│   ├── architecture.md
│   ├── decision-tree.md            # Platform selection guide
│   ├── failure-recovery.md         # Troubleshooting guide
│   └── manifest-spec.md           # deploy.intent.yaml spec
├── examples/                        # Additional examples
├── tests/                          # Unit tests
├── package.json
└── README.md
```

## Installation

### Claude Code Setup

Add to your Claude Code configuration:

```json
{
  "skills": ["claude-skill-autodeploy"]
}
```

Or reference the skill directory:

```json
{
  "skills": [
    {
      "name": "autodeploy",
      "path": "./claude-skill-autodeploy/skill"
    }
  ]
}
```

## Usage

### Activation Commands

```
/deploy my express api
/deploy to coolify
/deploy this docker compose stack
/deploy to dokploy
help me set up CI/CD deployment
```

### Deployment Flow

```
PHASE 1: Analyze Project
  → Inspect package.json, Dockerfile, docker-compose.yml
  → Detect runtime, build strategy, port, secrets

PHASE 2: Platform Selection
  → Choose Coolify or Dokploy based on project requirements
  → Consider: Docker-in-Docker, managed DBs, server resources

PHASE 3: Generate Manifest
  → Write deploy.intent.yaml with full configuration

PHASE 4: Human Review (HITL)
  → Present manifest for approval
  → Await explicit "yes" or "approve"

PHASE 5: Execute
  → Run preflight checks
  → Create application via MCP
  → Set environment variables
  → Assign domain (if configured)
  → Trigger deployment

PHASE 6: Verify
  → Poll deployment status
  → Check health endpoint
  → Analyze logs on failure
  → Report result
```

## Guardrails

| Rule | Description |
|------|-------------|
| No secret values | Use `${PLACEHOLDER}` pattern only |
| No .env reading | Only `.env.example` permitted |
| Human approval gate | Manifest must be approved before mutations |
| Visibility default | Applications default to `private` |
| No secret guessing | Ask human for actual values |
| Preflight validation | Validate manifest before execution |

## Safety & Deployment Risks

| Risk | Mitigation |
|------|------------|
| Wrong platform selection | Decision tree guides correct platform choice |
| Missing secrets at runtime | All required secrets documented; placeholders used |
| External dependencies ignored | Warning section lists unmanaged services |
| Failed deployments | Post-deploy verification with health checks |
| Resource misconfiguration | Resource limits set per project type |

## Examples

See `skill/examples/workflow-examples.md` for complete examples:

1. Node.js API deployment with secrets
2. Static site with environment variables
3. Docker Compose stack with external dependencies
4. Failure recovery (ECONNREFUSED, missing secrets)
5. Platform selection for PHP/Laravel

## Manifest Templates

Complete reference manifests are in `shared/examples/` (from the `ai-deploy-suite` workspace root):

| Template | Kind | Description |
|----------|------|-------------|
| `shared/examples/express-api.yaml` | `SourceApp` | Express.js API — JWT, PostgreSQL, health checks |
| `shared/examples/static-frontend.yaml` | `StaticSite` | Vite + React — custom domains, env vars |
| `shared/examples/compose-multi-service.yaml` | `ComposeApp` | Full stack — web, api, worker, db, redis |
| `shared/examples/next-express-app.yaml` | `ComposeApp` | Fullstack monorepo — Next.js + Express + compose |

Each skill playbook also contains an embedded minimal and complete manifest example specific to that deployment type.

## Limitations

- Requires MCP servers (coolify-mcp or dokploy-mcp) to be configured
- Human-in-the-loop approval cannot be bypassed without explicit config flag
- Platform adapter must match target platform
- No rollback automation (manual via platform dashboard)

## Roadmap

- [ ] Add rollback automation via MCP
- [ ] Add support for Kubernetes deployments
- [ ] Add deployment cost estimation
- [ ] Add automatic secret rotation recommendations
- [ ] Add multi-region deployment support

## Related Repositories

<!-- Update these URLs before publishing. Replace REPLACE_WITH_ORG with your GitHub organization. -->

- [coolify-mcp](https://github.com/REPLACE_WITH_ORG/coolify-mcp) — MCP server for Coolify
- [dokploy-mcp](https://github.com/REPLACE_WITH_ORG/dokploy-mcp) — MCP server for Dokploy
- [opencode-skill-autodeploy](https://github.com/REPLACE_WITH_ORG/opencode-skill-autodeploy) — OpenCode deployment skill
- [codex-skill-autodeploy](https://github.com/REPLACE_WITH_ORG/codex-skill-autodeploy) — Codex deployment skill

## License

MIT License — see [LICENSE](LICENSE) file for details.
