cask "aihc" do
  version "7.0.0"
  sha256 "c56fa95bfbfb45f1b9f466589ec1a969519d86e936216e64a9888317f40ba243"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
