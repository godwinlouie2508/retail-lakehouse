import csv
from pathlib import Path

import pytest
from bronze_autoloader import ENTITIES, string_schema
from generate_sample_data import build_batches

DATA = Path(__file__).resolve().parents[1] / "data"


@pytest.mark.parametrize("batch", ["batch_01", "batch_02"])
@pytest.mark.parametrize("entity", ENTITIES)
def test_csv_header_matches_ingestion_schema(batch, entity):
    files = list((DATA / batch / entity).glob("*.csv"))
    assert files, f"no files for {batch}/{entity}"
    for path in files:
        with path.open(encoding="utf-8") as handle:
            assert next(csv.reader(handle)) == ENTITIES[entity]


def test_generator_is_deterministic():
    assert build_batches() == build_batches()


def test_bronze_columns_are_all_strings():
    assert string_schema(["a", "b"]) == "a STRING, b STRING"
