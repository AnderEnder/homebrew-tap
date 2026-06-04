class RssCli < Formula
  desc "AI-friendly, cache-backed RSS/Atom/JSON Feed CLI that also runs as an MCP server"
  homepage "https://github.com/AnderEnder/rss-cli"
  # Declared explicitly: Homebrew mis-parses the version from x86_64 asset names
  # (e.g. rss-x86_64-osx.tar.gz -> "64-osx"), so it cannot be inferred from the
  # per-arch URLs. CI audits with `--except=version` to skip the resulting
  # (false-positive) "redundant version" check; the `test` block re-verifies the
  # declared version against `rss --version`.
  version "0.1.0"
  license "Apache-2.0"

  # Lets `brew livecheck` / `brew bump` detect new GitHub releases automatically.
  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/AnderEnder/rss-cli/releases/download/v0.1.0/rss-aarch64-osx.tar.gz"
      sha256 "a689fdc70faf1ebb46104fa489b29a33094fc2dec954f2f37bff5051dda3babe"
    end
    on_intel do
      url "https://github.com/AnderEnder/rss-cli/releases/download/v0.1.0/rss-x86_64-osx.tar.gz"
      sha256 "3bc3f00e47c31a3d1a0af41e4e6cc8c36c3e5f4aa798a6db8dfdb53bf6410663"
    end
  end

  def install
    bin.install "rss"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rss --version")
  end
end
