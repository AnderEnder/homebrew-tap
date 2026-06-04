#!/usr/bin/env bash
#
# update-formula.sh <formula> <tag>
#   e.g. update-formula.sh rss-cli v0.1.1
#
# Bumps an existing tap formula to a new upstream release:
#   * retargets the release tag in every GitHub download URL;
#   * keeps the explicit `version` stanza in sync (the version cannot be reliably
#     scanned from the URL — Homebrew mis-parses x86_64 asset names — so it is
#     declared, see Formula/*.rb);
#   * recomputes each sha256 by downloading the (re-targeted) asset, so the
#     checksum the tap ships is, by construction, the checksum users download.
#
# The owner/repo and the asset list are derived from the formula's own `url`
# lines — there is no per-tool config and no hardcoded arch list, so this works
# unchanged for any platforms a formula declares (and for every future tool).
#
# Edits use perl (not `sed -i`, whose flags differ on BSD/macOS) so the script
# behaves identically on macOS and Linux/CI. Requires: bash, perl, curl, shasum.
set -euo pipefail

formula="${1:?usage: update-formula.sh <formula> <tag>}"
tag="${2:?usage: update-formula.sh <formula> <tag>}"
version="${tag#v}"

file="Formula/${formula}.rb"
if [[ ! -f "${file}" ]]
then
  echo "error: ${file} not found (run from the tap repo root)" >&2
  exit 1
fi

# 1) Point every release-download URL at the new tag.
perl -i -pe 's{(/releases/download/)[^/]+/}{${1}'"${tag}"'/}g' "${file}"

# 2) Keep the explicit `version` line in sync (no-op if a formula omits one).
perl -i -pe 's{^(\s*version\s+")[^"]*(")}{${1}'"${version}"'${2}}' "${file}"

# 3) Collect the (now re-targeted) download URLs straight from the formula, then
#    recompute and rewrite each sha256. Capturing grep first (|| true) then
#    looping over a here-string is bash 3.2-safe (no `mapfile`) and avoids a
#    masked-return-value (shellcheck SC2312); the count check below is the real
#    "no URLs found" guard.
url_lines="$(grep -oE 'https://github\.com/[^"]+/releases/download/[^"]+' "${file}" || true)"
urls=()
while IFS= read -r u
do
  if [[ -n "${u}" ]]
  then
    urls+=("${u}")
  fi
done <<<"${url_lines}"

if [[ "${#urls[@]}" -eq 0 ]]
then
  echo "error: no GitHub release-download URLs found in ${file}" >&2
  exit 1
fi

echo "Bumping ${formula} -> ${tag}  (${#urls[@]} assets)"

for url in "${urls[@]}"
do
  asset="${url##*/}"
  sha="$(curl -fsSL "${url}" | shasum -a 256 | cut -d' ' -f1)"
  if [[ -z "${sha}" ]]
  then
    echo "error: failed to download/hash ${url}" >&2
    exit 1
  fi
  # Rewrite the sha256 line that immediately follows this asset's url line.
  ASSET="${asset}" SHA="${sha}" perl -0777 -i -pe \
    's{(\Q$ENV{ASSET}\E"\s*\n\s*sha256 ")[0-9a-f]{64}}{$1$ENV{SHA}}' "${file}"
  # Guard against a silent miss (e.g. url/sha not adjacent): the new sha MUST
  # now be present, or the formula would ship a stale checksum.
  if ! grep -q "sha256 \"${sha}\"" "${file}"
  then
    echo "error: sha256 for ${asset} was not written (is its sha256 line directly below the url?)" >&2
    exit 1
  fi
  echo "  ${asset} -> ${sha}"
done

echo "Done. Review with: git diff -- ${file}"
