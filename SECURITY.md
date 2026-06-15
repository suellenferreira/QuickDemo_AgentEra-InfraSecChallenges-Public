# Security Policy

## Supported Versions

This repository is a demo project. Security fixes are applied on the default branch only.

## Reporting a Vulnerability

Do not open public issues for vulnerabilities.

Please report security concerns privately to the maintainers through your internal secure channel.
If you are using a public fork, contact your fork maintainers directly.

Include:
- Affected file(s) and endpoint(s)
- Reproduction steps
- Expected vs actual behavior
- Impact assessment

## Secure Defaults

- `DEMO_UNSAFE_MODE=false` is the required default.
- Never commit real credentials to this repository.
- Use `.env.example` as a template and keep `.env` local only.
