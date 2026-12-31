"""Generate the synthetic retail batches in data/. Deterministic: same seed, same files.

batch_01 is the initial load. batch_02 adds new rows and changes existing ones.
Both contain deliberate defects, marked "DEFECT" below.
"""

import csv
import random
import sys
from datetime import datetime, timedelta
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src" / "ingestion"))

from bronze_autoloader import ENTITIES  # noqa: E402

FIRST = "Ava Ben Chloe Dan Ella Finn Grace Hugo Isla Jack Kira Leo Maya Noah Olive Priya".split()
LAST = "Adams Brown Clark Diaz Evans Foster Garcia Hall Ito Jones Khan Lee Moore Novak".split()
CITIES = [
    ("Austin", "TX"), ("Dallas", "TX"), ("Seattle", "WA"), ("Denver", "CO"),
    ("Chicago", "IL"), ("Boston", "MA"), ("Miami", "FL"), ("San Diego", "CA"),
]  # fmt: skip
CATALOGUE = {
    "Electronics": ["Headphones", "Keyboard", "Webcam", "Smart Speaker", "Charger"],
    "Home": ["Desk Lamp", "Blanket", "Coffee Maker", "Cookware Set", "Storage Bin"],
    "Outdoors": ["Tent", "Backpack", "Water Bottle", "Camp Chair", "Headlamp"],
    "Apparel": ["Rain Jacket", "Running Shoes", "Wool Socks", "Cap", "Hoodie"],
}


def make_customer(rng: random.Random, number: int, created: datetime) -> dict:
    first, last, (city, state) = rng.choice(FIRST), rng.choice(LAST), rng.choice(CITIES)
    return {
        "customer_id": f"C{number:04d}", "first_name": first, "last_name": last,
        "email": f"{first}.{last}{number}@example.com".lower(), "city": city, "state": state,
        "segment": rng.choice(["consumer", "consumer", "small_business", "corporate"]),
        "created_at": created, "updated_at": created,
    }  # fmt: skip


def make_orders(rng, numbers, customers, products, start: datetime, days: int):
    orders, items = [], []
    for number in numbers:
        ts = start + timedelta(days=rng.randrange(days), minutes=rng.randrange(1440))
        order_id = f"O{number:05d}"
        orders.append({
            "order_id": order_id, "customer_id": rng.choice(customers)["customer_id"],
            "order_ts": ts,
            "status": rng.choices(
                ["completed", "shipped", "pending", "cancelled", "returned"], [70, 12, 8, 6, 4]
            )[0],
            "channel": rng.choice(["web", "web", "mobile", "store"]), "updated_at": ts,
        })  # fmt: skip
        for line, product in enumerate(rng.sample(products, rng.randint(1, 4)), start=1):
            items.append({
                "order_id": order_id, "line_number": line, "product_id": product["product_id"],
                "quantity": rng.randint(1, 5), "unit_price": product["list_price"],
                "discount_pct": rng.choice([0, 0, 0, 0.05, 0.1, 0.2]), "updated_at": ts,
            })  # fmt: skip
    return orders, items


def build_batches(seed: int = 42) -> dict[str, dict[str, list[dict]]]:
    rng = random.Random(seed)
    start = datetime(2026, 1, 1)
    customers = [
        make_customer(rng, n, start + timedelta(days=rng.randrange(200))) for n in range(1, 61)
    ]
    products = []
    for category, names in CATALOGUE.items():
        for name in names:
            cost = round(rng.uniform(5, 120), 2)
            products.append({
                "product_id": f"P{len(products) + 1:03d}", "product_name": name,
                "category": category, "unit_cost": cost,
                "list_price": round(cost * rng.uniform(1.3, 2.2), 2), "updated_at": start,
            })  # fmt: skip
    orders, items = make_orders(rng, range(1, 401), customers, products, start, 270)
    first = {
        "customers": [dict(r) for r in customers],
        "products": [dict(r) for r in products],
        "orders": [dict(r) for r in orders],
        "order_items": [dict(r) for r in items],
    }
    first["customers"] += [
        dict(first["customers"][4]),  # DEFECT: exact duplicate
        {**first["customers"][7], "customer_id": ""},  # DEFECT: missing key
    ]
    first["customers"][10]["email"] = "not-an-email"  # DEFECT: invalid email
    first["customers"][11]["state"] = " tx "  # DEFECT: untrimmed, wrong case
    first["orders"][20]["order_ts"] = "2026-13-45"  # DEFECT: impossible date
    first["orders"][30]["status"] = "COMPLETED "  # DEFECT: inconsistent casing
    first["order_items"][15]["quantity"] = -3  # DEFECT: negative quantity
    first["order_items"][25]["unit_price"] = "free"  # DEFECT: not a number
    first["order_items"][35]["product_id"] = "P999"  # DEFECT: unknown product

    second_start = datetime(2026, 10, 1)
    new_customers = [
        make_customer(rng, n, second_start + timedelta(days=n - 61)) for n in range(61, 71)
    ]
    moved = []
    for customer in rng.sample(customers, 8):  # changes that create SCD2 history
        city, state = rng.choice([c for c in CITIES if c[0] != customer["city"]])
        moved.append({**customer, "city": city, "state": state, "updated_at": second_start})
    repriced = [
        {**p, "list_price": round(p["list_price"] * 1.1, 2), "updated_at": second_start}
        for p in products[:3]
    ]
    all_products = repriced + products[3:]
    new_orders, new_items = make_orders(
        rng, range(401, 521), customers + new_customers, all_products, second_start, 60
    )
    closed = [
        {**o, "status": "completed", "updated_at": second_start}
        for o in orders if o["status"] == "pending"
    ]  # fmt: skip
    new_items[5]["quantity"] = 0  # DEFECT: zero quantity
    new_orders.append(dict(new_orders[0]))  # DEFECT: exact duplicate
    stale = {**customers[0], "city": "Stale City", "updated_at": start - timedelta(days=30)}
    second = {
        "customers": new_customers + moved + [stale],  # DEFECT: older than the loaded version
        "products": repriced,
        "orders": new_orders + closed,
        "order_items": new_items,
    }
    return {"batch_01": first, "batch_02": second}


def main() -> None:
    root = Path(__file__).resolve().parents[1] / "data"
    for batch, entities in build_batches().items():
        for entity, rows in entities.items():
            path = root / batch / entity / f"{entity}_{batch}.csv"
            path.parent.mkdir(parents=True, exist_ok=True)
            with path.open("w", newline="", encoding="utf-8") as handle:
                writer = csv.DictWriter(handle, ENTITIES[entity], lineterminator="\n")
                writer.writeheader()
                writer.writerows(rows)
            print(f"{path.relative_to(root)}: {len(rows)} rows")


if __name__ == "__main__":
    main()
