#!/bin/bash
# Creates the python environment (.venv), installs the DESI DR2 BAO likelihood data
# (cobaya_packages/) and registers a jupyter kernel for the analysis notebook.
# Usage: ./setup_env.sh   (set PYTHON=/path/to/python3 to choose the interpreter)
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON=${PYTHON:-python3}
cd "${REPO_DIR}"

# Create and activate the virtual environment
${PYTHON} -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r requirements.txt

# Install mpi4py only if an MPI implementation is available on the system
if command -v mpirun >/dev/null 2>&1 && command -v mpicc >/dev/null 2>&1; then
  pip install mpi4py==4.1.2
else
  echo "No system MPI found: skipping mpi4py, chains will run as single processes."
fi

# Download the DESI DR2 BAO data into the repository
cobaya-install bao.desi_dr2 --packages-path "${REPO_DIR}/cobaya_packages"

# Register the environment as a jupyter kernel
python -m ipykernel install --user --name cosmo_inference_cobaya --display-name "cosmo_inference_cobaya"

echo "Done. Activate the environment with: source .venv/bin/activate"
