from __future__ import annotations

from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient


def build_secret_client(vault_url: str) -> SecretClient:
    return SecretClient(vault_url=vault_url, credential=DefaultAzureCredential())


def get_secret_value(vault_url: str, secret_name: str) -> str:
    client = build_secret_client(vault_url)
    return client.get_secret(secret_name).value