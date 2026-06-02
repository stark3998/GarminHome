import json
import logging
import os
import secrets
import azure.functions as func
from config import (
    GOOGLE_CLIENT_ID,
    GOOGLE_CLIENT_SECRET,
    OAUTH_AUTH_URL,
    OAUTH_TOKEN_URL,
    OAUTH_SCOPES,
)
import requests

logger = logging.getLogger(__name__)

SETUP_HTML = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>GarminHome Setup</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
            max-width: 600px;
            margin: 80px auto;
            padding: 0 20px;
            background: #1a1a2e;
            color: #e0e0e0;
        }
        h1 { color: #4285F4; }
        .btn {
            display: inline-block;
            padding: 14px 28px;
            background: #4285F4;
            color: white;
            text-decoration: none;
            border-radius: 8px;
            font-size: 16px;
            margin: 20px 0;
        }
        .btn:hover { background: #3367d6; }
        .success {
            background: #1b3a1b;
            border: 1px solid #34A853;
            padding: 20px;
            border-radius: 8px;
            margin: 20px 0;
        }
        .info {
            background: #1a2744;
            border: 1px solid #4285F4;
            padding: 20px;
            border-radius: 8px;
            margin: 20px 0;
        }
        code {
            background: #2d2d44;
            padding: 4px 8px;
            border-radius: 4px;
            font-size: 14px;
            word-break: break-all;
        }
        .step { margin: 16px 0; }
        .step-number {
            display: inline-block;
            width: 28px;
            height: 28px;
            background: #4285F4;
            color: white;
            border-radius: 50%;
            text-align: center;
            line-height: 28px;
            margin-right: 8px;
        }
    </style>
</head>
<body>
    <h1>GarminHome Setup</h1>
    {content}
</body>
</html>"""


def get_setup_page(req: func.HttpRequest) -> func.HttpResponse:
    redirect_uri = _get_redirect_uri(req)

    auth_url = (
        f"{OAUTH_AUTH_URL}"
        f"?client_id={GOOGLE_CLIENT_ID}"
        f"&redirect_uri={redirect_uri}"
        f"&response_type=code"
        f"&scope={'+'.join(OAUTH_SCOPES)}"
        f"&access_type=offline"
        f"&prompt=consent"
    )

    content = f"""
    <p>Connect your Google Home account to GarminHome.</p>

    <div class="info">
        <div class="step">
            <span class="step-number">1</span>
            Click the button below to sign in with Google
        </div>
        <div class="step">
            <span class="step-number">2</span>
            Authorize GarminHome to access your smart home devices
        </div>
        <div class="step">
            <span class="step-number">3</span>
            Copy the API key to your Garmin watch app settings
        </div>
    </div>

    <a href="{auth_url}" class="btn">Sign in with Google</a>

    <p style="color: #888; font-size: 14px;">
        This will open Google's sign-in page. Your credentials are handled
        entirely by Google — they are never sent to this server.
    </p>
    """

    return func.HttpResponse(
        SETUP_HTML.format(content=content),
        mimetype="text/html",
    )


def handle_oauth_callback(req: func.HttpRequest) -> func.HttpResponse:
    code = req.params.get("code")
    error = req.params.get("error")

    if error:
        content = f'<div style="color: #EA4335;">Authorization failed: {error}</div>'
        return func.HttpResponse(
            SETUP_HTML.format(content=content),
            mimetype="text/html",
        )

    if not code:
        content = '<div style="color: #EA4335;">No authorization code received.</div>'
        return func.HttpResponse(
            SETUP_HTML.format(content=content),
            mimetype="text/html",
        )

    redirect_uri = _get_redirect_uri(req)

    try:
        resp = requests.post(OAUTH_TOKEN_URL, data={
            "client_id": GOOGLE_CLIENT_ID,
            "client_secret": GOOGLE_CLIENT_SECRET,
            "code": code,
            "grant_type": "authorization_code",
            "redirect_uri": redirect_uri,
        })
        resp.raise_for_status()
        tokens = resp.json()
    except Exception as e:
        content = f'<div style="color: #EA4335;">Token exchange failed: {e}</div>'
        return func.HttpResponse(
            SETUP_HTML.format(content=content),
            mimetype="text/html",
        )

    refresh_token = tokens.get("refresh_token", "")
    api_key = os.environ.get("API_KEY", "")

    content = f"""
    <div class="success">
        <h2 style="color: #34A853; margin-top: 0;">Setup Complete!</h2>
        <p>Your Google account has been connected successfully.</p>
    </div>

    <h3>Next Steps:</h3>

    <div class="info">
        <div class="step">
            <span class="step-number">1</span>
            <strong>Save the refresh token</strong> as the <code>GOOGLE_REFRESH_TOKEN</code>
            Azure App Setting:
            <br><br>
            <code>{refresh_token}</code>
        </div>

        <div class="step">
            <span class="step-number">2</span>
            <strong>Your API Key</strong> for the Garmin watch app settings:
            <br><br>
            <code>{api_key}</code>
        </div>

        <div class="step">
            <span class="step-number">3</span>
            Open the <strong>Garmin Connect</strong> app on your phone, go to
            GarminHome settings, and enter:
            <br>- <strong>Azure Function URL:</strong> your function app URL
            <br>- <strong>API Key:</strong> the key above
        </div>
    </div>
    """

    return func.HttpResponse(
        SETUP_HTML.format(content=content),
        mimetype="text/html",
    )


def _get_redirect_uri(req: func.HttpRequest) -> str:
    host = req.headers.get("X-Forwarded-Host", req.headers.get("Host", "localhost"))
    scheme = req.headers.get("X-Forwarded-Proto", "https")
    return f"{scheme}://{host}/api/auth/callback"
