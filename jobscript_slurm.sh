#!/bin/bash
#SBATCH --job-name=DESI_DR2_w0wa_chains
#SBATCH --output=chains/logs/%x_%A_%a.out
#SBATCH --error=chains/logs/%x_%A_%a.err
#SBATCH --array=0-3
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=4
#SBATCH --time=12:00:00
#SBATCH --partition=<partition>       # Replace with your cluster's partition name
#SBATCH --mem-per-cpu=2G

# Submit from the repository root: mkdir -p chains/logs && sbatch jobscript_slurm.sh
# Load your cluster's MPI module here if needed, e.g. module load openmpi

# Define user‐settable paths & configs
BASE=${SLURM_SUBMIT_DIR}
OUTDIR=${BASE}/chains
PACKAGES=${BASE}/cobaya_packages
CFG_YAML=DESI_DR2_w0wa.yaml

# One array task per independent run
CHAIN=${SLURM_ARRAY_TASK_ID}
CHAIN_OUT=${OUTDIR}/${CFG_YAML%.yaml}_chain${CHAIN}

# Activate the environment
source "${BASE}/.venv/bin/activate"
export PYTHONNOUSERSITE=1
export OMP_NUM_THREADS=1

# Only use if the mpirun feature returns the mpi4py={} error while executing the script
export COBAYA_USE_FILE_LOCKING=False

# Run Cobaya under MPI
cd "${BASE}"
echo "Running chain ${CHAIN} with config ${CFG_YAML} → out ${CHAIN_OUT}"
mpirun -n ${SLURM_NTASKS} \
  cobaya-run "${CFG_YAML}" -o "${CHAIN_OUT}" --packages-path "${PACKAGES}" -r \
    2>&1 | tee "${OUTDIR}/logs/${CFG_YAML%.yaml}_chain${CHAIN}.log"
