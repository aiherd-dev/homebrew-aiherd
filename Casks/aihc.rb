cask "aihc" do
  version "6.0.13"
  sha256 "8366451d741779cac0880a7981754d783b911f928459e9172222fd4d6da5a65b"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
