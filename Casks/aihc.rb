cask "aihc" do
  version "6.0.17"
  sha256 "03c35ccff4d22f8f055cf65800e3f4be39aab0b5e694b7139bfa002e7cd1a203"

  url "https://github.com/aiherd-dev/homebrew-aiherd/releases/download/aihc-v#{version}/aihc-#{version}-macos.zip"
  name "AIHerd Client"
  desc "Connect to an existing AIHerd from the command line"
  homepage "https://aiherd.dev/"

  depends_on macos: :sonoma

  binary "aihc"
end
