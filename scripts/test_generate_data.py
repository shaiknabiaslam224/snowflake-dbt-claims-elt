import csv
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).parent))
from generate_data import main  # noqa: E402


def test_generates_consistent_files(tmp_path):
    main(members=20, providers=5, claims=200, seed=1, out=tmp_path)
    members = {r["member_id"] for r in csv.DictReader(open(tmp_path / "raw_members.csv"))}
    claims = list(csv.DictReader(open(tmp_path / "raw_claims.csv")))
    assert len(members) == 20 and len(claims) == 200
    assert all(c["member_id"] in members for c in claims)
    assert all(float(c["paid_amount"]) <= float(c["billed_amount"]) for c in claims)
    assert all(float(c["paid_amount"]) == 0 for c in claims if c["claim_status"] == "DENIED")


def test_rejects_non_positive_counts(tmp_path):
    with pytest.raises(ValueError):
        main(members=0, providers=5, claims=10, seed=1, out=tmp_path)


def test_is_deterministic(tmp_path):
    a, b = tmp_path / "a", tmp_path / "b"
    main(10, 3, 50, 7, a)
    main(10, 3, 50, 7, b)
    assert (a / "raw_claims.csv").read_text() == (b / "raw_claims.csv").read_text()
