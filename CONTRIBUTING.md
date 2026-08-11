# Contributing

Use the workspace only for public contributor orchestration. Implement code, tests, cases, documentation, and client changes in the canonical child repository, publish that child first, then update its Gitlink and regenerate `workspace.lock.toml` here.

Run `bin/aimora-open status`, `bin/aimora-open test`, and `bin/aimora-open verify-lock` before proposing a workspace change. Keep all four Gitlinks at the repository root, do not add nested submodules or branch-following entries, and do not add credentials, nonpublic URLs, held-out evidence, machine-specific paths, generated caches, or copies of child content.

## Contribution licence

By submitting a contribution, you certify that you have the right to provide it and agree that you retain your copyright while granting Ahmed Elkholy a perpetual, worldwide, irrevocable, nonexclusive, royalty-free right to use, reproduce, modify, distribute, sublicense, and offer the contribution under this repository's PolyForm Noncommercial terms and under separately negotiated commercial agreements. Clearly identified third-party material is accepted only with compatible written redistribution and commercial-use rights; submitting it does not override its original licence.
