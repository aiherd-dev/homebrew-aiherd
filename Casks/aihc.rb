cask "aihc" do
  version "0.7.0"
  sha256 "71535042ec268017e5aec231035576a46113c7e4387ae2e14a69c8c08d4abd6a"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
