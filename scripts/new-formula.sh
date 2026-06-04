#!/usr/bin/env bash
#
# new-formula.sh <formula> <repo> <binary> <tag>
#   e.g. new-formula.sh s3find-rs AnderEnder/s3find-rs s3find v0.5.0
#
# Scaffolds Formula/<formula>.rb for a tool that ships the standard
# <binary>-<arch>-osx.tar.gz macOS release assets (arch in {aarch64,x86_64}).
# Downloads both assets to fill in real sha256 sums.
#
# The version is declared explicitly: Homebrew mis-parses it from x86_64 asset
# names (rss-x86_64-osx.tar.gz -> "64-osx"), so it can't be inferred from the
# per-arch URLs. CI audits with `--except=version`; the `test` block verifies it.
# Afterwards: set `desc`, then register the tool in scripts/update-formula.sh
# (the exact line to paste is printed at the end).
#
# Requires: bash, perl, curl, shasum.
set -euo pipefail

formula="${1:?usage: new-formula.sh <formula> <repo> <binary> <tag>}"
repo="${2:?usage: new-formula.sh <formula> <repo> <binary> <tag>}"
bin="${3:?usage: new-formula.sh <formula> <repo> <binary> <tag>}"
tag="${4:?usage: new-formula.sh <formula> <repo> <binary> <tag>}"
version="${tag#v}"

# rss-cli -> RssCli, s3find-rs -> S3findRs, aws-mfa-session -> AwsMfaSession
class="$(printf '%s' "${formula}" | perl -pe 's/(^|-)(\w)/\U$2/g')"
out="Formula/${formula}.rb"

{
  echo "class ${class} < Formula"
  echo "  desc \"TODO\""
  echo "  homepage \"https://github.com/${repo}\""
  echo "  # Declared explicitly: Homebrew mis-parses the version from x86_64 asset"
  echo "  # names (${bin}-x86_64-osx.tar.gz -> \"64-osx\"), so it can't be inferred from"
  echo "  # the URLs. CI audits with \`--except=version\`; the \`test\` re-verifies it."
  echo "  version \"${version}\""
  echo "  license \"Apache-2.0\""
  echo
  echo "  # Lets \`brew livecheck\` / \`brew bump\` detect new GitHub releases automatically."
  echo "  livecheck do"
  echo "    url :stable"
  echo "    strategy :github_latest"
  echo "  end"
  echo
  echo "  on_macos do"
  for arch in arm:aarch64 intel:x86_64
  do
    brew_arch="${arch%%:*}"
    rust_arch="${arch##*:}"
    asset="${bin}-${rust_arch}-osx.tar.gz"
    url="https://github.com/${repo}/releases/download/${tag}/${asset}"
    sha="$(curl -fsSL "${url}" | shasum -a 256 | cut -d' ' -f1)"
    [[ -n "${sha}" ]] || {
      echo "error: failed to download/hash ${url}" >&2
      exit 1
    }
    echo "    on_${brew_arch} do"
    echo "      url \"${url}\""
    echo "      sha256 \"${sha}\""
    echo "    end"
  done
  echo "  end"
  cat <<RUBY

  def install
    bin.install "${bin}"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/${bin} --version")
  end
end
RUBY
} >"${out}"

echo "Wrote ${out}" >&2
echo "Next steps:" >&2
echo "  1. Set a real \`desc\` in ${out}" >&2
echo "  2. Register the tool in scripts/update-formula.sh (add a case arm):" >&2
echo "       ${formula}) repo=\"${repo}\" bin=\"${bin}\" ;;" >&2
echo "  3. Add the notify-tap dispatch step to ${repo}'s release workflow (see README)." >&2
