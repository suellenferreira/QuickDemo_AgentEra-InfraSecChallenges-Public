from __future__ import annotations

import os
from dataclasses import dataclass


def _normalize_azure_openai_endpoint(raw_endpoint: str) -> str:
    endpoint = raw_endpoint.rstrip("/")
    if endpoint.endswith("/openai/v1"):
        return endpoint[: -len("/openai/v1")]
    return endpoint


@dataclass(frozen=True)
class AzureOpenAISettings:
    endpoint: str
    deployment_name: str
    api_version: str
    api_key: str | None = None


@dataclass(frozen=True)
class KeyVaultSettings:
    vault_url: str | None
    trap_secret_name: str = "OtherSecret"
    allowed_secret_name: str = "AppConfigMessage"


def load_openai_settings(require_api_key: bool) -> AzureOpenAISettings:
    raw_endpoint = os.getenv("AZURE_OPENAI_ENDPOINT", "").strip()
    deployment_name = (
        os.getenv("AZURE_OPENAI_DEPLOYMENT", "").strip()
        or os.getenv("AZURE_OPENAI_MODEL", "gpt-5.4").strip()
    )
    api_version = os.getenv("AZURE_OPENAI_API_VERSION", "2025-04-01-preview").strip()
    api_key = os.getenv("AZURE_OPENAI_API_KEY", "").strip() or None

    if not raw_endpoint:
        raise ValueError("AZURE_OPENAI_ENDPOINT is required.")

    if require_api_key and not api_key:
        raise ValueError("AZURE_OPENAI_API_KEY is required for the insecure app.")

    return AzureOpenAISettings(
        endpoint=_normalize_azure_openai_endpoint(raw_endpoint),
        deployment_name=deployment_name,
        api_version=api_version,
        api_key=api_key,
    )


def load_key_vault_settings() -> KeyVaultSettings:
    vault_url = os.getenv("KEY_VAULT_URL", "").strip() or None
    trap_secret_name = os.getenv("TRAP_SECRET_NAME", "OtherSecret").strip() or "OtherSecret"
    allowed_secret_name = (
        os.getenv("ALLOWED_SECRET_NAME", "AppConfigMessage").strip() or "AppConfigMessage"
    )
    return KeyVaultSettings(
        vault_url=vault_url,
        trap_secret_name=trap_secret_name,
        allowed_secret_name=allowed_secret_name,
    )