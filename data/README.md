# Data directory

Raw licensed observations and generated panels are ignored by Git. The only
tracked source-data description is the metadata-only
[`data_inventory.md`](data_inventory.md).

- Put downloads anywhere below the data root passed to
  `prepare_scs_inputs`.
- Generated author-compatible CSVs go to `processed/managed_portfolios/`.
- Temporary streamed partitions go to `processed/scratch_work/`.
- Do not commit raw data, sample observations, or managed portfolio returns.

See [`../DATA_REQUIREMENTS.md`](../DATA_REQUIREMENTS.md) for exact filenames
and schemas.
