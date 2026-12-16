# Cosmological inference with cobaya

This repository is a minimal, (hopefully) self-contained guide to cosmological parameter inference with [cobaya](https://cobaya.readthedocs.io) (MCMC sampling) and [getdist](https://getdist.readthedocs.io) (analysis and plotting).

In this example, we aim to fit the $w_0w_a$CDM model (CPL dark energy, $w(a) = w_0 + w_a(1-a)$) to the **DESI DR2 BAO** data.

## Repository layout

| Path | Content |
| --- | --- |
| `requirements.txt` | Minimal python packages (cobaya, camb, getdist, ipykernel) |
| `setup_env.sh` | Creates `.venv/`, downloads the DESI DR2 data into `cobaya_packages/` and registers a jupyter kernel |
| `DESI_DR2_w0wa.yaml` | cobaya input file: theory code, likelihood, parameters/priors and sampler settings |
| `run_chains.sh` | Runs 4 independent MCMC runs on a local machine |
| `jobscript_slurm.sh` | Same as `run_chains.sh` as a SLURM array job for clusters |
| `chains/` | Chain outputs of the 4 runs (`DESI_DR2_w0wa_chain{0..3}.*`) and their logs |
| `analysis_pipeline.ipynb` | Convergence tests, parameter tables and plots |
| `figs/` | Figures exported by the notebook |

## Quick start

Requirements: python >= 3.10 and, optionally, an MPI implementation (e.g. OpenMPI) to run several chains per run.

```bash
git clone <repo-url> cosmo_inference_cobaya
cd cosmo_inference_cobaya

# 1. Environment + DESI DR2 data (~5 min)
./setup_env.sh                  # or: PYTHON=/path/to/python3 ./setup_env.sh
source .venv/bin/activate

# 2. Run the chains (the chains of this repo are already in chains/)
./run_chains.sh -f              # -f overwrites existing chains, -r resumes them (~40 min on 8 cores)

# 3. Analyse
jupyter lab analysis_pipeline.ipynb   # select the "cosmo_inference_cobaya" kernel
```

`run_chains.sh` launches `NUM_RUNS=4` runs in parallel, each with `NPROC=2` MPI chains (8 cores in total). Change these via environment variables, e.g. `NUM_RUNS=4 NPROC=1 ./run_chains.sh -f`. On a cluster, edit the `#SBATCH` header of `jobscript_slurm.sh` and submit it with `mkdir -p chains/logs && sbatch jobscript_slurm.sh`.

To run a single test evaluation of a YAML file without sampling:

```bash
cobaya-run DESI_DR2_w0wa.yaml --packages-path ./cobaya_packages -o chains/test --test
```

## The model

The theory code is CAMB (`dark_energy_model: ppf`, so $w$ can cross $-1$), with one massive neutrino ($m_\nu = 0.06$ eV) and $N_\mathrm{eff} = 3.044$. The base parameters are enlisted in the following table

| Parameter | Prior | Comment |
| --- | --- | --- |
| $\Omega_\mathrm{b}h^2$ | $\mathcal{N}(0.0222, 0.0005)$ | BBN prior: BAO alone cannot constrain it |
| $\Omega_\mathrm{c}h^2$ | $\mathcal{U}[0.001, 0.99]$ | A uniform prior |
| $100\theta_\mathrm{MC}$ | $\mathcal{U}[0.5, 10]$ | $H_0$ is derived from it |
| $w_0$ (`w`) | $\mathcal{U}[-3, 1]$ | Relatively wide prior |
| $w_a$ (`wa`) | $\mathcal{U}[-3, 2]$ | Wide prior, extends to phantom regime |

We also compute derived parameters at each step: $H_0$, $\Omega_\mathrm{m}$ and the sound horizon at the drag epoch $r_\mathrm{d}$.

## Results

From the 4 runs in `chains/` (30% burn-in removed, ~125k samples), marginalised 68% limits:

| Parameter | Constraint |
| --- | --- |
| $w_0$ | $-0.47^{+0.31}_{-0.22}$ |
| $w_a$ | $< -1.35$ |
| $\Omega_\mathrm{m}$ | $0.353^{+0.039}_{-0.025}$ |
| $H_0$ [km/s/Mpc] | $64.7^{+1.9}_{-2.2}$ |
| $r_\mathrm{d}$ [Mpc] | $146.2^{+2.1}_{-3.6}$ |

![w0-wa constraints](figs/DESI_DR2_w0wa_chain_analysis.png)

## Adapting the example for different datasets

- **Other data:** add likelihoods under `likelihood:` in the YAML (e.g. `sn.pantheonplus: null`, `sn.union3: null`, `sn.desy5: null`) and install their data with `cobaya-install <likelihood> --packages-path ./cobaya_packages`.
- **Other configs in the notebook:** add the chain prefix to `config_files` and a label to `data_labels`; every table and plot loops over them.
- **Convergence:** the runs stop when the Gelman-Rubin $R-1$ of the means between the chains of a run drops below `Rminus1_stop` (set in the YAML). The notebook recomputes $R-1$ across the 4 independent runs after removing 30% burn-in.

#### Notes

- It is worth noting that the Planck base parameters ($A_\mathrm{s}$, $n_\mathrm{s}$, $\tau$) only affect the perturbations, which BAO distance measurements do not probe. Sampling them would only return their priors, so we exclude them for this analysis. These could be added (see the `logA`, `ns` and `tau` blocks of cobaya's Planck examples) when complementing the BAO measurements with CMB likelihoods.
- DESI BAO alone does not bound $w_a$ from below: its posterior piles up at the prior edge $w_a = -3$, so the result strongly depends on the prior. The chains also mix slowly along the $w_0$–$w_a$ degeneracy. The runs were therefore continued down to `Rminus1_stop: 0.003`, which gives $R-1 = 0.014$ between the 4 independent runs. Adding CMB or supernova data breaks the degeneracy and converges much faster. Refer to [this paper](https://arxiv.org/abs/2503.14738) for more details on BAO+CMB(+SNe) implementations.
- The contents in the repository were created based on my internship project [de-eos-internship-project](https://github.com/rishabhranjan2002/de-eos-internship-project), and part of the code has been reorganised and refactored into a self-consistent form using Claude Opus 5.5.
