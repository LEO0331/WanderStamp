"""Enforce the current Firebase SDK and domain import boundaries.

Conservative source-level check for Dart import/export directives, including
conditional imports. This is a convention guard, not a Dart security sandbox.
"""
from pathlib import Path, PurePosixPath
import posixpath
import re
import sys

DIRECTIVE = re.compile(r"(?m)^\s*(?:import|export)\s+([^;]+);")
URI = re.compile(r"""['"]([^'"]+)['"]""")
SDK_ALLOW = {
    "cloud_firestore": {"services/firebase_service.dart", "models/postcard.dart", "models/private_postcard.dart"},
    "cloud_functions": {"services/firebase_service.dart"},
    "firebase_auth": {"providers/auth_provider.dart"},
    "firebase_core": {"main.dart", "firebase_options.dart"},
    "firebase_app_check": {"app_check_bootstrap.dart"},
}


def violations(path, source):
    source = re.sub(r"/\*.*?\*/", "", source, flags=re.S)
    source = re.sub(r"(?m)^\s*//.*$", "", source)
    errors = []
    for directive in DIRECTIVE.findall(source):
        for uri in URI.findall(directive):
            if uri.startswith("package:"):
                package = uri.removeprefix("package:").split("/", 1)[0]
                if package in SDK_ALLOW and path not in SDK_ALLOW[package]:
                    errors.append(f"{path}: {package} must stay in its approved adapter")
                if package != "wander_stamp":
                    continue
                target = uri.removeprefix("package:wander_stamp/")
            elif ":" not in uri:
                target = posixpath.normpath(str(PurePosixPath(path).parent / uri))
            else:
                continue
            if path.startswith(("models/", "services/", "providers/")) and target.startswith(("views/", "widgets/")):
                errors.append(f"{path}: lower layer must not depend on UI: {target}")
            if (path.startswith(("views/", "widgets/")) and
                    not path.startswith("views/admin/") and
                    (target.startswith("views/admin/") or target in {"models/private_postcard.dart", "services/firebase_service.dart"})):
                errors.append(f"{path}: public UI must not import private/admin modules: {target}")
    return errors


def main():
    root = Path(__file__).resolve().parents[1] / "lib"
    errors = [
        error
        for file in sorted(root.rglob("*.dart"))
        for error in violations(file.relative_to(root).as_posix(), file.read_text(encoding="utf-8"))
    ]
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1
    print("Architecture import boundaries passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
