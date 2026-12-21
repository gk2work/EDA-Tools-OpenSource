class EdaToolsOpensource < Formula
  desc "Cross-platform open-source EDA & VLSI toolchain installer for macOS, Linux, and WSL2"
  homepage "https://github.com/gk2work/EDA-Tools-OpenSource"
  url "https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.2.0/eda-tools-opensource-1.2.0.tar.gz"
  sha256 "76be7b56466b279903ff34ec33410b2ddfc647d05be5fa28ee5a5d713972c781"
  license "MIT"

  def install
    (libexec/"lib").install "lib/common.sh"
    (libexec/"scripts").install "scripts/openlane.sh", "scripts/analog.sh",
                                "scripts/digital.sh", "scripts/verify.sh"
    libexec.install "VERSION", "LICENSE", "README.md", "CHANGELOG.md"
    bin.install "bin/eda-tools"
  end

  test do
    assert_match "eda-tools v1.2.0", shell_output("#{bin}/eda-tools --version")
    assert_match "Cross-platform Open-Source EDA toolchain manager", shell_output("#{bin}/eda-tools --help")
    data_dir = Pathname.new(shell_output("#{bin}/eda-tools path").strip)
    assert_predicate data_dir/"lib/common.sh", :exist?
    assert_predicate data_dir/"scripts/verify.sh", :exist?
  end
end
