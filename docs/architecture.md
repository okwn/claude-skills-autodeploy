# Claude Skill Autodeploy Architecture

## Overview

The Claude Skill Autodeploy provides deployment automation commands as a Claude Code skill. It abstracts deployment operations behind simple natural language commands.

## Component Diagram

```
┌─────────────────┐    Skill Command    ┌────────────────────────┐     MCP      ┌─────────────────┐
│  Claude Code    │─────────────────────►│  claude-skill-autodeploy │─────────────►│  coolify-mcp    │
│                 │                     │                        │              │  or dokploy-mcp │
└─────────────────┘                     └────────────────────────┘              └─────────────────┘
```

## Core Components

### 1. Skill Definition (`skill/`)

Claude Code skill manifest and command handlers:

```
skill/
├── manifest.json        # Skill metadata and commands
├── deploy.ts            # Deploy command handler
├── status.ts           # Status command handler
├── rollback.ts          # Rollback command handler
└── env.ts              # Environment management
```

### 2. Command Handlers

| Command | Description |
|---------|-------------|
| `deploy` | Deploy application to selected platform |
| `status` | Show deployment status |
| `rollback` | Rollback to previous version |
| `logs` | Show deployment logs |
| `env` | Manage environment variables |

### 3. Platform Abstraction (`src/platform/`)

Unified interface for both deployment platforms:

```typescript
interface DeploymentPlatform {
  deploy(config: DeployConfig): Promise<DeploymentResult>
  getStatus(appId: string): Promise<StatusResult>
  rollback(appId: string): Promise<RollbackResult>
  getLogs(appId: string): Promise<LogResult>
}
```

### 4. Configuration (`src/config/`)

Platform selection and credentials management:

```typescript
interface SkillConfig {
  defaultPlatform: 'coolify' | 'dokploy'
  platforms: {
    coolify: { baseUrl: string; apiKey: string }
    dokploy: { baseUrl: string; apiKey: string }
  }
}
```

## Interaction Flow

1. **User Command**: `/deploy --app my-app --platform coolify`
2. **Skill Router**: Parses command and identifies platform
3. **Platform Adapter**: Calls appropriate MCP server
4. **Result Formatting**: Formats response for Claude Code
5. **User Feedback**: Presents clear deployment status

## Multi-Platform Support

The skill supports seamless switching between platforms:

```typescript
// Platform-agnostic deployment
const result = await deploy({
  app: 'my-app',
  platform: 'coolify', // or 'dokploy'
  branch: 'main'
})
```

## State Management

- Active deployments tracked in `.deploy-state.json`
- Environment variables stored securely in platform
- No sensitive data persisted locally
