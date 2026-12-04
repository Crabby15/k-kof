"""Fail CI unless Flutter emitted the required count of passing test cases."""

import json
import sys
from pathlib import Path


def main() -> int:
    results = Path(sys.argv[1])
    required = int(sys.argv[2])
    if not results.exists():
        print("Flutter test results file is missing; CI must remain red.")
        return 1

    passed = 0
    failed = 0
    for line in results.read_text(encoding="utf-8-sig").splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            continue
        if event.get("type") != "testDone":
            continue
        if event.get("skipped", False):
            continue
        if event.get("result") == "success":
            passed += 1
        else:
            failed += 1

    print(f"P11 test gate: {passed} passed, {failed} failed; {required} passing tests required.")
    if failed or passed < required:
        print("Build and live deployment are blocked. Fix failures and reach the required test count.")
        return 1
    print("All tests passed; build and (on V1.1 push) deployment may proceed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
