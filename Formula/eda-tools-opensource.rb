class EdaToolsOpensource < Formula
  desc "Cross-platform open-source EDA & VLSI toolchain installer for macOS, Linux, and WSL2"
  homepage "https://github.com/gk2work/EDA-Tools-OpenSource"
  url "https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.0.0/eda-tools-opensource-1.0.0.tar.gz"
  sha256 "0dc1520ccf17df0821583ff96b155047c50c2fb9c4ff39754b406a393d19543b"
  license "MIT"

  def install
    libexec.install "openlaneinstall.sh", "pdk.sh", "install_digital.sh", "verify.sh",
                    "VERSION", "LICENSE", "README.md", "CHANGELOG.md"
    bin.install "eda-tools"
  end

  test do
    assert_match "eda-tools v1.0.0", shell_output("#{bin}/eda-tools --version")
    assert_match "Cross-platform Open-Source EDA toolchain manager", shell_output("#{bin}/eda-tools --help")
    assert_predicate Pathname.new(shell_output("#{bin}/eda-tools path").strip)/"verify.sh", :exist?
  end
end
