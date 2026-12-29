#!/usr/bin/env python3
"""What the workflows need to know of a version. Used by hand too:

  scripts/release.py check              the versions in the code are ready to be sent
  scripts/release.py plan               the tags of what is to be sent, one line per store: those that do not exist yet
  scripts/release.py notes v2.4.0       what CHANGELOG.md says of it (ios-v1.0.0-12 for the iPhone)
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAY = ROOT / "store"
# On TestFlight since before the workflows sent the versions and tagged them
BY_HAND = {"ios-v1.0.0-11"}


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


def tags():
    return set(subprocess.run(["git", "tag", "--list"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split())


def number(name):
    return tuple(map(int, name.split(".")))


def check():
    (name, code), (phone, build) = android(), iphone()
    notes(name), notes(f"iPhone {phone}")
    long = [f"{file.parent.name}: {len(text)} characters of news, from 1 to 500 wanted" for file in sorted(PLAY.glob("*/nouveautes.txt"))
            if not 0 < len(text := file.read_text().strip()) <= 500]
    if long:
        fail(*long)
    last = max((number(tag[1:]) for tag in tags() if re.fullmatch(r"v[\d.]+", tag)), default=())
    if number(name) < last:
        fail(f"{name} is older than the last tag")
    print(f"Android {name} ({code}), iPhone {phone} ({build})")


def plan():
    (name, _), (phone, build), done = android(), iphone(), tags() | BY_HAND
    if not tags():
        fail("no tag here: git fetch --tags first, or everything would look new")
    for store, tag in (("android", f"v{name}"), ("iphone", f"ios-v{phone}-{build}")):
        print(f"{store}={'' if tag in done else tag}")


if __name__ == "__main__":
    match sys.argv[1:]:
        case ["check"]: check()
        case ["plan"]: plan()
        case ["notes", tag]: print(notes(title(tag)))
        case _: sys.exit(__doc__)
