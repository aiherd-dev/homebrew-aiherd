cask "aihc" do
  version "7.0.1"
  sha256 "90b73955ebf33557f1028114da52a40ef2982924c943fad8d2b83bbff62c606d"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
