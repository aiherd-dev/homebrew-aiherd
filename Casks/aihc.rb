cask "aihc" do
  version "6.0.15"
  sha256 "88e2afca5bd0283cb5b6b8a893741a8465d53c0ec806adad9382ee35d3cfc404"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
