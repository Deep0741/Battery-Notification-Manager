---
description: Investigate, fix and regression-test a Flutter bug using a root-cause-first workflow.
---

# Bug Fix Workflow

Use Gravitas throughout this workflow.

1. Capture the exact symptoms and reproduction steps.
2. Ask the debugger to investigate the root cause.
3. Read affected source files, callers and logs.
4. Ask the architect to assess dependencies if needed.
5. Present the cause, proposed fix and file scope.
6. Wait for approval before modifying files.
7. Implement the smallest corrective change.
8. Ask QA to add or run regression tests.
9. Ask the code reviewer to inspect the diff.
10. Run final analysis and relevant tests.
11. Report evidence and any unresolved failures.

Never hide an existing test failure or invent a successful reproduction.
