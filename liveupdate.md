Version: 19.1
Date: 2026-12-08
Title: SubUI V19.1 — SecureMode V3.0 (Zero Trust)

## Announcements
- **SecureMode V3.0 (Zero Trust):** Added `TrustEngine`, `IntegrityEngine`, `NetworkGuardian`, and `StorageGuardian` with extended diagnostics.
- **Live Updates:** Fetches `liveupdate.md` as display-only Markdown through `NetworkGuardian` allowlist and size validation.

## Release Notes
- **Zero-Trust Guardians:** Centralized URL allowlisting (with traversal/syntax rejection and structured HTTP redirect validation), strict version/cache metadata verification, path-traversal and ADS blocking wired into storage, config schema validation, and token/path diagnostic redaction.
- **Compatibility & QA:** Preserved all V19.0 APIs, 6 themes, and 3 security profiles with full adversarial and regression coverage.
