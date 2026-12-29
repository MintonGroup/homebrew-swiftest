class Swiftest < Formula
  desc "Integrate N-body systems and analyze planetary trajectories"
  homepage "https://swiftest.readthedocs.io/"
  url "https://github.com/MintonGroup/swiftest/archive/420c4a5c9fadff26234b1772bbed97bec2195ffc.tar.gz"
  version "0.0.0.20261228"
  sha256 "8b33fa2bd55028cdbdb43d3b3ebe5d3bb91eea9d3a07cf7f0d660e9e82f8ec72"
  license "GPL-3.0-or-later"

  livecheck do
    skip "Preview pinned to issue 220 until the first release containing the native CLI"
  end

  depends_on "cmake" => :build
  depends_on "ninja" => :build
  depends_on "python@3.15" => :build
  depends_on "fftw"
  depends_on "gcc"
  depends_on "openblas" if OS.linux?

  resource "shtools" do
    url "https://github.com/SHTOOLS/SHTOOLS/releases/download/v4.13.1/SHTOOLS-4.13.1.tar.gz"
    sha256 "d5890049fb915604f25576cbbb9f18980a3fc88d28fe380809e3c3497448dacb"
  end

  def install
    # Supply the archive to Swiftest's own checksummed SHTOOLS builder before CMake runs offline.
    downloads = buildpath/"build/_shtools_work/downloads"
    downloads.mkpath
    cp resource("shtools").cached_download, downloads/"SHTOOLS-4.13.1.tar.gz"

    ENV["FC"] = formula_opt_bin("gcc")/"gfortran"
    ENV["FFTW3_HOME"] = formula_opt_prefix("fftw")
    args = %W[
      -DSWIFTEST_BUILD_PYTHON=OFF
      -DBUILD_SHARED_LIBS=OFF
      -DUSE_COARRAY=OFF
      -DMACHINE_CODE_VALUE=generic
      -DPython_EXECUTABLE=#{formula_opt_bin("python@3.15")}/python3.15
    ]
    if OS.mac?
      # Homebrew's clang wrapper strips -lgomp. Link the Fortran OpenMP runtime by path.
      args << "-DOpenMP_Fortran_LIBRARIES=#{formula_opt_lib("gcc")}/gcc/current/libgomp.dylib"
    end
    if OS.linux?
      args << "-DCMAKE_PREFIX_PATH=#{formula_opt_prefix("openblas")}"
    end
    system "cmake", "-S", ".", "-B", "build", "-G", "Ninja", *args, *std_cmake_args
    system "cmake", "--build", "build", "--target", "swiftest_exe"
    bin.install "build/bin/swiftest"
    man1.install "docs/swiftest.1"
  end

  test do
    ENV["OMP_NUM_THREADS"] = "1"
    (testpath/"bodies.csv").write <<~CSV
      name,Gmass,radius,x,y,z,vx,vy,vz
      Sun,39.476926414,0.00465,0,0,0,0,0,0
      Mars,1.27e-5,2.26e-5,1.524,0,0,0,5.09,0
      Tracer,0,0,2,0,0,0,4.44,0
    CSV
    (testpath/"param.yaml").write <<~YAML
      algorithms: {integrator: whm, interaction_loops: triangular}
      time: {t0: 0, tstop: 0.04, dt: 0.01}
      units: {mu2kg: 1.988409870698051e30, du2m: 149597870700, tu2s: 31557600}
      input: {in_type: ARROW, in_form: XV, nc_in: init_cond.swiftest}
      output: {istep_out: 1, bin_out: data.swiftest, out_type: ARROW, out_form: XV}
    YAML
    system bin/"swiftest", "--init", "bodies.csv"
    system bin/"swiftest", "param.yaml", "quiet"
    system bin/"swiftest", "--follow", "Mars", "--output", "mars.csv"
    lines = (testpath/"mars.csv").readlines
    assert_equal 6, lines.size
    assert_match "Mars", lines.last
    assert_in_delta 0.202995, lines.last.split(",")[4].to_f, 1e-5
  end
end
