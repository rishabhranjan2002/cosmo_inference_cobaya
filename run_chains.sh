#!/bin/bash
# Runs NUM_RUNS independent cobaya runs of the same config in parallel on a local machine.
# Each run uses NPROC MPI processes (chains) if mpi4py is installed.
# Usage: ./run_chains.sh [extra cobaya-run flags, e.g. -r to resume or -f to overwrite]

# Define user‐settable paths & configs
BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTDIR=${BASE}/chains
PACKAGES=${BASE}/cobaya_packages
CFG_YAML=DESI_DR2_w0wa.yaml
NUM_RUNS=${NUM_RUNS:-4}
NPROC=${NPROC:-2}

# Activate the environment
source "${BASE}/.venv/bin/activate"

# Use one thread per process
export OMP_NUM_THREADS=1

# Only use if the mpirun feature returns the mpi4py={} error while executing the script
export COBAYA_USE_FILE_LOCKING=False

# Launch with mpirun only if MPI and mpi4py are available
if command -v mpirun >/dev/null 2>&1 && python -c "import mpi4py" >/dev/null 2>&1; then
  LAUNCHER="mpirun -n ${NPROC}"
else
  LAUNCHER=""
fi

mkdir -p "${OUTDIR}/logs"
cd "${BASE}"
echo "Starting at `date`"

for (( CHAIN=0; CHAIN<NUM_RUNS; CHAIN++ )); do
  CHAIN_OUT=${OUTDIR}/${CFG_YAML%.yaml}_chain${CHAIN}
  echo "Running chain ${CHAIN} with config ${CFG_YAML} → out ${CHAIN_OUT}"
  ${LAUNCHER} cobaya-run "${CFG_YAML}" -o "${CHAIN_OUT}" --packages-path "${PACKAGES}" "$@" \
    > "${OUTDIR}/logs/${CFG_YAML%.yaml}_chain${CHAIN}.log" 2>&1 &
done

wait
echo "Job finished at: $(date)"
