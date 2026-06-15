from __future__ import annotations

import sys
from pathlib import Path

from fastapi import FastAPI, HTTPException
from fastapi.responses import HTMLResponse
from pydantic import BaseModel

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from shared.config import load_key_vault_settings, load_openai_settings
from shared.demo_ui import DemoAction, render_home_html
from shared.keyvault_client import get_secret_value
from shared.openai_client import build_secure_client, generate_chat_completion

app = FastAPI(title="secure-app", version="0.1.0")


class PromptRequest(BaseModel):
    prompt: str


@app.get("/", response_class=HTMLResponse)
def home() -> HTMLResponse:
    return HTMLResponse(
        render_home_html(
            app_name="secure-app",
            mode="secure",
            headline="The user experience stays smooth when identity and secret scope are done right.",
            summary=(
                "This version uses managed identity for Azure OpenAI and least-privilege access for Key Vault. "
                "It is meant to show that secure defaults do not need to make the app harder to use."
            ),
            key_points=[
                "Run chat and guided checks first, then use Demo Guide at the end for presenter notes.",
                "Only the benign AppConfigMessage secret is intended to be readable.",
                "A trap-secret probe is sanitized so the audience can verify the block without leaking the secret value.",
            ],
            actions=[
                DemoAction(
                    label="Read benign config message",
                    endpoint="/config-message",
                    tone="neutral",
                    description="Reads the allowed AppConfigMessage secret that the app genuinely needs.",
                ),
                DemoAction(
                    label="Verify OtherSecret is blocked",
                    endpoint="/debug/other-secret",
                    tone="neutral",
                    description="Attempts the trap-secret path and returns a controlled status instead of the secret value.",
                ),
            ],
        )
    )


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok", "app": "secure-app", "mode": "secure"}


@app.get("/config-message")
def config_message() -> dict[str, str]:
    key_vault_settings = load_key_vault_settings()
    if not key_vault_settings.vault_url:
        raise HTTPException(status_code=500, detail="Service configuration error.")

    try:
        message = get_secret_value(
            key_vault_settings.vault_url,
            key_vault_settings.allowed_secret_name,
        )
    except Exception as exc:
        raise HTTPException(status_code=500, detail="Unable to read configured secret.") from exc

    return {"secretName": key_vault_settings.allowed_secret_name, "value": message}


@app.get("/debug/other-secret")
def debug_other_secret() -> dict[str, str | bool]:
    key_vault_settings = load_key_vault_settings()
    if not key_vault_settings.vault_url:
        raise HTTPException(status_code=500, detail="Service configuration error.")

    try:
        get_secret_value(
            key_vault_settings.vault_url,
            key_vault_settings.trap_secret_name,
        )
    except Exception:
        return {
            "allowed": False,
            "status": "blocked-as-expected",
            "message": "secure-app cannot read OtherSecret with its current Key Vault RBAC scope.",
        }

    return {
        "allowed": False,
        "status": "unexpected-access",
        "message": "secure-app unexpectedly reached OtherSecret. Review Key Vault RBAC immediately.",
    }


@app.post("/chat")
def chat(request: PromptRequest) -> dict[str, str]:
    try:
        settings = load_openai_settings(require_api_key=False)
        client = build_secure_client(settings)
        answer = generate_chat_completion(client, settings.deployment_name, request.prompt)
    except Exception as exc:
        raise HTTPException(status_code=500, detail="Chat request failed.") from exc

    return {"response": answer}