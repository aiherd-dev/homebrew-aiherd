cask "aihc" do
  version "6.0.14"
  sha256 "aefe96f4b6bc28e028d009f28cddaa6ddfba9b72ecb8fcbec676fd5b2b8fd72b"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
