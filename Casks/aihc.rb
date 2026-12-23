cask "aihc" do
  version "6.0.16"
  sha256 "55a129311f987cfc8d3141dc08e30bb5dc1deac4056a586b487de7994b62d8e9"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
