class Aih < Formula
  desc "Tunnel SSH, local web services and shared files over HTTP"
  homepage "https://aih.dev/"
  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aih-v7.0.1/aih-7.0.1-macos.zip"
  sha256 "14665568ebb8e321f0284e56c1796259b6b300afbbf18a09ac79f0a4aaa8d598"
  version_scheme 1

  depends_on macos: :sonoma

  def install
    cli = HOMEBREW_PREFIX/"bin/aih"
    if cli.exist? && !cli.realpath.to_s.start_with?("#{prefix.parent}/")
      odie "#{cli} is already installed. Keep the existing CLI or uninstall its package first."
    end

    libexec.install "aih", "aih-tty", "aih-fdkeeper"
    bin.install_symlink libexec/"aih"
  end

  def caveats
    <<~EOS
      To host a tunnel, run aih serve and keep it running.
      In a second terminal, sign in through the running gateway.
        aih login
    EOS
  end

  test do
    assert_match "aih v#{version}", shell_output("#{bin}/aih --version")
    %w[ssh expose share].each do |command|
      assert_match "aih #{command}", shell_output("#{bin}/aih #{command} --help")
    end
    %w[aih aih-tty aih-fdkeeper].each do |name|
      system "/usr/bin/codesign", "--verify", "--strict", "--all-architectures", libexec/name
    end
  end
end
