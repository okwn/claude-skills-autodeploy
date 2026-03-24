# Deploy Intent Manifest Specification

This document describes the portable deployment manifest format (`deploy.intent.yaml`) that this skill uses to drive deployment operations.

## Overview

`deploy.intent.yaml` is a platform-agnostic deployment manifest that describes how an application should be built and deployed. When present in a project, this skill reads it to provide deployment automation.

## Schema Source

The canonical schema is defined in the workspace `shared/` directory:

- **JSON Schema**: `../../shared/deploy-intent-v1.schema.json`
- **Specification**: `../../shared/SPEC.md`

## Quick Reference

### Supported `kind` Values

| Kind | Description |
|------|-------------|
| `StaticSite` | Pre-built static content |
| `SourceApp` | Source code with auto-build (nixpacks) |
| `DockerfileApp` | Custom Dockerfile build |
| `DockerImageApp` | Prebuilt container image |
| `ComposeApp` | Docker Compose stack |

### Supported `build.strategy` Values

| Strategy | Platform Mapping |
|----------|-----------------|
| `nixpacks` | Coolify/Dokploy nixpacks |
| `heroku-buildpacks` | Coolify/Dokploy heroku |
| `dockerfile` | Coolify/Dokploy dockerfile |
| `prebuilt` | Coolify/Dokploy prebuilt |

## Manifest Example

```yaml
apiVersion: deploy-intent/v1
kind: SourceApp

metadata:
  name: my-app
  description: My application
  owner: team-platform

spec:
  source:
    provider: github
    repository: owner/repo
    branch: main

  runtime:
    language: node
    version: "18"
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build
    startCommand: npm start

  runtimeConfig:
    port: 3000
    visibility: public
    healthCheck:
      type: http
      path: /health

  domains:
    - fqdn: app.example.com
      https: true

  env:
    - key: NODE_ENV
      value: production

  secrets:
    - key: DATABASE_URL
      placeholder: ${DATABASE_URL}

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
    - platform: dokploy
      projectId: ${DOKPLOY_PROJECT_ID}

  verification:
    enabled: true
    type: http
    url: https://app.example.com/health
    expectedStatus: 200
```

## How This Skill Uses the Manifest

### 1. Project Detection

When running `/deploy` without arguments, the skill searches for `deploy.intent.yaml`:

```
./deploy.intent.yaml
./.deploy.intent.yaml
./.ai/deploy.intent.yaml
```

### 2. Configuration Reading

The skill reads manifest fields to determine:
- Deployment type (`kind`)
- Build strategy (`build.strategy`)
- Required environment variables
- Secrets that need configuration
- Target platforms

### 3. Deployment Execution

Based on `spec.targets`, the skill:

1. Creates/upgrades application on target platform
2. Sets environment variables from `spec.env`
3. Registers secrets from `spec.secrets`
4. Configures domains from `spec.domains`
5. Triggers deployment
6. Runs verification from `spec.verification`

### 4. Error Handling

If manifest has issues:
- Missing required fields → error before deployment
- Invalid field values → validation error with details
- Missing secrets → prompt user to configure

## Supported Commands

```bash
# Read manifest and deploy
/deploy

# Override manifest settings
/deploy --platform coolify --env production

# Show manifest without deploying
/deploy --show

# Validate manifest
/deploy --validate
```

## Migration Notes

### v1 Schema

All v1 fields are stable. When schema evolves:
- New fields added as optional
- Migration notes provided in changelog
- Skill supports multiple schema versions

## See Also

- [Canonical Spec](../../shared/SPEC.md)
- [JSON Schema](../../shared/deploy-intent-v1.schema.json)
- [Examples](../../shared/examples/)
