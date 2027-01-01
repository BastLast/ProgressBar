#!/usr/bin/env python3
"""Refuses a HARDCORE lot that changes the game itself: python3 scripts/hard-check.py [base, level-editor by default]

In the diff of each level, a number that goes must come back in the same file as it was, or as the first argument of
hard(: `gain = 9` may become `gain = hard(9, 7)`. And no test of the game itself may change. What is refused is printed;
a number that is right to go, as one said twice and now once, is let through by `hard-check: 5` in a comment of a new line.
"""
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEVELS = ('ios/ProgressBar/Levels/', 'app/src/main/java/com/bastlast/progressbar/levels/')
TESTS = ('ios/ProgressBarTests/', 'ios/ProgressBarUITests/', 'app/src/androidTest', 'app/src/test/')
# Not levels: the common part of all, and what is only for the hard mode
COMMON = ('levels/Level.kt', 'levels/Scene.kt', 'levels/Levels.kt', 'Levels/Hard/', 'levels/hard/')
NUMBER = re.compile(r'(?<![\w.])\d[\d_]*(?:\.\d+)?')


def git(*arguments):
    return subprocess.run(['git', *arguments], cwd=ROOT, capture_output=True, text=True, check=True).stdout


def code(line):
    """Without its comments nor its texts."""
    line = re.sub(r'"(?:\\.|[^"\\])*"', '""', line)
    return re.sub(r'//.*|/\*.*?\*/|^\s*\*.*', '', line)


def value(number):
    return float(number.replace('_', ''))


def without_hard(text):
    """The added lines as the game itself reads them: hard(9, 7) is 9."""
    found = []
    while True:
        start = re.search(r'\bhard\(', text)
        if not start:
            return text + ' '.join(found)
        depth, end, comma = 1, start.end(), None
        while end < len(text) and depth:
            if text[end] == ',' and depth == 1 and comma is None:
                comma = end
            depth += {'(': 1, '[': 1, ')': -1, ']': -1}.get(text[end], 0)
            end += 1
        found.append(' ' + text[start.end():comma if comma else end])
        text = text[:start.start()] + ' ' + text[end:]


def check_level(path, base):
    removed, added = [], []
    for line in git('diff', '-U0', base, '--', path).splitlines():
        if line.startswith(('---', '+++')):
            continue
        allowed = re.search(r'hard-check: ([\d., ]+)', line)
        if allowed and line.startswith('+'):
            added.append(allowed[1])
        if line.startswith('-'):
            removed.append(code(line[1:]))
        elif line.startswith('+'):
            added.append(code(line[1:]))
    gone = Counter(value(n) for line in removed for n in NUMBER.findall(line))
    back = Counter(value(n) for n in NUMBER.findall(without_hard('\n'.join(added))))
    lost = gone - back
    return [f'{path}: {number:g} is no longer there' + next((f' (was: {line.strip()})' for line in removed if number in map(value, NUMBER.findall(line))), '') for number in sorted(lost)]


def main():
    base = git('merge-base', sys.argv[1] if len(sys.argv) > 1 else 'level-editor', 'HEAD').strip()
    wrong = []
    for line in git('diff', '--name-status', base).splitlines():
        state, *paths = line.split('\t')
        path = paths[-1]
        if path.startswith(TESTS) and '/hard/' not in path.lower() and state != 'A':
            wrong.append(f'{path}: a test of the game itself may not change')
        elif state == 'D' and path.startswith(LEVELS):
            wrong.append(f'{path}: is gone')
        elif path.startswith(LEVELS) and state != 'A' and not any(common in path for common in COMMON):
            wrong += check_level(path, base)
    print('\n'.join(wrong) or 'The game itself has not changed.')
    sys.exit(bool(wrong))


if __name__ == '__main__':
    main()
