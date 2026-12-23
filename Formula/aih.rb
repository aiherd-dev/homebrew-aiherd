class Aih < Formula
  desc "Tunnel SSH, local web services and shared files over HTTP"
  homepage "https://aih.dev/"
  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aih-v6.0.16/aih-6.0.16-macos.zip"
  sha256 "cf99036b03af6737987b7274d707b50d40d5d7714ddd375d0ceb47dad9dc06e9"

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
