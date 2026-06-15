from __future__ import annotations

import html
import json
from dataclasses import asdict, dataclass


@dataclass(frozen=True)
class DemoAction:
    label: str
    endpoint: str
    method: str = "GET"
    prompt: str | None = None
    tone: str = "neutral"
    description: str = ""


def render_home_html(
    *,
    app_name: str,
    mode: str,
    headline: str,
    summary: str,
    key_points: list[str],
    actions: list[DemoAction],
) -> str:
    escaped_points = "".join(
        f"<li>{html.escape(point)}</li>" for point in key_points
    )
    actions_json = json.dumps([asdict(action) for action in actions])
    mode_class = "secure" if mode == "secure" else "insecure"
    badge_text = "Managed Identity + least privilege" if mode == "secure" else "Static credential + broad access"
    accent_text = "What good looks like" if mode == "secure" else "What can go wrong"
    spotlight_title = "Current demo path" if mode == "secure" else "Current risk path"
    presenter_checks = [
        "Open this screen and summarize the identity model before clicking anything.",
        "Run the chat flow first so the audience sees both apps are functional.",
        "Use the guided checks to prove the difference in secret exposure and Key Vault reach.",
        "End by contrasting blast radius: recoverable credential versus constrained identity.",
    ]
    presenter_checks_html = "".join(
        f'<li><span class="check-index">{index}</span><span>{html.escape(item)}</span></li>'
        for index, item in enumerate(presenter_checks, start=1)
    )
    presenter_checks_menu_html = "".join(
      f'<li><span class="guide-index">{index}</span><span>{html.escape(item)}</span></li>'
      for index, item in enumerate(presenter_checks, start=1)
    )
    comparison_cards = "".join(
        [
            f'''<article class="compare-card {'active' if mode == 'insecure' else ''}">
              <div class="compare-topline">
                <span class="compare-label danger">Insecure app</span>
                <span class="risk-badge high">High risk</span>
              </div>
              <h3>Static secrets are recoverable.</h3>
              <p>The app stores an Azure OpenAI API key in configuration and can reach the trap secret when broad RBAC is present.</p>
              <ul>
                <li>Debug endpoint can reveal the API key directly.</li>
                <li>Key Vault permissions exceed the app's real need.</li>
                <li>Compromise impact is immediate and easy to demonstrate.</li>
              </ul>
            </article>''',
            f'''<article class="compare-card {'active' if mode == 'secure' else ''}">
              <div class="compare-topline">
                <span class="compare-label safe">Secure app</span>
                <span class="risk-badge low">Lower risk</span>
              </div>
              <h3>Identity is delegated and scoped.</h3>
              <p>The app uses managed identity for Azure OpenAI and only the benign Key Vault secret should be reachable.</p>
              <ul>
                <li>No static Azure OpenAI key needs to be exposed or rotated here.</li>
                <li>Trap-secret access is expected to fail in a controlled way.</li>
                <li>User-facing chat still works without relaxing privilege boundaries.</li>
              </ul>
            </article>''',
        ]
    )

    return f"""<!DOCTYPE html>
<html lang=\"en\">
<head>
  <meta charset=\"utf-8\" />
  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\" />
  <title>{html.escape(app_name)}</title>
  <style>
    :root {{
      --bg: #f6efe4;
      --panel: rgba(255, 251, 245, 0.9);
      --ink: #182126;
      --muted: #57636d;
      --line: rgba(24, 33, 38, 0.12);
      --shadow: 0 24px 60px rgba(24, 33, 38, 0.14);
      --secure: #1f6f50;
      --secure-soft: #dff4e8;
      --insecure: #b13f22;
      --insecure-soft: #ffe3d6;
      --neutral: #244e79;
      --neutral-soft: #ddefff;
      --warning: #7a4b00;
      --warning-soft: #fff1cc;
      --font-display: 'Aptos Display', 'Segoe UI', sans-serif;
      --font-body: 'Aptos', 'Segoe UI', sans-serif;
    }}
    * {{ box-sizing: border-box; }}
    body {{
      margin: 0;
      font-family: var(--font-body);
      color: var(--ink);
      background:
        radial-gradient(circle at top left, rgba(255,255,255,0.95), transparent 28%),
        radial-gradient(circle at right 15%, rgba(255,255,255,0.45), transparent 20%),
        linear-gradient(135deg, #f7f0e5 0%, #eadfd3 40%, #f2eee8 100%);
      min-height: 100vh;
    }}
    body.{mode_class} {{
      background:
        radial-gradient(circle at top left, rgba(255,255,255,0.9), transparent 28%),
        radial-gradient(circle at right 15%, rgba(223,244,232,0.75), transparent 24%),
        linear-gradient(135deg, #edf7f1 0%, #dfeee4 35%, #f5f1e9 100%);
    }}
    body.insecure {{
      background:
        radial-gradient(circle at top left, rgba(255,255,255,0.9), transparent 28%),
        radial-gradient(circle at right 15%, rgba(255,227,214,0.75), transparent 24%),
        linear-gradient(135deg, #fff1e8 0%, #f7ddd0 35%, #f5ede7 100%);
    }}
    .shell {{
      max-width: 1180px;
      margin: 0 auto;
      padding: 28px 20px 40px;
    }}
    .hero {{
      display: grid;
      grid-template-columns: 1.25fr 0.95fr;
      gap: 22px;
      align-items: stretch;
    }}
    .panel {{
      background: var(--panel);
      border: 1px solid var(--line);
      border-radius: 24px;
      box-shadow: var(--shadow);
      backdrop-filter: blur(14px);
    }}
    .hero-copy {{
      padding: 30px;
      position: relative;
      overflow: hidden;
    }}
    .hero-copy::after {{
      content: '';
      position: absolute;
      width: 220px;
      height: 220px;
      right: -70px;
      top: -70px;
      border-radius: 50%;
      background: {"rgba(31, 111, 80, 0.12)" if mode == "secure" else "rgba(177, 63, 34, 0.12)"};
    }}
    .eyebrow {{
      display: inline-flex;
      align-items: center;
      gap: 10px;
      padding: 8px 14px;
      border-radius: 999px;
      background: {"var(--secure-soft)" if mode == "secure" else "var(--insecure-soft)"};
      color: {"var(--secure)" if mode == "secure" else "var(--insecure)"};
      font-size: 13px;
      font-weight: 700;
      letter-spacing: 0.04em;
      text-transform: uppercase;
    }}
    h1 {{
      font-family: var(--font-display);
      font-size: clamp(2rem, 4vw, 4rem);
      line-height: 0.95;
      margin: 18px 0 14px;
      max-width: 12ch;
    }}
    .summary {{
      max-width: 56ch;
      color: var(--muted);
      font-size: 1.05rem;
      line-height: 1.6;
      margin: 0 0 22px;
    }}
    .metrics {{
      display: grid;
      grid-template-columns: repeat(3, minmax(0, 1fr));
      gap: 12px;
      position: relative;
      z-index: 1;
    }}
    .metric {{
      border-radius: 18px;
      padding: 16px;
      background: rgba(255,255,255,0.7);
      border: 1px solid var(--line);
    }}
    .metric strong {{
      display: block;
      font-size: 0.8rem;
      letter-spacing: 0.05em;
      text-transform: uppercase;
      color: var(--muted);
      margin-bottom: 8px;
    }}
    .metric span {{
      font-size: 1rem;
      font-weight: 700;
    }}
    .hero-side {{
      padding: 24px;
      display: flex;
      flex-direction: column;
      gap: 16px;
      justify-content: space-between;
    }}
    .hero-side h2, .section h2 {{
      margin: 0 0 10px;
      font-family: var(--font-display);
      font-size: 1.2rem;
    }}
    .hero-side p, .section p {{
      margin: 0;
      color: var(--muted);
      line-height: 1.6;
    }}
    .hero-side ul {{
      margin: 14px 0 0;
      padding-left: 18px;
      color: var(--ink);
      line-height: 1.6;
    }}
    .layout {{
      display: grid;
      grid-template-columns: 1.15fr 0.85fr;
      gap: 22px;
      margin-top: 22px;
    }}
    .section {{ padding: 24px; }}
    .chat-box {{
      display: grid;
      gap: 14px;
    }}
    textarea {{
      width: 100%;
      min-height: 150px;
      border-radius: 18px;
      border: 1px solid var(--line);
      padding: 16px 18px;
      font: inherit;
      color: var(--ink);
      background: rgba(255,255,255,0.9);
      resize: vertical;
    }}
    .button-row {{
      display: flex;
      flex-wrap: wrap;
      gap: 10px;
    }}
    button {{
      appearance: none;
      border: 0;
      border-radius: 999px;
      padding: 12px 18px;
      font: inherit;
      font-weight: 700;
      cursor: pointer;
      transition: transform 120ms ease, opacity 120ms ease;
    }}
    button:hover {{ transform: translateY(-1px); }}
    button.primary {{
      background: {"var(--secure)" if mode == "secure" else "var(--insecure)"};
      color: white;
    }}
    button.neutral {{ background: var(--neutral-soft); color: var(--neutral); }}
    button.warning {{ background: var(--warning-soft); color: var(--warning); }}
    .action-grid {{
      display: grid;
      gap: 12px;
      margin-top: 16px;
    }}
    .action-card {{
      padding: 16px;
      border-radius: 18px;
      border: 1px solid var(--line);
      background: rgba(255,255,255,0.76);
    }}
    .action-card h3 {{ margin: 0 0 8px; font-size: 1rem; }}
    .action-card p {{ margin: 0 0 12px; font-size: 0.95rem; }}
    .comparison-layout {{
      display: grid;
      grid-template-columns: 1.1fr 0.9fr;
      gap: 22px;
      margin-top: 22px;
    }}
    .comparison-grid {{
      display: grid;
      grid-template-columns: repeat(2, minmax(0, 1fr));
      gap: 14px;
      margin-top: 14px;
    }}
    .compare-card {{
      padding: 18px;
      border-radius: 20px;
      border: 1px solid var(--line);
      background: rgba(255,255,255,0.72);
      opacity: 0.82;
    }}
    .compare-card.active {{
      opacity: 1;
      box-shadow: inset 0 0 0 2px {"rgba(31, 111, 80, 0.24)" if mode == "secure" else "rgba(177, 63, 34, 0.24)"};
      transform: translateY(-1px);
    }}
    .compare-card h3 {{ margin: 14px 0 8px; font-size: 1.05rem; }}
    .compare-card ul {{ margin: 12px 0 0; padding-left: 18px; line-height: 1.55; }}
    .compare-topline {{
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      flex-wrap: wrap;
    }}
    .compare-label, .risk-badge {{
      display: inline-flex;
      align-items: center;
      padding: 7px 11px;
      border-radius: 999px;
      font-size: 0.78rem;
      font-weight: 700;
      letter-spacing: 0.04em;
      text-transform: uppercase;
    }}
    .compare-label.safe {{ background: var(--secure-soft); color: var(--secure); }}
    .compare-label.danger {{ background: var(--insecure-soft); color: var(--insecure); }}
    .risk-badge.high {{ background: #fee2d8; color: #96351e; }}
    .risk-badge.low {{ background: #ddf4e7; color: #1c684b; }}
    .spotlight-note {{
      margin-top: 14px;
      padding: 14px 16px;
      border-radius: 18px;
      background: rgba(255,255,255,0.76);
      border: 1px solid var(--line);
    }}
    .spotlight-note strong {{ display: block; margin-bottom: 6px; }}
    .checklist {{
      list-style: none;
      margin: 14px 0 0;
      padding: 0;
      display: grid;
      gap: 10px;
    }}
    .checklist li {{
      display: grid;
      grid-template-columns: 30px 1fr;
      gap: 12px;
      align-items: start;
      padding: 12px 14px;
      border-radius: 16px;
      background: rgba(255,255,255,0.78);
      border: 1px solid var(--line);
    }}
    .check-index {{
      display: inline-flex;
      width: 30px;
      height: 30px;
      align-items: center;
      justify-content: center;
      border-radius: 50%;
      font-weight: 700;
      color: white;
      background: {"var(--secure)" if mode == "secure" else "var(--insecure)"};
    }}
    .result {{
      border-radius: 18px;
      border: 1px solid var(--line);
      background: #132029;
      color: #eef6fb;
      padding: 16px;
      min-height: 180px;
      white-space: pre-wrap;
      overflow: auto;
      font-family: Consolas, 'Courier New', monospace;
      font-size: 0.92rem;
      line-height: 1.5;
    }}
    .result-panel {{
      margin-top: 22px;
    }}
    .guide-menu {{
      margin-top: 22px;
    }}
    .guide-menu details {{
      border-radius: 18px;
      border: 1px solid var(--line);
      background: rgba(255,255,255,0.76);
      padding: 12px 14px;
    }}
    .guide-menu summary {{
      cursor: pointer;
      font-weight: 700;
      list-style: none;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
    }}
    .guide-menu summary::-webkit-details-marker {{
      display: none;
    }}
    .guide-menu summary::after {{
      content: 'Open';
      font-size: 0.82rem;
      padding: 5px 10px;
      border-radius: 999px;
      color: var(--muted);
      background: rgba(255,255,255,0.9);
      border: 1px solid var(--line);
    }}
    .guide-menu details[open] summary::after {{
      content: 'Close';
    }}
    .guide-content {{
      margin-top: 14px;
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 14px;
    }}
    .guide-block {{
      padding: 14px;
      border-radius: 14px;
      border: 1px solid var(--line);
      background: rgba(255,255,255,0.7);
    }}
    .guide-block h3 {{
      margin: 0 0 8px;
      font-size: 1rem;
      font-family: var(--font-display);
    }}
    .guide-block ul {{
      margin: 0;
      padding-left: 18px;
      line-height: 1.55;
    }}
    .guide-block ol {{
      margin: 0;
      padding-left: 0;
      list-style: none;
      display: grid;
      gap: 8px;
    }}
    .guide-block ol li {{
      display: grid;
      grid-template-columns: 26px 1fr;
      gap: 10px;
      align-items: start;
      padding: 8px 10px;
      border-radius: 12px;
      background: rgba(255,255,255,0.8);
      border: 1px solid var(--line);
    }}
    .guide-index {{
      display: inline-flex;
      width: 26px;
      height: 26px;
      align-items: center;
      justify-content: center;
      border-radius: 50%;
      font-weight: 700;
      color: white;
      background: {"var(--secure)" if mode == "secure" else "var(--insecure)"};
    }}
    .status {{
      display: inline-flex;
      align-items: center;
      gap: 8px;
      font-size: 0.9rem;
      color: var(--muted);
    }}
    .status-dot {{
      width: 10px;
      height: 10px;
      border-radius: 50%;
      background: {"var(--secure)" if mode == "secure" else "var(--insecure)"};
      box-shadow: 0 0 0 5px {"rgba(31, 111, 80, 0.15)" if mode == "secure" else "rgba(177, 63, 34, 0.15)"};
    }}
    .presenter-toggle {{
      margin-top: 12px;
      width: fit-content;
    }}
    .presenter .guide-menu details {{
      box-shadow: inset 0 0 0 2px {"rgba(31, 111, 80, 0.24)" if mode == "secure" else "rgba(177, 63, 34, 0.24)"};
    }}
    .footer-note {{
      margin-top: 18px;
      font-size: 0.92rem;
      color: var(--muted);
    }}
    @media (max-width: 960px) {{
      .hero, .layout, .comparison-layout, .comparison-grid {{ grid-template-columns: 1fr; }}
      .guide-content {{ grid-template-columns: 1fr; }}
      .metrics {{ grid-template-columns: 1fr; }}
      .shell {{ padding: 18px 14px 28px; }}
      .hero-copy, .hero-side, .section {{ padding: 20px; }}
    }}
  </style>
</head>
<body class=\"{mode_class}\">
  <main class=\"shell\">
    <section class=\"hero\">
      <div class=\"panel hero-copy\">
        <div class=\"eyebrow\">{html.escape(app_name)} · {html.escape(accent_text)}</div>
        <h1>{html.escape(headline)}</h1>
        <p class=\"summary\">{html.escape(summary)}</p>
        <div class=\"metrics\">
          <div class=\"metric\">
            <strong>Identity pattern</strong>
            <span>{html.escape(badge_text)}</span>
          </div>
          <div class=\"metric\">
            <strong>OpenAI auth</strong>
            <span>{'Entra ID token flow' if mode == 'secure' else 'API key in app settings'}</span>
          </div>
          <div class=\"metric\">
            <strong>Key Vault scope</strong>
            <span>{'Single benign secret' if mode == 'secure' else 'Broad secret exposure'}</span>
          </div>
        </div>
      </div>
      <aside class=\"panel hero-side\">
        <div>
          <h2>Quick orientation</h2>
          <p>This view prioritizes fast demo interaction. Run chat and checks first, then open the demo guide at the bottom when you need presenter notes.</p>
          <ul>
            <li>Chat and guided checks are side-by-side for quick toggling.</li>
            <li>Live result is positioned immediately below these controls.</li>
            <li>Demo focus and walkthrough steps are collapsed by default at the end.</li>
          </ul>
        </div>
        <div>
          <div class=\"status\"><span class=\"status-dot\"></span>Browser-ready experience for live demo</div>
          <div class=\"presenter-toggle\">
            <button id=\"presenter-toggle\" class=\"neutral\" type=\"button\" aria-pressed=\"false\">Presenter mode: Off</button>
          </div>
          <p class=\"footer-note\">Use the guided actions below to show what the app can do, then contrast the results between the insecure and secure implementations.</p>
        </div>
      </aside>
    </section>

    <section class=\"layout\">
      <div class=\"panel section\">
        <h2>AI interaction</h2>
        <p>Send a prompt to the deployed Azure OpenAI integration and show the runtime behavior directly from the browser.</p>
        <div class=\"chat-box\">
          <label for=\"prompt\">Prompt for the demo</label>
          <textarea id=\"prompt\">Explain in 3 short bullets why identity and secret scoping matter in Azure-hosted AI apps.</textarea>
          <div class=\"button-row\">
            <button id=\"chat-button\" class=\"primary\">Run chat demo</button>
          </div>
        </div>
      </div>

      <div class=\"panel section\">
        <h2>Guided checks</h2>
        <p>Each action below is tailored to this scenario so the audience can immediately see the security impact.</p>
        <div id=\"actions\" class=\"action-grid\"></div>
      </div>
    </section>

    <section class=\"panel section result-panel\">
      <h2>Live result</h2>
      <p>The response area shows formatted JSON or sanitized errors from the app. This keeps the output close to chat and action triggers during the live demo.</p>
      <pre id=\"result\" class=\"result\">Ready. Pick an action to start the walkthrough.</pre>
    </section>

    <section class=\"comparison-layout\">
      <div class=\"panel section\">
        <h2>Compare both paths</h2>
        <p>Use this side-by-side framing while switching between the two apps. The active card mirrors the app currently open in the browser.</p>
        <div class=\"comparison-grid\">{comparison_cards}</div>
        <div class=\"spotlight-note\">
          <strong>{html.escape(spotlight_title)}</strong>
          <span>{'Show the exposed key or trap secret to make the weakness visible.' if mode == 'insecure' else 'Show that the app remains functional while the trap secret stays blocked.'}</span>
        </div>
      </div>

      <div class=\"panel section\">
        <h2>Comparison notes</h2>
        <p>Use this area for live narration while switching pages. Detailed demo focus and walkthrough steps stay in the bottom demo guide menu.</p>
        <div class=\"spotlight-note\">
          <strong>What to call out live</strong>
          <span>{'This app can function while still exposing risky behaviors and overreaching access.' if mode == 'insecure' else 'This app preserves functionality while keeping identity and secret access tightly scoped.'}</span>
        </div>
      </div>
    </section>

    <section class=\"panel section guide-menu\">
      <h2>Demo guide</h2>
      <p>Open this menu only when you need speaking notes or step-by-step focus cues.</p>
      <details>
        <summary>Demo focus and walkthrough steps</summary>
        <div class=\"guide-content\">
          <article class=\"guide-block\">
            <h3>Demo focus</h3>
            <ul>{escaped_points}</ul>
          </article>
          <article class=\"guide-block\">
            <h3>Walkthrough steps</h3>
            <ol>{presenter_checks_menu_html}</ol>
          </article>
        </div>
      </details>
    </section>
  </main>

  <script>
    const actions = {actions_json};
    const resultElement = document.getElementById('result');
    const promptElement = document.getElementById('prompt');
    const actionsElement = document.getElementById('actions');
    const presenterToggle = document.getElementById('presenter-toggle');
    const guideDetails = document.querySelector('.guide-menu details');

    function renderOutput(label, payload) {{
      const body = typeof payload === 'string' ? payload : JSON.stringify(payload, null, 2);
      resultElement.textContent = `[${{label}}]\n${{body}}`;
    }}

    async function invokeAction(action) {{
      renderOutput(action.label, 'Running...');
      const options = {{ method: action.method, headers: {{ 'Content-Type': 'application/json' }} }};
      if (action.method === 'POST') {{
        options.body = JSON.stringify({{ prompt: action.prompt || promptElement.value.trim() }});
      }}

      try {{
        const response = await fetch(action.endpoint, options);
        const contentType = response.headers.get('content-type') || '';
        const payload = contentType.includes('application/json') ? await response.json() : await response.text();
        renderOutput(action.label, payload);
      }} catch (error) {{
        renderOutput(action.label, {{ error: String(error) }});
      }}
    }}

    function setPresenterMode(enabled) {{
      document.body.classList.toggle('presenter', enabled);
      if (enabled) {{
        guideDetails.setAttribute('open', 'open');
      }} else {{
        guideDetails.removeAttribute('open');
      }}

      presenterToggle.textContent = `Presenter mode: ${{enabled ? 'On' : 'Off'}}`;
      presenterToggle.setAttribute('aria-pressed', enabled ? 'true' : 'false');

      const params = new URLSearchParams(window.location.search);
      if (enabled) {{
        params.set('presenter', '1');
      }} else {{
        params.delete('presenter');
      }}

      const query = params.toString();
      const nextUrl = `${{window.location.pathname}}${{query ? `?${{query}}` : ''}}${{window.location.hash}}`;
      window.history.replaceState(null, '', nextUrl);
    }}

    presenterToggle.addEventListener('click', () => {{
      const enabled = presenterToggle.getAttribute('aria-pressed') !== 'true';
      setPresenterMode(enabled);
    }});

    const presenterQuery = (new URLSearchParams(window.location.search).get('presenter') || '').toLowerCase();
    const presenterEnabled = ['1', 'true', 'yes', 'on'].includes(presenterQuery);
    setPresenterMode(presenterEnabled);

    document.getElementById('chat-button').addEventListener('click', () => {{
      invokeAction({{ label: 'Chat', endpoint: '/chat', method: 'POST', prompt: promptElement.value.trim() }});
    }});

    for (const action of actions) {{
      const card = document.createElement('div');
      card.className = 'action-card';
      card.innerHTML = `<h3>${{action.label}}</h3><p>${{action.description}}</p>`;
      const button = document.createElement('button');
      button.className = action.tone === 'warning' ? 'warning' : 'neutral';
      button.textContent = action.label;
      button.addEventListener('click', () => invokeAction(action));
      card.appendChild(button);
      actionsElement.appendChild(card);
    }}
  </script>
</body>
</html>
"""
