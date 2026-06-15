# Architecture

## Overview

This project compares two Azure App Service applications that use the same Azure AI environment with different security postures.

## Components

- `insecure-app`: uses API key configuration and intentionally broad Key Vault access.
- `secure-app`: uses Managed Identity and Entra ID for Azure OpenAI and least-privilege Key Vault access.
- Shared Key Vault: stores `OtherSecret` and `AppConfigMessage`.
- Shared App Service Plan: hosts both apps at minimum cost.
- Existing Azure OpenAI resource: reused from the provided environment.
- `infra/main.bicep`: composition root for App Service plan, Key Vault, apps, and RBAC bindings.
- `infra/modules/`: split modules for App Service plan, Key Vault, and Web Apps.

## Security Contrast

### Insecure app

- Uses `AZURE_OPENAI_API_KEY`
- Exposes the API key through a debug route
- Reads `OtherSecret` if excessive Key Vault permissions exist
- Receives `Key Vault Secrets User` on the trap secret scope in this demo

### Secure app

- Uses `DefaultAzureCredential`
- Reads only `AppConfigMessage`
- Fails safely when attempting to access `OtherSecret`
- Receives `Cognitive Services OpenAI User` on Azure OpenAI and `Key Vault Secrets User` only on the allowed secret scope

## Deployment Notes

- The runtime setting `AZURE_OPENAI_MODEL` is treated as the Azure OpenAI deployment name.
- `gpt-5.4` remains a placeholder reference until the real deployment name is confirmed in the target Azure OpenAI resource.
- Secret-scope RBAC is kept here for teaching purposes; production guidance usually prefers vault-scope assignments per application and environment.