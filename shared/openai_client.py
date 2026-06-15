from __future__ import annotations

from azure.identity import DefaultAzureCredential, get_bearer_token_provider
from openai import AzureOpenAI

from shared.config import AzureOpenAISettings


AZURE_OPENAI_SCOPE = "https://ai.azure.com/.default"


def build_insecure_client(settings: AzureOpenAISettings) -> AzureOpenAI:
    if not settings.api_key:
        raise ValueError("API key is required for the insecure client.")

    return AzureOpenAI(
        azure_endpoint=settings.endpoint,
        api_version=settings.api_version,
        api_key=settings.api_key,
    )


def build_secure_client(settings: AzureOpenAISettings) -> AzureOpenAI:
    credential = DefaultAzureCredential()
    token_provider = get_bearer_token_provider(credential, AZURE_OPENAI_SCOPE)
    return AzureOpenAI(
        azure_endpoint=settings.endpoint,
        api_version=settings.api_version,
        azure_ad_token_provider=token_provider,
    )


def generate_chat_completion(client: AzureOpenAI, deployment_name: str, user_prompt: str) -> str:
    response = client.chat.completions.create(
        model=deployment_name,
        messages=[
            {"role": "system", "content": "You are a concise assistant for a security demo."},
            {"role": "user", "content": user_prompt},
        ],
        temperature=0,
    )
    return response.choices[0].message.content or ""