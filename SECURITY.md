# Security Policy

## Reporting a vulnerability

- Submit security reports only through the [GitHub security advisory form](https://github.com/featiq/featiq-plugins/security/advisories/new).
- Do not report security issues in public GitHub issues, pull requests, or discussions.

## What to include

- **Component**: Which part of FeatIQ Context Engine is affected (launcher, `install.sh`, skills, hook, MCP server, local review page, or local store).
- **Version**: The release tag or version (for example `ctx-loop-v0.4.1`).
- **Operating system**: Your OS and architecture (macOS arm64, macOS x64, Linux arm64, or Linux x64).
- **Steps to reproduce**: Clear reproduction steps or a minimal proof of concept.
- **Impact**: What an attacker can read, modify, or execute, and what preconditions are required.

## Scope

Security reports cover:

- The `bin/ctx-loop` launcher download and SHA-256 checksum verification
- The `install.sh` terminal install script
- The plugin skills and `SessionStart` hook
- The local MCP server
- The local browser review page on `127.0.0.1`, including its one-time review link and browser session
- Secret detection and refusal before storage
- The local store and configuration under `~/.ctx-loop`

Verify is meant for a person, but an agent you gave terminal access to can open the local review page and click Verify. That is known behavior, not a vulnerability.

## Supported version

Only the latest release (`ctx-loop-v0.4.1`) is supported with security updates.
