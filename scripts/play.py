#!/usr/bin/env python3
"""Sends a version to Google Play, with its notes in every language, then brings back the APK Google signed.

  scripts/play.py app-release.aab production completed ProgressBar.apk

The last two words are the track and the status: `draft` leaves the last step to a human, in the Play Console.
Signs in with the credentials the environment gives (Application Default Credentials).
"""
import pathlib, sys, time

import google.auth
from google.auth.transport.requests import AuthorizedSession

PACKAGE = "com.bastlast.progressbar"
API = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACKAGE}"
STORE = pathlib.Path(__file__).resolve().parent.parent / "store"


def main(bundle, track, status, apk):
    web = AuthorizedSession(google.auth.default(scopes=["https://www.googleapis.com/auth/androidpublisher"])[0])

    def ask(method, address, **more):
        answer = web.request(method, address, timeout=300, **more)
        if not answer.ok:
            sys.exit(f"{method} {address.split('?')[0]}: {answer.status_code} {answer.text[:2000]}")
        return answer

    edit = ask("POST", f"{API}/edits", json={}).json()["id"]
    sent = ask("POST", f"{API.replace('.com/', '.com/upload/', 1)}/edits/{edit}/bundles?uploadType=media",
               data=pathlib.Path(bundle).read_bytes(), headers={"Content-Type": "application/octet-stream"}).json()
    code = sent["versionCode"]
    news = [{"language": file.parent.name, "text": file.read_text().strip()} for file in sorted(STORE.glob("*/nouveautes.txt"))]
    ask("PUT", f"{API}/edits/{edit}/tracks/{track}",
        json={"track": track, "releases": [{"versionCodes": [str(code)], "status": status, "releaseNotes": news}]})
    ask("POST", f"{API}/edits/{edit}:commit")
    print(f"version {code} sent to {track} ({status}), with notes in {len(news)} languages")

    for _ in range(20):
        made = ask("GET", f"{API}/generatedApks/{code}").json().get("generatedApks", [])
        if made and (whole := made[0].get("generatedUniversalApk")):
            pathlib.Path(apk).write_bytes(ask("GET", f"{API}/generatedApks/{code}/downloads/{whole['downloadId']}:download?alt=media").content)
            return print(f"{apk}: signed by Google")
        time.sleep(15)
    sys.exit("Google has not made the APK yet")


if __name__ == "__main__":
    main(*sys.argv[1:]) if len(sys.argv) == 5 else sys.exit(__doc__)
