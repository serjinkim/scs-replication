# Shrinking the Cross-Section Replication

Replication project for MIT 15.470 (PhD Asset Pricing).

Original paper: S. Kozak, S. Nagel, and S. Santosh, “Shrinking the Cross-Section,” *Journal of Financial Economics* (2020). [Paper](https://doi.org/10.1016/j.jfineco.2019.06.008)

The original MATLAB code and data are in `scs-og-code/`.

The replication uses a split workflow: the code author works from schemas and
synthetic fixtures, while a separate data executor keeps licensed WRDS data
local and runs the pipeline. Start with:

- [`docs/IMPLEMENTATION_PLAN.md`](docs/IMPLEMENTATION_PLAN.md)
- [`docs/KNOWN_DEVIATIONS.md`](docs/KNOWN_DEVIATIONS.md)
- [`data/HANDOFF.md`](data/HANDOFF.md)
- [`code/HANDOFF.md`](code/HANDOFF.md)
