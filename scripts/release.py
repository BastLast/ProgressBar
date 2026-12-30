#!/usr/bin/env python3
"""What the workflows need to know of a version. Used by hand too:

  scripts/release.py check              the versions in the code are ready to be sent
  scripts/release.py plan               the tags of what is to be sent, one line per store: those that do not exist yet
  scripts/release.py iphone             the tag of the iPhone version in the code, sent or not
  scripts/release.py notes v2.4.0       what CHANGELOG.md says of it (ios-v2.4.0-12 for the iPhone)
"""
import pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAY = ROOT / "store"
# On TestFlight already, sent by hand
BY_HAND = {"ios-v1.0.0-11", "ios-v2.4.0-15"}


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
    """The version a tag is of. Both games share their numbers; the one of the build is up to each store."""
    phone = re.fullmatch(r"ios-v([\d.]+)-(\d+)", tag)
    return phone[1] if phone else tag.removeprefix("v")


def notes(name):
    found = re.search(rf"^## {re.escape(name)}(?: \([^)]*\))?\n(.*?)(?=^#{{1,2}} |\Z)", (ROOT / "CHANGELOG.md").read_text(), re.S | re.M)
    if not found or not found[1].strip():
        fail(f"CHANGELOG.md says nothing of {name}")
    return found[1].strip()


def tags():
    return set(subprocess.run(["git", "tag", "--list"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split())


def stale(tag):
    """The news, for either store, that are still, word for word, those of this tag."""
    def then(file):
        return subprocess.run(["git", "show", f"{tag}:{file.relative_to(ROOT)}"], cwd=ROOT, capture_output=True, text=True).stdout
    news = sorted(PLAY.glob("*/nouveautes.txt")) + sorted(PLAY.glob("appstore/*/whatsnew.txt"))
    return [str(file.relative_to(PLAY)) for file in news if file.read_text().strip() == then(file).strip()]


def number(name):
    return tuple(map(int, name.split(".")))


def check():
    (name, code), (phone, build) = android(), iphone()
    if name != phone:
        fail(f"Android is at {name} and the iPhone at {phone}: both games share their versions")
    notes(name)
    long = [f"{file.parent.name}: {len(text)} characters of news, from 1 to 500 wanted" for file in sorted(PLAY.glob("*/nouveautes.txt"))
            if not 0 < len(text := file.read_text().strip()) <= 500]
    if long:
        fail(*long)
    last = max((number(tag[1:]) for tag in tags() if re.fullmatch(r"v[\d.]+", tag)), default=())
    if number(name) < last:
        fail(f"{name} is older than the last tag")
    if last and number(name) > last:
        before = "v" + ".".join(map(str, last))
        if old := stale(before):
            fail(f"these files of store/ still tell the news of {before}: {', '.join(old)}")
    print(f"{name}: Android build {code}, iPhone build {build}")


def plan():
    (name, _), (phone, build), done = android(), iphone(), tags() | BY_HAND
    if not tags():
        fail("no tag here: git fetch --tags first, or everything would look new")
    for store, tag in (("android", f"v{name}"), ("iphone", f"ios-v{phone}-{build}")):
        print(f"{store}={'' if tag in done else tag}")


if __name__ == "__main__":
    # No `match` here: the Python of a Mac may be too old for it
    order, *tag = sys.argv[1:] or [""]
    if order == "check" and not tag:
        check()
    elif order == "plan" and not tag:
        plan()
    elif order == "iphone" and not tag:
        print("ios-v{}-{}".format(*iphone()))
    elif order == "notes" and len(tag) == 1:
        print(notes(title(tag[0])))
    else:
        sys.exit(__doc__)
