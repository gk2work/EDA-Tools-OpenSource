class EdaToolsOpensource < Formula
  desc "Cross-platform open-source EDA & VLSI toolchain installer for macOS, Linux, and WSL2"
  homepage "https://github.com/gk2work/EDA-Tools-OpenSource"
  url "https://github.com/gk2work/EDA-Tools-OpenSource/releases/download/v1.1.0/eda-tools-opensource-1.1.0.tar.gz"
  sha256 "1e2424cf87ac00ad5d749f41ad70a48573027b702e9d9e60f4494bb04c8b909d"
  license "MIT"

  def install
    (libexec/"lib").install "lib/common.sh"
    libexec.install "openlaneinstall.sh", "pdk.sh", "install_digital.sh", "verify.sh",
                    "VERSION", "LICENSE", "README.md", "CHANGELOG.md"
    bin.install "eda-tools"
  end

  test do
    assert_match "eda-tools v1.1.0", shell_output("#{bin}/eda-tools --version")
    assert_match "Cross-platform Open-Source EDA toolchain manager", shell_output("#{bin}/eda-tools --help")
    data_dir = Pathname.new(shell_output("#{bin}/eda-tools path").strip)
    assert_predicate data_dir/"lib/common.sh", :exist?
    assert_predicate data_dir/"verify.sh", :exist?
  end
end
