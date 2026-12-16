"""Generate synthetic healthcare-claims seed files for the dbt project.

All data is random and fictional. No real members, providers or claims.
Usage: python scripts/generate_data.py --members 500 --claims 5000
"""
import argparse
import csv
import logging
import random
from datetime import date, timedelta
from pathlib import Path

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
log = logging.getLogger("generate_data")

SPECIALTIES = ["Family Medicine", "Cardiology", "Orthopedics", "Pediatrics", "Radiology", "Emergency Medicine"]
STATES = ["MI", "IL", "IN", "OH", "WI"]
PLANS = ["COMMERCIAL", "MEDICARE", "MEDICAID"]
STATUSES = ["PAID", "PAID", "PAID", "DENIED", "PENDING"]
CPT = {"99213": 120, "99214": 180, "93000": 60, "71046": 90, "29881": 2400, "99283": 450}


def write_csv(path: Path, header: list, rows: list) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)
    log.info("wrote %s rows to %s", len(rows), path)


def main(members: int, providers: int, claims: int, seed: int, out: Path) -> None:
    if min(members, providers, claims) <= 0:
        raise ValueError("members, providers and claims must be positive")
    rng = random.Random(seed)
    start = date(2025, 1, 1)

    member_rows = []
    for i in range(1, members + 1):
        dob = date(1940, 1, 1) + timedelta(days=rng.randint(0, 30000))
        member_rows.append([f"M{i:06d}", dob.isoformat(), rng.choice(["F", "M"]),
                            rng.choice(STATES), rng.choice(PLANS),
                            (start + timedelta(days=rng.randint(0, 200))).isoformat()])
    write_csv(out / "raw_members.csv",
              ["member_id", "date_of_birth", "sex", "state", "plan_type", "enrolled_at"], member_rows)

    provider_rows = [[f"P{i:05d}", f"Provider {i}", rng.choice(SPECIALTIES), rng.choice(STATES)]
                     for i in range(1, providers + 1)]
    write_csv(out / "raw_providers.csv", ["provider_id", "provider_name", "specialty", "state"], provider_rows)

    claim_rows = []
    for i in range(1, claims + 1):
        code = rng.choice(list(CPT))
        billed = round(CPT[code] * rng.uniform(0.8, 1.6), 2)
        status = rng.choice(STATUSES)
        paid = round(billed * rng.uniform(0.4, 0.9), 2) if status == "PAID" else 0.0
        svc = start + timedelta(days=rng.randint(0, 540))
        loaded = svc + timedelta(days=rng.randint(1, 45))
        claim_rows.append([f"C{i:08d}", rng.choice(member_rows)[0], rng.choice(provider_rows)[0],
                           svc.isoformat(), code, billed, paid, status, f"{loaded.isoformat()} 08:00:00"])
    write_csv(out / "raw_claims.csv",
              ["claim_id", "member_id", "provider_id", "service_date", "procedure_code",
               "billed_amount", "paid_amount", "claim_status", "loaded_at"], claim_rows)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--members", type=int, default=500)
    p.add_argument("--providers", type=int, default=60)
    p.add_argument("--claims", type=int, default=5000)
    p.add_argument("--seed", type=int, default=42)
    p.add_argument("--out", type=Path, default=Path("seeds"))
    a = p.parse_args()
    main(a.members, a.providers, a.claims, a.seed, a.out)
