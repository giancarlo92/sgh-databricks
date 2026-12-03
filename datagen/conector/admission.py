"""Full source projection for SGH admissions."""

from projected import CONTRACTS, contract_batch, read_contract

CONTRACT = read_contract(CONTRACTS / "base" / "admision.json")
BATCH = contract_batch(CONTRACT, "admision", flat_baseline="affiliations")
TABLE_KEYS = BATCH.keys
build_snapshot = BATCH.build_snapshot
load_snapshot = BATCH.load_snapshot
process = BATCH.process
