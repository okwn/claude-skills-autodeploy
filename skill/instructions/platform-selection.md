# Platform Selection Instructions

This document teaches Claude how to choose between Coolify and Dokploy for deployments.

## Decision Framework

```
┌─────────────────────────────────────────────────────────────┐
│  Start: User wants to deploy an app                        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Q: Does user have a preference?                           │
│  A: YES → Use user's choice                                │
│  A: NO → Continue to next question                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Q: Is this a simple single-service app?                   │
│  A: YES → Either platform works                            │
│  A: NO → Continue (likely need for more features)          │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Q: Does project need Nixpacks (auto-detect runtime)?       │
│  A: YES → Either works (both support nixpacks)             │
│  A: NO → Continue                                          │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Q: Does project need Docker Compose?                       │
│  A: YES → Either works (both support compose)              │
│  A: NO → Continue                                          │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│  Q: Does project need advanced features?                    │
│     (One-click DBs, clusters, custom registries)          │
│  A: YES → Evaluate specific feature support                │
│  A: NO → Either platform is fine                           │
└─────────────────────────────────────────────────────────────┘
```

## Feature Comparison

| Feature | Coolify | Dokploy |
|---------|---------|---------|
| **Source Deploy (nixpacks)** | ✅ | ✅ |
| **Dockerfile Deploy** | ✅ | ✅ |
| **Prebuilt Image** | ✅ | ✅ |
| **Docker Compose** | ✅ | ✅ |
| **Custom Domains + SSL** | ✅ | ✅ |
| **Environment Variables** | ✅ | ✅ |
| **Secrets Management** | ✅ | ✅ |
| **Health Checks** | ✅ | ✅ |
| **Resource Limits** | ✅ | ✅ |
| **One-click Databases** | ✅ | ❌ |
| **GitHub App Integration** | ✅ | ✅ |
| **Deploy Keys** | ✅ | ✅ |
| **Private Registries** | ✅ | ✅ |
| **Preview Environments** | ✅ | ❌ |
| **Custom SSL Certificates** | ✅ | ✅ |
| **HTTP/2 Support** | ✅ | ✅ |
| **WebSocket Support** | ✅ | ✅ |

## Platform Selection Matrix

### Use Coolify When:

| Scenario | Reason |
|----------|--------|
| User requests Coolify | Respect preference |
| Need one-click databases | Coolify has built-in DB templates |
| Using Coolify already | Consistency with existing setup |
| Need preview environments | Coolify supports ephemeral previews |
| Team is new to self-hosting | Coolify has more guided UX |

### Use Dokploy When:

| Scenario | Reason |
|---------|--------|
| User requests Dokploy | Respect preference |
| Using Dokploy already | Consistency with existing setup |
| Need simpler/more minimal UI | Dokploy has cleaner interface |
| Budget is very limited | Dokploy has lower resource overhead |
| Need granular permission control | Dokploy has team-based access |

## When Both Work

For most common deployment scenarios, either platform works equally well:

| Project Type | Coolify | Dokploy |
|-------------|---------|---------|
| Node.js API (nixpacks) | ✅ | ✅ |
| Python app (nixpacks) | ✅ | ✅ |
| Go app (nixpacks) | ✅ | ✅ |
| Static site (nixpacks) | ✅ | ✅ |
| Dockerfile-based app | ✅ | ✅ |
| Docker Compose stack | ✅ | ✅ |
| Prebuilt image | ✅ | ✅ |

## Claude Decision Rules

### Rule 1: Respect User Preference

```
User: "Deploy to Coolify"
→ Use Coolify regardless of other factors
```

### Rule 2: Detect from Existing Configuration

```
User has coolify-mcp configured in Claude settings
→ Recommend Coolify

User has dokploy-mcp configured in Claude settings
→ Recommend Dokploy
```

### Rule 3: Default to Coolify for New Users

```
User has neither platform configured
→ Ask: "Do you have a preference between Coolify or Dokploy?"
→ If no response after reasonable time, default to Coolify
```

### Rule 4: Match Existing Project

```
Project already has coolify config (e.g., .coolify/ dir)
→ Use Coolify

Project already has dokploy config (e.g., .dokploy/ dir)
→ Use Dokploy
```

## Quick Selection Guide

```
┌─────────────────────────────────────────────────────────┐
│                 WHICH PLATFORM?                         │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  "I want one-click databases"                          │
│  → Coolify                                              │
│                                                         │
│  "I want the simplest option"                          │
│  → Dokploy (lower resource overhead)                    │
│                                                         │
│  "I want preview environments"                          │
│  → Coolify                                              │
│                                                         │
│  "I'm already using X"                                 │
│  → X (whatever they're using)                           │
│                                                         │
│  "No preference / don't know"                          │
│  → Coolify (more features, better UX for beginners)   │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

## Multi-Platform Support

Both platforms can be configured simultaneously:

```yaml
targets:
  - platform: coolify
    projectId: ${COOLIFY_PROJECT_ID}
    environment: production
  - platform: dokploy
    projectId: ${DOKPLOY_PROJECT_ID}
    environment: staging
```

This is useful for:
- Blue-green deployments
- A/B testing between platforms
- Gradual migration from one platform to another

## What Claude Must Never Do

1. **Ignore user preference** - Always ask if not specified
2. **Assume platform features** - Verify feature support before claiming
3. **Force a platform** - Present both options with pros/cons if uncertain
4. **Skip verification** - Both platforms can fail; always verify deployment

## See Also

- [decision-tree.md](../docs/decision-tree.md) - Visual decision flowchart
- [failure-recovery.md](../docs/failure-recovery.md) - Platform-specific recovery steps
