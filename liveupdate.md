Version: 19.1
Date: 2026-12-08
Title: SubUI V19.1 — SecureMode V3.0 (Zero Trust)

## Announcements
- **SecureMode V3.0 (Zero Trust):** Added `TrustEngine`, `IntegrityEngine`, `NetworkGuardian`, and `StorageGuardian` with extended diagnostics.
- **Live Updates:** Fetches `liveupdate.md` as display-only Markdown through `NetworkGuardian` allowlist and size validation.

## Release Notes
- **Zero-Trust Guardians:** Centralized URL allowlisting, path-traversal blocking, config schema validation, and diagnostic redaction.
- **Pure UI Core:** Added `MinimalMode = true` option on `CreateWindow` for zero-network, zero-filesystem rendering.
- **Compatibility & QA:** Preserved all V19.0 APIs, 6 themes, and 3 security profiles with full regression coverage.
