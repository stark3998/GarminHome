import json
import os


API_KEY = os.environ.get("API_KEY", "")
GOOGLE_CLIENT_ID = os.environ.get("GOOGLE_CLIENT_ID", "")
GOOGLE_CLIENT_SECRET = os.environ.get("GOOGLE_CLIENT_SECRET", "")
GOOGLE_REFRESH_TOKEN = os.environ.get("GOOGLE_REFRESH_TOKEN", "")
GOOGLE_PROJECT_ID = os.environ.get("GOOGLE_PROJECT_ID", "")

SDM_API_BASE = "https://smartdevicemanagement.googleapis.com/v1"
OAUTH_TOKEN_URL = "https://oauth2.googleapis.com/token"
OAUTH_AUTH_URL = "https://accounts.google.com/o/oauth2/auth"
OAUTH_SCOPES = ["https://www.googleapis.com/auth/sdm.service"]


def get_custom_groups():
    raw = os.environ.get("CUSTOM_GROUPS", "{}")
    try:
        return json.loads(raw)
    except json.JSONDecodeError:
        return {}
