cask "aihc" do
  version "6.0.10"
  sha256 "2040a9ae97a7f191c93bec17b7f79309a86453e55568f6f78c9258911c68e7fd"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
