"""Download the pinned source files listed in sources.lock.json and check their hashes.

A source is files of a GitHub repo at a commit, a sparse checkout of one, or (with "url")
a single file from elsewhere, pinned by its SHA-256 alone."""
import hashlib
import json
import os
import subprocess
import sys
import time
import urllib.request

RAW = "https://raw.githubusercontent.com/{repo}/{commit}/{path}"


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def download(url, out, tries=4):
    """urlretrieve with a few retries (archive.org sometimes answers 500 for a moment)."""
    req = urllib.request.Request(url, headers={"User-Agent": "missal-app-content-pipeline/1.0"})
    for n in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=120) as r, open(out, "wb") as f:
                f.write(r.read())
            return
        except OSError:
            if os.path.exists(out):
                os.remove(out)  # never leave half a file for the build to read
            if n == tries - 1:
                raise
            time.sleep(2 ** (n + 1))


def _git(*args, cwd=None):
    subprocess.run(["git", *args], cwd=cwd, check=True, stdout=subprocess.DEVNULL)


def fetch_tree(src, dest):
    """A sparse checkout of folders (or single .txt files) of a repo at a pinned commit (the commit hash pins the content)."""
    folder = os.path.join(dest, src["name"])
    head = subprocess.run(["git", "rev-parse", "HEAD"], cwd=folder, capture_output=True, text=True) \
        if os.path.isdir(os.path.join(folder, ".git")) else None
    patterns = [f"/{p}" if p.endswith(".txt") else f"/{p}/" for p in src["sparse"]]
    if head and head.stdout.strip() == src["commit"]:
        have = subprocess.run(["git", "sparse-checkout", "list"], cwd=folder, capture_output=True, text=True)
        if have.stdout.split() != patterns:  # the list of folders changed: widen or narrow the checkout
            _git("sparse-checkout", "set", "--no-cone", *patterns, cwd=folder)
        return
    print(f"fetch {src['name']} ({', '.join(src['sparse'])})", file=sys.stderr)
    os.makedirs(folder, exist_ok=True)
    if not os.path.isdir(os.path.join(folder, ".git")):
        _git("init", "-q", cwd=folder)
        _git("remote", "add", "origin", f"https://github.com/{src['repo']}.git", cwd=folder)
    _git("sparse-checkout", "set", "--no-cone", *patterns, cwd=folder)
    _git("fetch", "-q", "--depth", "1", "--filter=blob:none", "origin", src["commit"], cwd=folder)
    _git("checkout", "-q", "--detach", src["commit"], cwd=folder)


def fetch(lock_path, dest):
    lock = json.load(open(lock_path, encoding="utf-8"))
    for src in lock["sources"]:
        if "sparse" in src:
            fetch_tree(src, dest)
            continue
        folder = os.path.join(dest, src["name"])
        os.makedirs(folder, exist_ok=True)
        for f in src["files"]:
            out = os.path.join(folder, f["as"])
            if os.path.exists(out) and sha256(out) == f["sha256"]:
                continue
            url = src["url"] if "url" in src else RAW.format(repo=src["repo"], commit=src["commit"], path=f["path"])
            print(f"fetch {src['name']}/{f['as']}", file=sys.stderr)
            try:
                download(url, out)
            except OSError as e:
                if not src.get("optional"):
                    raise
                # An optional source may be down: build without it, and its tests skip.
                print(f"warning: {src['name']} not fetched ({e}); building without it", file=sys.stderr)
                continue
            got = sha256(out)
            if got != f["sha256"]:
                os.remove(out)
                raise SystemExit(f"hash mismatch for {url}: {got}")


if __name__ == "__main__":
    fetch(sys.argv[1], sys.argv[2])
