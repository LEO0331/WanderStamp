"""Budget, identify and verify the exact static web release."""
import argparse
import hashlib
import io
import json
import tarfile
import time
from pathlib import Path
from urllib.parse import quote, urljoin, urlsplit
from urllib.request import Request, urlopen

MIB = 1024 * 1024
MANIFEST = "release-manifest.json"
REQUIRED = ("index.html", "flutter_bootstrap.js", "main.dart.js")
# Initial generous ceilings relative to the audit's ~13.56 MiB Pages artifact.
BUDGETS = {"raw": 80 * MIB, "gzip": 25 * MIB, "main.dart.js": 8 * MIB}


def sha(data):
    return hashlib.sha256(data).hexdigest()


def create(root, revision):
    if len(revision) != 40 or any(c not in "0123456789abcdef" for c in revision):
        raise ValueError("Expected a full Git commit SHA")
    entries = {}
    compressed = io.BytesIO()
    with tarfile.open(fileobj=compressed, mode="w:gz") as archive:
        for path in sorted(root.rglob("*")):
            if not path.is_file() or path.relative_to(root).as_posix() == MANIFEST:
                continue
            name = path.relative_to(root).as_posix()
            data = path.read_bytes()
            entries[name] = {"bytes": len(data), "sha256": sha(data)}
            archive.add(path, arcname=name, recursive=False)
    if not all(name in entries for name in REQUIRED):
        raise ValueError("Missing required Flutter release files")
    sizes = {"raw": sum(x["bytes"] for x in entries.values()),
             "gzip": len(compressed.getvalue()),
             "main.dart.js": entries["main.dart.js"]["bytes"]}
    print(json.dumps({"release_sizes": sizes, "budgets": BUDGETS}, sort_keys=True))
    for key, ceiling in BUDGETS.items():
        if sizes[key] > ceiling:
            raise ValueError(f"Release exceeds {key} budget")
    manifest = {"revision": revision, "files": entries}
    payload = (json.dumps(manifest, sort_keys=True, separators=(",", ":")) + "\n").encode()
    (root / MANIFEST).write_bytes(payload)
    return sha(payload)


def verify(fetch, revision, digest):
    raw = fetch(MANIFEST)
    if sha(raw) != digest:
        raise ValueError("Manifest hash differs from the packaged release")
    manifest = json.loads(raw)
    if manifest["revision"] != revision:
        raise ValueError("Wrong deployed revision")
    for name in REQUIRED:
        entry = manifest["files"][name]
        data = fetch(name)
        if len(data) != entry["bytes"] or sha(data) != entry["sha256"]:
            raise ValueError(f"Live asset differs: {name}")
    print(f"Verified manifest and {len(REQUIRED)} critical live assets for {revision}")


def live_fetch(base, revision):
    if urlsplit(base).scheme != "https":
        raise ValueError("Live verification requires HTTPS")
    base = base.rstrip("/") + "/"

    def fetch(name):
        url = urljoin(base, quote(name, safe="/")) + "?release=" + revision
        req = Request(url, headers={"Cache-Control": "no-cache", "Accept-Encoding": "identity"})
        with urlopen(req, timeout=30) as response:
            return response.read(BUDGETS["raw"] + 1)
    return fetch


def main():
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="action", required=True)
    build = sub.add_parser("build")
    build.add_argument("root", type=Path)
    build.add_argument("revision")
    build.add_argument("--github-output", type=Path)
    live = sub.add_parser("live")
    live.add_argument("base")
    live.add_argument("revision")
    live.add_argument("digest")
    args = parser.parse_args()
    if args.action == "build":
        digest = create(args.root, args.revision)
        if args.github_output:
            with args.github_output.open("a") as output:
                output.write(f"manifest_sha256={digest}\n")
    else:
        for attempt in range(6):
            try:
                verify(live_fetch(args.base, args.revision), args.revision, args.digest)
                return
            except (OSError, ValueError, KeyError) as exc:
                print(f"Live verification attempt {attempt + 1}: {type(exc).__name__}")
                if attempt == 5:
                    raise
                time.sleep(15)


if __name__ == "__main__":
    main()
