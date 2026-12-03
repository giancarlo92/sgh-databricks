"""Full source projection for SGH financial operations.

Amounts arrive as decimal text from PostgreSQL to keep their precision until Silver.
"""

from projected import CONTRACTS, contract_batch, read_contract

CONTRACT = read_contract(CONTRACTS / "base" / "economia.json")
BATCH = contract_batch(CONTRACT, "economia")
TABLE_KEYS = BATCH.keys
INCREMENTAL = tuple(sorted(BATCH.incremental))
