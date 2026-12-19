"""Run the inventory scorer locally and record hashes of the exact inputs used."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile


def digest(data):
    return hashlib.sha256(data).hexdigest()


def json_object(data):
    def unique(pairs):
        result = dict(pairs)
        if len(result) != len(pairs):
            raise ValueError("duplicate JSON field")
        return result
    result = json.loads(data, object_pairs_hook=unique)
    if not isinstance(result, dict):
        raise ValueError("expected a JSON object")
    return result


def score(args):
    inputs = {name: getattr(args, name).read_bytes()
              for name in ("questions", "predictions", "receipt", "scorer")}
    hashes = {name: digest(data) for name, data in inputs.items()}
    receipt = json_object(inputs["receipt"])
    for name in ("questions", "predictions"):
        if receipt.get(name + "_sha256") != hashes[name]:
            raise ValueError(name + " does not match the freeze receipt")
    revision = receipt.get("predictor_revision")
    if not isinstance(revision, str) or not revision.strip():
        raise ValueError("freeze receipt has no predictor revision")
    manifest = None
    if args.manifest:
        inputs["manifest"] = args.manifest.read_bytes()
        manifest = json_object(inputs["manifest"])
        for field, expected in (("revision", revision), ("mode", args.mode),
                                ("questionsSHA256", hashes["questions"]),
                                ("predictionsSHA256", hashes["predictions"])):
            if manifest.get(field) != expected:
                raise ValueError("runner manifest mismatch: " + field)
    # Never read the answer key until the frozen run has been checked.
    inputs["key"] = args.key.read_bytes()
    if args.key_sha256 and digest(inputs["key"]) != args.key_sha256.lower():
        raise ValueError("answer key does not match its previously recorded SHA-256")
    if args.reviews:
        inputs["reviews"] = args.reviews.read_bytes()
    args.out.mkdir(mode=0o700)  # Refuse to reuse an existing output directory.
    with tempfile.TemporaryDirectory(prefix="inventory-audit-") as work:
        temp = Path(work)
        for name, data in inputs.items():
            (temp / name).write_bytes(data)
        command = [sys.executable, str(temp / "scorer"), "score", "--out", str(args.out)]
        for name in ("questions", "predictions", "receipt", "key", "reviews"):
            if name in inputs:
                command.extend(("--" + name, str(temp / name)))
        subprocess.run(command, check=True)
    files = ("summary.json", "report.md", "scored-items.jsonl")
    audit = {
        "predictor_revision": revision,
        "mode": args.mode,
        "runner_manifest_checked": manifest is not None,
        "expected_key_hash_checked": bool(args.key_sha256),
        "inputs_sha256": {name: digest(inputs[name]) if name in inputs else None
                          for name in ("questions", "predictions", "receipt", "key",
                                       "reviews", "scorer", "manifest")},
        "outputs_sha256": {name: digest((args.out / name).read_bytes()) for name in files},
    }
    with (args.out / "provenance.json").open("x", encoding="utf-8") as output:
        json.dump(audit, output, indent=2, sort_keys=True)
        output.write("\n")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    for name in ("questions", "predictions", "receipt", "key", "scorer", "out"):
        cli.add_argument("--" + name, type=Path, required=True)
    cli.add_argument("--mode", choices=("legacy", "parser", "model", "both"), required=True)
    cli.add_argument("--manifest", type=Path)
    cli.add_argument("--reviews", type=Path)
    cli.add_argument("--key-sha256", help="Previously recorded answer-key digest")
    args = cli.parse_args()
    if (args.mode != "legacy") != bool(args.manifest):
        cli.error("provide the runner manifest for parser, model or both; legacy has no manifest")
    try:
        score(args)
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        print("Audit incomplete:", exc, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
