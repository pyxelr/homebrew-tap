class Adiff < Formula
  desc "Review your coding agents' changes in tuicr and send comments back"
  homepage "https://github.com/pyxelr/adiff"
  url "https://github.com/pyxelr/adiff/archive/refs/tags/v0.1.4.tar.gz"
  sha256 "9b6d8170d998738556469fab976b95a577ae3ab398baf449d904a9dc19d64e8d"
  license "MIT"
  head "https://github.com/pyxelr/adiff.git", branch: "main"

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "fzf"
  depends_on "jq"
  depends_on "libgit2"

  # tuicr, built with the patches in tuicr-patches/ (comment counts, a delete button, clearer
  # hints). Keep this release and tuicr-patches/VERSION the same.
  resource "tuicr" do
    url "https://github.com/agavra/tuicr/archive/refs/tags/v0.31.0.tar.gz"
    sha256 "5f0e9873d950d749ef6e5ac01a64736f81642d1fbd36a2c4d40941885a5621e0"
  end

  def install
    libexec.install "bin", "hooks", "lib"
    bin.install_symlink libexec/"bin/adiff"

    resource("tuicr").stage do
      Dir[buildpath/"tuicr-patches/*.patch"].each do |patch|
        safe_system "patch", "-p1", "--no-backup-if-mismatch", "-i", patch
      end
      system "cargo", "install", *std_cargo_args(root: libexec/"tuicr")
    end
  end

  def caveats
    <<~EOS
      adiff uses its own tuicr build (with a few extras) in #{opt_libexec}/tuicr, and leaves
      any tuicr you installed alone. Set ADIFF_TUICR to use another.

      Optional: the Claude Code hook that records each edit (and keeps files outside git
      diffable). Add it to the PreToolUse, PostToolUse and UserPromptSubmit hooks in
      ~/.claude/settings.json, as the README shows:
        #{opt_libexec}/hooks/claude-code.sh

      Optional: the Rex palette action (alt+cmd+s). Add to ~/.config/rex/init.lua:
        package.path = "#{opt_libexec}/lib/rex/?.lua;" .. package.path
        require("adiff_actions")
        rex.bind("alt+cmd+s", "adiff_send")
    EOS
  end

  test do
    assert_match "adiff #{version}", shell_output("#{bin}/adiff --version")
    assert_match "adiff send", shell_output("#{bin}/adiff --help")
    assert_match "tuicr", shell_output("#{libexec}/tuicr/bin/tuicr --version")
    ENV["ADIFF_DIR"] = testpath/"data"
    ENV["ADIFF_REX"] = ""
    ENV["ADIFF_SCAN"] = "0"
    assert_empty shell_output("#{bin}/adiff --list")
  end
end
