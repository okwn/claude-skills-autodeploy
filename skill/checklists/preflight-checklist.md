# Preflight Checklist

Use this checklist before any deployment action.

## Project Inspection

- [ ] Read `package.json` (or equivalent for language)
  - [ ] Language/framework identified
  - [ ] Package manager identified
  - [ ] Build script identified
  - [ ] Start script identified
  - [ ] Dependencies reviewed for required env vars

- [ ] Checked for Dockerfile
  - [ ] Dockerfile exists? (implies DockerfileApp kind)
  - [ ] Port identified from `EXPOSE`
  - [ ] Build args reviewed
  - [ ] Entry point reviewed

- [ ] Checked for docker-compose.yml
  - [ ] Compose file exists? (implies ComposeApp kind)
  - [ ] Services identified
  - [ ] Ports identified
  - [ ] Dependencies (depends_on) identified
  - [ ] Volumes identified

- [ ] Checked for build config
  - [ ] `nixpacks.toml` exists?
  - [ ] `Procfile` exists?
  - [ ] Custom build commands identified

- [ ] Checked for env templates
  - [ ] `.env.example` exists?
  - [ ] Required env vars listed
  - [ ] Secrets identified (passwords, keys, URLs)

## Deployment Manifest

- [ ] `deploy.intent.yaml` created
  - [ ] `apiVersion: deploy-intent/v1` set
  - [ ] `kind` matches project type
  - [ ] `metadata.name` is kebab-case
  - [ ] `source.repository` is correct
  - [ ] `source.branch` is correct
  - [ ] `runtime` section complete
  - [ ] `build` section complete (if applicable)
  - [ ] `runtimeConfig.port` matches app port

## Platform Selection

- [ ] Platform chosen (if not specified by user)
  - [ ] User preference respected
  - [ ] Existing platform config detected (if any)
  - [ ] Feature requirements matched to platform

## Environment Variables

- [ ] Non-secret env vars included in manifest
- [ ] Secrets identified with placeholders
  - [ ] `${DATABASE_URL}` placeholder set if needed
  - [ ] `${JWT_SECRET}` placeholder set if needed
  - [ ] All referenced secrets have placeholders

## Domain Configuration

- [ ] Domain specified (if provided by user)
  - [ ] FQDN format correct
  - [ ] HTTPS enabled (default: true)
- [ ] No domain specified
  - [ ] User informed of default URL

## Pre-Deployment Warnings

Before triggering deployment, Claude MUST warn about:

- [ ] Missing secrets (referenced but not in manifest)
- [ ] Unknown ports (relies on defaults)
- [ ] No health check configured
- [ ] Missing custom domain
- [ ] Build may fail (missing dependencies in Dockerfile)

## Deployment Execution

- [ ] MCP server connection verified
- [ ] Correct project selected
- [ ] Application creation successful
- [ ] Environment variables set
- [ ] Domain assigned (if configured)
- [ ] Deployment triggered
- [ ] Polling for completion started

## Post-Deployment

- [ ] Deployment status: `completed`
- [ ] Health check passed
- [ ] App responding on expected URL
- [ ] User informed of success URL
- [ ] Rollback instructions provided

## Failure Protocol

If ANY checklist item fails:

1. **Stop** - Do not proceed
2. **Report** - Inform user of what failed
3. **Diagnose** - Get logs, identify root cause
4. **Suggest** - Provide recovery options
5. **Wait** - Do not retry until user confirms

## Claude's "Never Deploy Blindly" Rules

```
❌ NEVER proceed if:
  - Project has not been inspected
  - Required secrets are missing
  - Port is unknown/assumed
  - Build command is unknown
  - Health check not configured

✅ ALWAYS verify:
  - Project files read
  - All env vars accounted for
  - Deployment succeeded
  - Health check passes
  - User informed of result
```
