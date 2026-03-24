# Claude Code Autodeploy Skill Roadmap

> **Current status: `0.1.0-alpha`**. This skill teaches Claude Code how to deploy. It is not a standalone tool — it depends on `coolify-mcp` or `dokploy-mcp` being configured.

## Implemented (v0.1.0-alpha)

### Skill Structure
- [x] `SKILL.md` — Skill activation and overview
- [x] `skill/instructions/` — Phase-by-phase deployment guides (project-analysis, deploy-planning, platform-selection, post-deploy-verification)
- [x] `skill/checklists/` — Preflight and security checklists
- [x] `skill/playbooks/` — Deployment workflows by type (node-app, static-site, dockerfile-app, compose-stack, monorepo-app)
- [x] `skill/examples/` — Complete workflow examples

### Deployment Types Covered
- [x] SourceApp via nixpacks (Coolify)
- [x] DockerfileApp (Coolify, Dokploy)
- [x] Docker Compose (Coolify, Dokploy)
- [x] StaticSite via nixpacks (Coolify)
- [x] Monorepo sub-packages

### Workflow Phases
- [x] PHASE 1: Project Analysis
- [x] PHASE 2: Platform Selection
- [x] PHASE 3: Manifest Generation (`deploy.intent.yaml`)
- [x] PHASE 4: Human Review (HITL approval)
- [x] PHASE 5: Execution (via MCP)
- [x] PHASE 6: Verification (health checks, logs)

### Guardrails
- [x] No secret values in manifests
- [x] No .env reading
- [x] Human approval gate before mutations
- [x] Visibility defaults
- [x] External dependency warnings

## Planned Additions

### v0.2.0 — Wider Platform Coverage
- [ ]更多 deployment type playbooks (Python/FastAPI, Ruby/Rails, PHP/Laravel)
- [ ] Kubernetes deployment playbook
- [ ] Platform comparison matrix with up-to-date feature notes

### v0.3.0 — Operational Workflows
- [ ] Rollback playbook (via platform dashboard)
- [ ] Environment promotion (staging → production)
- [ ] Secret rotation guide
- [ ] Cost estimation playbook

### v0.4.0 — Advanced Patterns
- [ ] Blue-green deployment guide
- [ ] Canary deployment guide
- [ ] Multi-region deployment playbook
- [ ] Disaster recovery playbook

### v1.0 — Stable
- [ ] Tested in production across multiple users
- [ ] Full test coverage for detection logic
- [ ] User-facing documentation

## Known Limitations

- Depends on `coolify-mcp` or `dokploy-mcp` being configured
- Human-in-the-loop approval cannot be bypassed without explicit `CONFIRM=true` flag
- Platform adapter must match target platform
- Rollback requires manual platform dashboard interaction (no MCP rollback tool yet)
