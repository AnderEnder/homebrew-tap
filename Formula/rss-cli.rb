class RssCli < Formula
  desc "AI-friendly, cache-backed RSS/Atom/JSON Feed CLI that also runs as an MCP server"
  homepage "https://github.com/AnderEnder/rss-cli"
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

  on_linux do
    on_arm do
      url "https://github.com/AnderEnder/rss-cli/releases/download/v0.1.0/rss-aarch64-linux.tar.gz"
      sha256 "03d84b2011bc763cd027abd67c5ac9fd774ba5064c7f79b6bfabf30396c664cc"
    end
    on_intel do
      url "https://github.com/AnderEnder/rss-cli/releases/download/v0.1.0/rss-x86_64-linux.tar.gz"
      sha256 "1c4e040a76aa2892e6dcc2f911bfc3d75a7017b987b5c4d4c4688e2d3e0e541b"
    end
  end

  def install
    bin.install "rss"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/rss --version")
  end
end
