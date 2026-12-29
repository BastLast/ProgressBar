#!/usr/bin/env python3
"""What the workflows need to know of a version. Used by hand too:

  scripts/release.py check              the version in the code is ready to be tagged
  scripts/release.py check v2.4.0       ... and is the one of this tag (ios-v1.0.0-12 for the iPhone)
  scripts/release.py notes v2.4.0       what CHANGELOG.md says of it
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAY = ROOT / "store"


def fail(*why):
    sys.exit("\n".join(f"error: {line}" for line in why))


def android():
    gradle = (ROOT / "app/build.gradle").read_text()
    return re.search(r"versionName = '([\d.]+)'", gradle)[1], int(re.search(r"versionCode = (\d+)", gradle)[1])


def iphone():
    project = (ROOT / "ios/ProgressBar.xcodeproj/project.pbxproj").read_text()
    names, builds = (set(re.findall(rf"{key} = ([\d.]+);", project)) for key in ("MARKETING_VERSION", "CURRENT_PROJECT_VERSION"))
    if len(names) != 1 or len(builds) != 1:
        fail(f"the iPhone project has several versions: {names} {builds}")
    return names.pop(), int(builds.pop())


def title(tag):
    phone = re.fullmatch(r"ios-v([\d.]+)-(\d+)", tag)
    return f"iPhone {phone[1]}" if phone else tag.removeprefix("v")


def notes(name):
    found = re.search(rf"^## {re.escape(name)}(?: \([^)]*\))?\n(.*?)(?=^#{{1,2}} |\Z)", (ROOT / "CHANGELOG.md").read_text(), re.S | re.M)
    if not found or not found[1].strip():
        fail(f"CHANGELOG.md says nothing of {name}")
    return found[1].strip()


def tagged():
    tags = subprocess.run(["git", "tag", "--list", "v*"], cwd=ROOT, capture_output=True, text=True).stdout.split()
    return sorted((tuple(map(int, tag[1:].split("."))) for tag in tags if re.fullmatch(r"v[\d.]+", tag)))


def check(tag=None):
    (name, code), (phone, build) = android(), iphone()
    if tag and tag not in (f"v{name}", f"ios-v{phone}-{build}"):
        fail(f"{tag} is neither v{name} (app/build.gradle) nor ios-v{phone}-{build} (the Xcode project)")
    notes(name), notes(f"iPhone {phone}")
    long = [f"{file.parent.name}: {len(text)} characters, 500 at most" for file in sorted(PLAY.glob("*/nouveautes.txt"))
            if len(text := file.read_text().strip()) > 500 or not text]
    if long:
        fail(*long)
    if tagged() and tuple(map(int, name.split("."))) < tagged()[-1]:
        fail(f"{name} is older than the last tag")
    print(f"Android {name} ({code}), iPhone {phone} ({build})")


if __name__ == "__main__":
    match sys.argv[1:]:
        case ["check"]: check()
        case ["check", tag]: check(tag)
        case ["notes", tag]: print(notes(title(tag)))
        case _: sys.exit(__doc__)
