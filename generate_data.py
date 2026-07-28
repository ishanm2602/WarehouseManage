"""
Generates simple, realistic sample data for the WMS project
and loads it into wms.db
"""
import sqlite3
import random
from datetime import datetime, timedelta
from faker import Faker

fake = Faker()
random.seed(42)
Faker.seed(42)

conn = sqlite3.connect("wms.db")
cur = conn.cursor()

with open("schema.sql") as f:
    cur.executescript(f.read())

# ---------------- Warehouses ----------------
warehouses = [
    (1, "Delhi Warehouse", "Delhi"),
    (2, "Mumbai Warehouse", "Mumbai"),
    (3, "Bangalore Warehouse", "Bangalore"),
]
cur.executemany("INSERT INTO warehouses VALUES (?,?,?)", warehouses)

# ---------------- Suppliers ----------------
suppliers = [(i, fake.company(), fake.city()) for i in range(1, 11)]
cur.executemany("INSERT INTO suppliers VALUES (?,?,?)", suppliers)

# ---------------- Customers ----------------
customers = [(i, fake.company() if random.random() > 0.5 else fake.name(), fake.city()) for i in range(1, 51)]
cur.executemany("INSERT INTO customers VALUES (?,?,?)", customers)

# ---------------- Products ----------------
categories = ["Electronics", "Apparel", "Home & Kitchen", "Grocery", "Stationery"]
products = []
for i in range(1, 51):
    cat = random.choice(categories)
    unit_cost = round(random.uniform(50, 2000), 2)
    unit_price = round(unit_cost * random.uniform(1.2, 1.6), 2)
    products.append((i, f"{fake.word().title()} {cat[:-1] if cat.endswith('s') else cat}",
                      cat, unit_cost, unit_price, random.randint(20, 80), random.randint(1, 10)))
cur.executemany("INSERT INTO products VALUES (?,?,?,?,?,?,?)", products)

conn.commit()

START_DATE = datetime(2025, 6, 1)
END_DATE = datetime(2026, 7, 1)

def random_date(start=START_DATE, end=END_DATE):
    return start + timedelta(days=random.randint(0, (end - start).days))

# ---------------- Purchase Orders (inbound) ----------------
po_rows = []
n_pos = 300
for po_id in range(1, n_pos + 1):
    product_id = random.randint(1, 50)
    supplier_id = random.randint(1, 10)
    warehouse_id = random.randint(1, 3)
    quantity = random.randint(50, 400)
    order_date = random_date(START_DATE, END_DATE - timedelta(days=20))
    expected_date = order_date + timedelta(days=random.randint(3, 15))

    if expected_date > END_DATE - timedelta(days=2):
        status, received_date = "pending", None
    elif random.random() < 0.07:
        status, received_date = "cancelled", None
    else:
        status = "received"
        delay = random.choice([0, 0, 0, 1, 2, 3, 5])
        received_date = expected_date + timedelta(days=delay)

    po_rows.append((po_id, product_id, supplier_id, warehouse_id, quantity,
                     order_date.date().isoformat(), expected_date.date().isoformat(),
                     received_date.date().isoformat() if received_date else None, status))

cur.executemany("INSERT INTO purchase_orders VALUES (?,?,?,?,?,?,?,?,?)", po_rows)
conn.commit()

# ---------------- Sales Orders (outbound) ----------------
so_rows = []
n_sos = 1200
for so_id in range(1, n_sos + 1):
    product_id = random.randint(1, 50)
    customer_id = random.randint(1, 50)
    warehouse_id = random.randint(1, 3)
    quantity = random.randint(1, 20)
    order_date = random_date(START_DATE, END_DATE - timedelta(days=10))
    promised_date = order_date + timedelta(days=random.choice([1, 2, 3, 4, 5]))

    if order_date > END_DATE - timedelta(days=5):
        status, shipped_date = "pending", None
    elif random.random() < 0.05:
        status, shipped_date = "cancelled", None
    else:
        status = "shipped"
        delay = random.choice([-1, 0, 0, 0, 1, 2, 3])
        shipped_date = promised_date + timedelta(days=delay)
        if shipped_date < order_date:
            shipped_date = order_date + timedelta(days=1)

    so_rows.append((so_id, product_id, customer_id, warehouse_id, quantity,
                     order_date.date().isoformat(), promised_date.date().isoformat(),
                     shipped_date.date().isoformat() if shipped_date else None, status))

cur.executemany("INSERT INTO sales_orders VALUES (?,?,?,?,?,?,?,?,?)", so_rows)
conn.commit()

# ---------------- Build current inventory from received POs minus shipped SOs ----------------
cur.execute("""
    SELECT warehouse_id, product_id, SUM(quantity)
    FROM purchase_orders WHERE status = 'received'
    GROUP BY warehouse_id, product_id
""")
inbound_totals = {(w, p): q for w, p, q in cur.fetchall()}

cur.execute("""
    SELECT warehouse_id, product_id, SUM(quantity)
    FROM sales_orders WHERE status = 'shipped'
    GROUP BY warehouse_id, product_id
""")
outbound_totals = {(w, p): q for w, p, q in cur.fetchall()}

inventory_rows = []
all_keys = set(inbound_totals.keys()) | set(outbound_totals.keys())
for (w, p) in all_keys:
    on_hand = inbound_totals.get((w, p), 0) - outbound_totals.get((w, p), 0)
    if on_hand < 0:
        on_hand = 0  # simple project: floor at zero rather than model backorders
    inventory_rows.append((w, p, on_hand))

cur.executemany("INSERT INTO inventory VALUES (?,?,?)", inventory_rows)
conn.commit()

print("Data generation complete.")
print("Warehouses:", len(warehouses))
print("Suppliers:", len(suppliers))
print("Customers:", len(customers))
print("Products:", len(products))
print("Purchase Orders:", len(po_rows))
print("Sales Orders:", len(so_rows))
print("Inventory rows:", len(inventory_rows))

conn.close()
