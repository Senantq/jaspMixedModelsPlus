#!/usr/bin/env bash
# Independent Flatpak library; no statistical tests or benchmarks.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/build-resources.sh"
SOURCE="$(realpath -e "${1:?Usage: bash install-mixed-rank-flatpak.sh SOURCE [WORKSPACE]}")"
# Keep the already configured developer library; do not create a new workspace.
WORKSPACE="${2:-$HOME/Desktop/JASP-MixedModels-Development}"
[[ -d "$WORKSPACE/library" && -d "$WORKSPACE/library/jaspMixedModelsPlus" ]] || { echo "Select the EXISTING developer workspace (parent of the library already configured in JASP): $WORKSPACE" >&2; exit 1; }
[[ ! -L "$WORKSPACE/library/jaspMixedModelsPlus" ]] || { echo 'Refusing to overwrite a linked module.' >&2; exit 1; }
OFFICIAL="$HOME/.var/app/org.jaspstats.JASP/data/JASP/JASP/Modules/module_libs/jaspMixedModels"
[[ -d "$OFFICIAL" ]] || { echo 'Install the official Mixed Models module in JASP beta first.' >&2; exit 1; }
grep -qx 'Package: jaspMixedModelsPlus' "$SOURCE/DESCRIPTION" || { echo 'Not a Mixed Models Plus checkout.' >&2; exit 1; }
[[ -f "$SOURCE/R/MixedModelsRank.R" && -f "$SOURCE/R/MixedModelsTMBPost.R" ]] || { echo 'Apply the new diagnostic/backend patch first.' >&2; exit 1; }
mkdir -p "$WORKSPACE/library" "$WORKSPACE/extra-library" "$WORKSPACE/logs"
LIB="$(realpath "$WORKSPACE/library")"
EXTRA="$(realpath "$WORKSPACE/extra-library")"
[[ "$LIB" != "$EXTRA" && "$LIB" != "$(realpath "$OFFICIAL")" ]]
exec 9>"$WORKSPACE/.install.lock"
flock -n 9 || { echo 'Another installation is running.' >&2; exit 1; }
LOG="$WORKSPACE/logs/install-$(date +%Y%m%d-%H%M%S)-$$.log"
exec > >(tee -a "$LOG") 2>&1
printf 'Log: %s\n' "$LOG"
# Retain a rollback copy outside the active R library, with unique timestamp/PID.
BACKUP="$WORKSPACE/backups/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$BACKUP"
cp -a "$LIB/jaspMixedModelsPlus" "$BACKUP/"
printf 'Previous installed package backed up to: %s\n' "$BACKUP"
for pkg in "$OFFICIAL"/*; do
  name="$(basename "$pkg")"
  [[ "$name" == jaspMixedModels || "$name" == jaspMixedModelsPlus ]] && continue
  target="$(realpath -e "$pkg")"
  [[ -f "$target/DESCRIPTION" ]] || continue
  if [[ -e "$LIB/$name" || -L "$LIB/$name" ]]; then
    [[ -L "$LIB/$name" && "$(realpath -e "$LIB/$name")" == "$target" ]] || { echo "Dependency conflict: $name. Use a fresh workspace." >&2; exit 1; }
  else
    ln -s "$target" "$LIB/$name"
  fi
done
[[ ! -L "$LIB/jaspMixedModelsPlus" ]] || { echo 'Refusing to overwrite a linked module.' >&2; exit 1; }
# Additional CRAN packages are compiled in a private layer, never written into
# the linked package cache of JASP. Do not silently upgrade existing binaries.
run_r() {
  flatpak run --branch="${JASP_FLATPAK_BRANCH:-beta}" --devel \
    --env=R_LIBS="$1" --env=R_LIBS_USER="$1" --env=R_LIBS_SITE="" \
    --env=R_MAKEVARS_USER=/dev/null --env=RENV_CONFIG_AUTOLOADER_ENABLED=false \
    --env=MAKEFLAGS="$MAKEFLAGS" --env=RENV_CONFIG_INSTALL_JOBS="$JASP_PACKAGE_JOBS" --env=CMAKE_BUILD_PARALLEL_LEVEL="$JASP_MAKE_JOBS" --env=JASP_PACKAGE_JOBS="$JASP_PACKAGE_JOBS" --env=JASP_MAKE_JOBS="$JASP_MAKE_JOBS" --env=OMP_NUM_THREADS=1 --env=OMP_THREAD_LIMIT=1 --env=OPENBLAS_NUM_THREADS=1 --env=MKL_NUM_THREADS=1 --env=BLIS_NUM_THREADS=1 --env=JASP_TMB_REPO="${JASP_TMB_REPO:-https://cloud.r-project.org}" \
    --env=JASP_JOBS="${JASP_JOBS:-1}" --command=/app/lib64/R/bin/Rscript \
    org.jaspstats.JASP "${@:2}"
}
run_r "$EXTRA:$LIB" --vanilla - "$EXTRA" "$LIB" <<'RS'
a <- commandArgs(TRUE)
.libPaths(c(a[1],a[2],.Library),include.site=FALSE)
stopifnot(startsWith(R.home(),'/app/'))
options(repos=c(CRAN=Sys.getenv('JASP_TMB_REPO')),Ncpus=as.integer(Sys.getenv('JASP_PACKAGE_JOBS','1')),renv.config.install.jobs=as.integer(Sys.getenv('JASP_PACKAGE_JOBS','1')))
for (p in c('glmmTMB','car','lmerTest','sandwich')) {
  if (!requireNamespace(p,quietly=TRUE)) {
    if (dir.exists(file.path(a[2],p))) stop(p,' is installed in JASP but cannot be loaded; do not replace its shared binary silently.')
    install.packages(p,lib=a[1],dependencies=NA,type='source')
  }
  if (!requireNamespace(p,quietly=TRUE)) stop('Unable to load ',p,' in the Flatpak runtime.')
  cat(p,as.character(packageVersion(p)),'\n')
}
RS
# Check conflicts before exposing anything from the extra layer. A changed
# Matrix/Rcpp/TMB version could invalidate the already installed JASP binaries.
shopt -s nullglob
for pkg in "$EXTRA"/*; do
  [[ -f "$pkg/DESCRIPTION" ]] || continue
  name="$(basename "$pkg")"
  if [[ -e "$LIB/$name" || -L "$LIB/$name" ]]; then
    [[ -L "$LIB/$name" && "$(realpath -e "$LIB/$name")" == "$(realpath -e "$pkg")" ]] || { echo "Extra package would replace official $name. Aborting; preserve the original ABI." >&2; exit 1; }
  fi
done
for pkg in "$EXTRA"/*; do
  [[ -f "$pkg/DESCRIPTION" ]] || continue
  name="$(basename "$pkg")"
  [[ -e "$LIB/$name" || -L "$LIB/$name" ]] || ln -s "$(realpath -e "$pkg")" "$LIB/$name"
done
run_r "$LIB" --vanilla - "$SOURCE" "$LIB" <<'RS'
a <- commandArgs(TRUE)
.libPaths(c(a[2],.Library),include.site=FALSE)
stopifnot(startsWith(R.home(),'/app/'))
# Normal package loading is an installation prerequisite, not a test suite.
loadNamespace('glmmTMB')
quit(save='no',status=system2(file.path(R.home('bin'),'R'),c('CMD','INSTALL','--preclean',shQuote(paste0('--library=',a[2])),shQuote(a[1]))))
RS
printf '\nDeveloper path unchanged: %s\nModule name: jaspMixedModelsPlus\nBackup: %s\n' "$LIB" "$BACKUP"
