"""Full source projection and keys for SGH scheduling."""

from projected import CONTRACTS, contract_batch, read_contract

CONTRACT = read_contract(CONTRACTS / "base" / "agendamiento_medico.json")
BATCH = contract_batch(CONTRACT, "agendamiento_medico")
TABLE_KEYS = BATCH.keys
INCREMENTAL = tuple(sorted(BATCH.incremental))
