cask "aihc" do
  version "6.0.11"
  sha256 "c9264e7289d792958ffeab3b75b997527cf25c953fd26d9847c274460baed758"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
