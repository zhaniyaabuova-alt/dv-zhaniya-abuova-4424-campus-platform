# Accepted security exceptions

## Trivy: vulnerabilities without a fix (ignore-unfixed: true)

- Date: 2026-12-10
- Found: 47 HIGH, 0 CRITICAL in Debian system packages of the base image (PR #4).
- Reason: no fixed version was available, so we cannot upgrade these packages.
- Risk: the vulnerabilities are still in the image. The app runs as a non-root user, which lowers the risk.
- Review: rebuild the image regularly. Trivy blocks the PR as soon as a fix is available.
