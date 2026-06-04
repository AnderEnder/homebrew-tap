#!/usr/bin/env bash
#
# update-formula.sh <formula> <tag>
#   e.g. update-formula.sh rss-cli v0.1.1
#
# Bumps a tap formula to a new upstream release:
#   * retargets the release tag in every download URL — Homebrew scans the
#     version from the URL, so this bumps the version too (the formulae carry no
#     explicit `version` stanza; that keeps `brew audit --strict` happy and makes
#     version/URL drift impossible);
#   * recomputes all four sha256 checksums by downloading the published assets,
#     so the checksum the tap ships is, by construction, the checksum of the
#     artifact users download.
#
# Edits are done with perl so the script behaves identically on macOS (BSD sed
# differs) and Linux/CI. Requires: bash, perl, curl, shasum.
set -euo pipefail

formula="${1:?usage: update-formula.sh <formula> <tag>}"
tag="${2:?usage: update-formula.sh <formula> <tag>}"
version="${tag#v}"

# Single source of truth: formula -> "<owner/repo> <binary-basename>".
# Register a new tool by adding one case here (scripts/new-formula.sh prints the
# exact line to paste when it scaffolds the formula). A `case` is used rather
# than an associative array so the script also runs on macOS's stock bash 3.2.
case "${formula}" in
  rss-cli) repo="AnderEnder/rss-cli" bin="rss" ;;
  s3find-rs) repo="AnderEnder/s3find-rs" bin="s3find" ;;
  aws-mfa-session) repo="AnderEnder/aws-mfa-session" bin="aws-mfa-session" ;;
  *)
    echo "error: unknown formula '${formula}' — add a case for it in $0" >&2
    exit 1
    ;;
esac

file="Formula/${formula}.rb"
if [[ ! -f "${file}" ]]
then
  echo "error: ${file} not found (run from the tap repo root)" >&2
  exit 1
fi

echo "Bumping ${formula} -> ${tag}  (repo=${repo}  bin=${bin})"

# 1) Point every release-download URL at the new tag.
perl -i -pe 's{(/releases/download/)[^/]+/}{${1}'"${tag}"'/}g' "${file}"

# 2) Keep an explicit `version` line in sync if one exists (formulae normally
#    omit it — Homebrew scans it from the URL — so this is a harmless no-op).
perl -i -pe 's{^(\s*version\s+")[^"]*(")}{${1}'"${version}"'${2}}' "${file}"

# 3) Recompute each sha256 from the freshly published asset and rewrite the
#    sha256 line that immediately follows that asset's url line.
for triple in aarch64-osx x86_64-osx aarch64-linux x86_64-linux
do
  asset="${bin}-${triple}.tar.gz"
  url="https://github.com/${repo}/releases/download/${tag}/${asset}"
  sha="$(curl -fsSL "${url}" | shasum -a 256 | cut -d' ' -f1)"
  if [[ -z "${sha}" ]]
  then
    echo "error: failed to download/hash ${url}" >&2
    exit 1
  fi
  ASSET="${asset}" SHA="${sha}" perl -0777 -i -pe \
    's{(\Q$ENV{ASSET}\E"\s*\n\s*sha256 ")[0-9a-f]{64}}{$1$ENV{SHA}}' "${file}"
  echo "  ${asset} -> ${sha}"
done

echo "Done. Review with: git diff -- ${file}"
