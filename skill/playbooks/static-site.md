# Static Site Deployment Playbook

This playbook guides Claude through deploying a static website.

## When to Use This Playbook

Use when project has:
- Pre-built static files (dist/, build/, _site/)
- OR Static Site Generator (Astro, Gatsby, Hugo, Eleventy)
- No server-side rendering required

## Step 1: Inspect the Project

Claude MUST read and analyze:

### Required Files

```bash
cat package.json
ls -la dist/ 2>/dev/null || ls -la build/ 2>/dev/null || echo "No dist/build dir found"
cat nixpacks.toml 2>/dev/null || echo "No nixpacks.toml"
```

### Detection Indicators

| Indicator | Static Site Generator |
|-----------|----------------------|
| `vite`, `astro`, `gatsby`, `next` in devDependencies | Vite, Astro, Gatsby, Next.js |
| `npm run build` outputs to `dist/` | Vite |
| `npm run build` outputs to `build/` | CRA, Gatsby |
| `npm run build` outputs to `_site/` | Eleventy |
| `next export` command | Next.js static |

### Analysis Output

```
Project Type: StaticSite
Framework: Vite
Output Directory: dist
Build Command: npm run build
Preview Command: npm run preview
Port: 3000 (preview server default)
```

## Step 2: Identify Requirements

### For Nixpacks Detection

Nixpacks can auto-detect and build static sites:

```toml
# nixpacks.toml (optional - nixpacks auto-detects most)
nixpacks
```

### Environment Variables

Static sites typically need:
| Variable | Description | Required |
|----------|-------------|----------|
| `VITE_API_URL` | API endpoint | If applicable |
| `VITE_APP_VERSION` | App version | Optional |

## Step 3: Generate Manifest

### Minimal Manifest (Static Site)

```yaml
apiVersion: deploy-intent/v1
kind: StaticSite

metadata:
  name: marketing-site
  description: Marketing website

spec:
  source:
    provider: github
    repository: owner/marketing-site
    branch: main

  runtime:
    language: node
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build
    startCommand: npm run preview

  runtimeConfig:
    port: 3000
    visibility: public
    healthCheck:
      type: http
      path: /
      intervalSeconds: 60
      timeoutSeconds: 10
      retries: 3
    resources:
      memoryLimit: 128m
      cpuLimit: "0.1"
    restartPolicy: unless-stopped

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}
```

### With Environment Variables and Domain

```yaml
apiVersion: deploy-intent/v1
kind: StaticSite

metadata:
  name: marketing-site
  description: Marketing website
  version: 1.0.0
  owner: frontend-team

spec:
  source:
    provider: github
    repository: owner/marketing-site
    branch: main

  runtime:
    language: node
    packageManager: npm

  build:
    strategy: nixpacks
    buildCommand: npm run build

  runtimeConfig:
    port: 3000
    visibility: public
    healthCheck:
      type: http
      path: /
      intervalSeconds: 60
      timeoutSeconds: 10
      retries: 3
    resources:
      memoryLimit: 128m
      cpuLimit: "0.1"
    restartPolicy: unless-stopped

  domains:
    - fqdn: www.example.com
      https: true
    - fqdn: example.com
      https: true
      redirectTo: www.example.com

  env:
    - key: VITE_API_URL
      value: https://api.example.com
    - key: VITE_APP_VERSION
      value: "1.0.0"

  targets:
    - platform: coolify
      projectId: ${COOLIFY_PROJECT_ID}

  verification:
    enabled: true
    type: http
    url: https://www.example.com
    expectedStatus: 200
```

## Step 4: Execute Deployment

### MCP Call Sequence

```typescript
// 1. Create static site application
const app = await server.handleToolCall('create_application_public_repo', {
  projectId: 'proj_xxx',
  name: 'marketing-site',
  repository: 'owner/marketing-site',
  branch: 'main',
  buildStrategy: 'nixpacks',
  port: 3000
})

// 2. Set environment variables
await server.handleToolCall('bulk_set_envs', {
  applicationId: app.application.id,
  envVars: [
    { key: 'VITE_API_URL', value: 'https://api.example.com' }
  ]
})

// 3. Assign domain
await server.handleToolCall('assign_domain', {
  applicationId: app.application.id,
  fqdn: 'www.example.com',
  https: true
})

// 4. Trigger deployment
const deployment = await server.handleToolCall('trigger_deploy', {
  applicationId: app.application.id
})
```

## Step 5: Verify Deployment

### Health Check

```typescript
async function verifyStaticSite(url: string) {
  try {
    const response = await fetch(url)
    const content = await response.text()

    // Check for success indicators
    const hasHtml = content.includes('<!DOCTYPE html>') || content.includes('<html')
    const hasContent = content.length > 1000

    return {
      success: response.status === 200 && hasHtml,
      status: response.status,
      htmlLength: content.length
    }
  } catch (error) {
    return { success: false, error: error.message }
  }
}
```

## Static Site vs Source App

Use `StaticSite` kind when:
- Output is pre-built HTML/CSS/JS files
- No server-side processing at runtime
- Content is static (can be served from CDN)

Use `SourceApp` kind when:
- Using Next.js with SSR
- Dynamic routes at request time
- API routes exist

## Common Static Site Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| 404 on all pages | SPA routing (need rewrites) | Configure nginx rewrites |
| Missing assets | Wrong base path | Set `base` in config |
| API calls fail | Wrong VITE_API_URL | Set correct env var |

## What Claude Must Never Do

1. **Deploy as SourceApp when it's truly static** - Wastes resources
2. **Skip SPA routing configuration** - Causes 404 errors
3. **Assume VITE_ vars aren't needed** - Ask if unsure

## Rollback Procedure

Static site rollbacks are simpler:

1. Identify previous working commit
2. Update manifest `source.commit` to that SHA
3. Trigger new deployment

Or use platform's built-in versioning if available.
