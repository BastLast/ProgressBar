#!/usr/bin/env python3
"""Sends a version to Google Play, with its notes in every language, then brings back the APK Google signed.

  scripts/play.py send app-play-release.aab production completed 23 ProgressBar.apk
  scripts/play.py hello

`production` and `completed` are the track and the status: `draft` leaves the last step to a human, in the Play Console.
23 is the versionCode: one sent by hand already is not sent again, and only its APK is brought back.
`hello` only checks that Google Play lets us in, and changes nothing.
Signs in with the credentials the environment gives (Application Default Credentials).
"""
import pathlib, sys, time

import google.auth
from google.auth.transport.requests import AuthorizedSession

PACKAGE = "com.bastlast.progressbar"
API = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{PACKAGE}"
STORE = pathlib.Path(__file__).resolve().parent.parent / "store"


def ask(method, address, **more):
    answer = web.request(method, address, timeout=300, **more)
    if not answer.ok:
        sys.exit(f"{method} {address.split('?')[0]}: {answer.status_code} {answer.text[:2000]}")
    return answer


def hello():
    edit = ask("POST", f"{API}/edits", json={}).json()["id"]
    releases = ask("GET", f"{API}/edits/{edit}/tracks/production").json().get("releases", [])
    ask("DELETE", f"{API}/edits/{edit}")
    print("in production:", ", ".join(f"{release.get('name', '?')} ({release['status']})" for release in releases))


def send(bundle, track, status, code, apk):
    edit = ask("POST", f"{API}/edits", json={}).json()["id"]
    there = ask("GET", f"{API}/edits/{edit}/bundles").json().get("bundles", [])
    if int(code) in (one["versionCode"] for one in there):
        ask("DELETE", f"{API}/edits/{edit}")
        print(f"version {code} is there already: sent by hand")
        return fetch(code, apk)
    sent = ask("POST", f"{API.replace('.com/', '.com/upload/', 1)}/edits/{edit}/bundles?uploadType=media",
               data=pathlib.Path(bundle).read_bytes(), headers={"Content-Type": "application/octet-stream"}).json()
    if sent["versionCode"] != int(code):
        sys.exit(f"{bundle} holds version {sent['versionCode']}, not {code}")
    news = [{"language": file.parent.name, "text": file.read_text().strip()} for file in sorted(STORE.glob("*/nouveautes.txt"))]
    ask("PUT", f"{API}/edits/{edit}/tracks/{track}",
        json={"track": track, "releases": [{"versionCodes": [str(code)], "status": status, "releaseNotes": news}]})
    ask("POST", f"{API}/edits/{edit}:commit")
    print(f"version {code} sent to {track} ({status}), with notes in {len(news)} languages")
    fetch(code, apk)


def fetch(code, apk):
    for _ in range(20):
        made = ask("GET", f"{API}/generatedApks/{code}").json().get("generatedApks", [])
        if made and (whole := made[0].get("generatedUniversalApk")):
            pathlib.Path(apk).write_bytes(ask("GET", f"{API}/generatedApks/{code}/downloads/{whole['downloadId']}:download?alt=media").content)
            return print(f"{apk}: signed by Google")
        time.sleep(15)
    sys.exit("Google has not made the APK yet")


if __name__ == "__main__":
    order = {"hello": (hello, 0), "send": (send, 5)}.get(sys.argv[1] if len(sys.argv) > 1 else "")
    if not order or len(sys.argv) != order[1] + 2:
        sys.exit(__doc__)
    web = AuthorizedSession(google.auth.default(scopes=["https://www.googleapis.com/auth/androidpublisher"])[0])
    order[0](*sys.argv[2:])
