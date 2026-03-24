# Security Checklist

Use this checklist to ensure secure deployments.

## Secrets Management

### Before Deployment

- [ ] All secrets identified (passwords, API keys, connection strings)
- [ ] Secrets use placeholder pattern: `${SECRET_NAME}`
- [ ] No hardcoded secret values in `deploy.intent.yaml`
- [ ] Secrets stored in platform's secret storage, not in code

### Secret Detection Patterns

Look for these in project files:

```bash
# Database credentials
DATABASE_URL=postgresql://...
DB_PASSWORD=...
MONGODB_URI=...

# API keys
API_KEY=...
JWT_SECRET=...
STRIPE_KEY=...

# Auth credentials
GITHUB_TOKEN=...
AWS_ACCESS_KEY=...
AWS_SECRET_KEY=...

# Connection strings
REDIS_URL=...
MESSAGE_QUEUE_URL=...
```

### Warning Template

```
⚠️  Security Warning: Potential Secrets Detected

The following potentially sensitive values are referenced in your project:

- DATABASE_URL (found in .env.example)
- JWT_SECRET (found in config/auth.ts)

These appear to be secrets that should NOT be committed to version control.

Recommended actions:
1. Ensure these values are in your platform's secret storage
2. Use ${PLACEHOLDER} pattern in deploy.intent.yaml
3. Never commit actual secret values to git
```

## Environment Variables

### Build-time vs Runtime

- [ ] `NODE_ENV=production` set during build
- [ ] Build-time secrets marked with `isBuildTime: true`
- [ ] Runtime secrets marked with `isBuildTime: false`

### Public vs Private

- [ ] Non-secret env vars in `spec.env`
- [ ] Secret env vars in `spec.secrets` with placeholders
- [ ] No `API_KEY_ID` or similar (non-secret) in secrets

## Container Security

### Image Sources

- [ ] Use official images when possible (node:18-alpine, nginx:alpine)
- [ ] Avoid `latest` tag (use specific versions)
- [ ] Verify image integrity (if using external registries)

### Dockerfile Security

- [ ] Run as non-root user
- [ ] No secrets in Dockerfile
- [ ] Minimal base image (alpine, slim)
- [ ] No debug tools in production image

### Example: Secure Dockerfile

```dockerfile
# Build stage
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .
RUN npm run build

# Production stage
FROM node:18-alpine AS runner
WORKDIR /app
# Create non-root user
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nextjs -u 1001
# Copy only necessary files
COPY --from=builder --chown=nextjs:nodejs /app/dist ./dist
COPY --from=builder --chown=nextjs:nodejs /app/node_modules ./node_modules
USER nextjs
EXPOSE 3000
CMD ["node", "dist/index.js"]
```

## Network Security

### Domain & SSL

- [ ] HTTPS enabled for all public domains
- [ ] HTTP → HTTPS redirect configured
- [ ] HSTS enabled (if platform supports)
- [ ] Wildcard certs used carefully

### Private Services

- [ ] Internal services marked `visibility: private`
- [ ] Database ports not exposed publicly
- [ ] Internal networks used when possible

## Resource Limits

- [ ] Memory limits set to prevent DoS
- [ ] CPU limits set for fair scheduling
- [ ] No unlimited resource requests

### Example: Resource Limits

```yaml
runtimeConfig:
  resources:
    memoryLimit: 512m
    cpuLimit: "0.5"
    memoryReservation: 256m
```

## Health Checks

- [ ] Health check endpoint configured
- [ ] Health check doesn't expose sensitive info
- [ ] Appropriate intervals and timeouts set

## Rollback Configuration

- [ ] Previous deployments preserved
- [ ] Rollback procedure documented
- [ ] User knows how to rollback

```yaml
rollback:
  preservePrevious: true
  maxVersions: 5
  autoRollbackOnFailure: false  # true only if health check reliable
```

## Security Checklist Summary

```
✅ Secrets:
  [ ] Use ${PLACEHOLDER} pattern
  [ ] Stored in platform secret storage
  [ ] Never in version control

✅ Images:
  [ ] Official, minimal base
  [ ] Specific version tags
  [ ] Non-root user

✅ Network:
  [ ] HTTPS enabled
  [ ] Private services protected

✅ Resources:
  [ ] Memory limits set
  [ ] CPU limits set

✅ Health:
  [ ] Health check configured
  [ ] Doesn't leak info
```

## What Claude Must Never Do

1. **Never log secrets** - Even in error messages
2. **Never commit secrets** - To version control or manifests
3. **Never assume** - Ask about security-sensitive config
4. **Never skip warnings** - Always inform user of security concerns
