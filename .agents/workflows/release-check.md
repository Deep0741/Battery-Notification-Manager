---
description: Perform a pre-release Flutter quality, security, build and Git review without deploying.
---

# Release Readiness Workflow

Use Gravitas throughout this workflow.

1. Inspect Git status and current changes.
2. Check dependency and SDK requirements.
3. Run Flutter formatting checks.
4. Run flutter analyze.
5. Run relevant unit and widget tests.
6. Review the final Git diff.
7. Ask the security reviewer to inspect sensitive areas.
8. Ask the code reviewer to inspect correctness and regressions.
9. Validate the intended build configuration.
10. Prepare a release-readiness report.

Do not commit, push, tag, sign or deploy without explicit approval.

Report every command and its actual result.
