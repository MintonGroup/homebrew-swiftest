# Swiftest for Homebrew

Install the [Swiftest](https://github.com/MintonGroup/swiftest) command-line N-body
integrator on macOS or Linux. The native executable prepares initial conditions,
integrates orbits, and exports trajectories without a Python runtime.

## Install

```sh
brew install mintongroup/swiftest/swiftest
brew test mintongroup/swiftest/swiftest
man 1 swiftest
```

This preview pins [Swiftest commit 420c4a5c](https://github.com/MintonGroup/swiftest/commit/420c4a5c9fadff26234b1772bbed97bec2195ffc)
from [issue #220](https://github.com/MintonGroup/swiftest/issues/220). Homebrew
builds it from source until a matching bottle is available. The build uses
CMake, Ninja and Python for code generation. Homebrew manages the dependencies.

The formula installs the OpenMP solver and manual. It omits the optional
coarray worker and Python bindings. Legacy NetCDF conversion and Arrow upgrades
require the separate Python migration utility.

## Try a simulation

Run these commands in a new directory. The example uses solar masses, AU and
Julian years. The CSV contains illustrative initial states relative to the Sun.

```sh
cat > bodies.csv <<'CSV'
name,Gmass,radius,x,y,z,vx,vy,vz
Sun,39.476926414,0.00465,0,0,0,0,0,0
Mars,1.27e-5,2.26e-5,1.524,0,0,0,5.09,0
Tracer,0,0,2,0,0,0,4.44,0
CSV

cat > param.yaml <<'YAML'
algorithms: {integrator: whm, interaction_loops: triangular}
time: {t0: 0, tstop: 0.04, dt: 0.01}
units: {mu2kg: 1.988409870698051e30, du2m: 149597870700, tu2s: 31557600}
input: {in_type: ARROW, in_form: XV, nc_in: init_cond.swiftest}
output: {istep_out: 1, bin_out: data.swiftest, out_type: ARROW, out_form: XV}
YAML

swiftest --init bodies.csv
swiftest param.yaml quiet
swiftest --list
swiftest --follow Mars --output mars.csv
cat mars.csv
```

Expect five rows of Mars positions and velocities plus the header. If you have
also installed Swiftest with pip, use `"$(brew --prefix mintongroup/swiftest/swiftest)/bin/swiftest"`
to select this executable explicitly.

## Maintain the tap

Update the formula by pull request. Verify the source checksum and keep the
SHTOOLS resource in sync with Swiftest's `buildscripts/build_shtools.sh`.
Replace the preview version with the upstream version at the first tagged
release containing the native CLI.

The test workflow builds bottles for formula pull requests. After reviewing
the changes and tests, run **brew pr-pull** with the PR number and reviewed
head SHA to publish the bottles to GitHub Packages and merge the formula.
Check package visibility before announcing binary downloads.

Report [packaging problems here](https://github.com/MintonGroup/homebrew-swiftest/issues)
and [solver issues upstream](https://github.com/MintonGroup/swiftest/issues).
The tap is licensed under [GPL-3.0-or-later](LICENSE).
