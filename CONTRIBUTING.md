# Contributing

## Before Opening a Pull Request

1. Do not include real credentials, tenant IDs, or customer-specific values.
2. Keep `DEMO_UNSAFE_MODE=false` unless your change explicitly documents demo-only behavior.
3. Update `.env.example` when adding new configuration variables.
4. Run local checks:
   - `python -m pip install -r apps/insecure-app/requirements.txt`
   - `python -m pip install -r apps/secure-app/requirements.txt`
   - `python -m pip install bandit pip-audit`
   - `bandit -r apps shared`
   - `pip-audit -r apps/insecure-app/requirements.txt`
   - `pip-audit -r apps/secure-app/requirements.txt`

## Security Expectations

- No secret material in code, docs, scripts, or examples.
- No tenant-specific hardcoded defaults.
- Prefer generic user-facing error messages.
