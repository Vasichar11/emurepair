import argparse
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns
import re
from pathlib import Path
from matplotlib.colors import ListedColormap
from matplotlib.patches import Patch
from collections import defaultdict

# --- Parse command-line argument ---
parser = argparse.ArgumentParser(description="Analyze plate sizes per emulsion cell.")
parser.add_argument("brick_dir", type=str, help="Path to the brick directory containing cell folders")
args = parser.parse_args()

brick_dir = Path(args.brick_dir)
brick_name = brick_dir.parent.name
entries = []

# --- Scan all pXXX folders and get size in MB ---
for plate_dir in brick_dir.glob("*/" + brick_name + "/p???"):
    if plate_dir.is_dir():
        size_bytes = sum(
            f.lstat().st_size for f in plate_dir.rglob("*")
            if f.is_file() and not f.name.endswith(".raw.root")
        )
        size_MB = size_bytes / (1024 * 1024)
        path = str(plate_dir)
        cell_match = re.search(r'cell_(\d+)_(\d+)', path)
        plate_match = re.search(r'p\d{3}', path)
        if cell_match and plate_match:
            entries.append({
                "x": int(cell_match.group(1)),
                "y": int(cell_match.group(2)),
                "cell": f"cell_{cell_match.group(1)}_{cell_match.group(2)}",
                "plate": plate_match.group(),
                "size_MB": size_MB
            })

df = pd.DataFrame(entries)

global_avg = df["size_MB"].mean()
global_std = df["size_MB"].std()

# Define dynamic size classification function
def size_category(size):
    if size < 0.3 * global_avg:
        return 'low'
    elif size < 0.5 * global_avg:
        return 'medium'
    elif size < 0.75 * global_avg:
        return 'high'
    else:
        return 'ok'

# Apply classification
df['category'] = df['size_MB'].apply(size_category)

# --- Format display strings and build color grid ---
display_data = {}
color_grid = {}

for (x, y), group in df.groupby(["x", "y"]):
    avg = group["size_MB"].mean()
    categories = group[group['category'] != 'ok']
    text = f"avg: {avg:.0f} MB"
    # list only the 3 most problematic plates
    if not categories.empty:
        smallest = categories.nsmallest(3, 'size_MB')
        for _, row in smallest.iterrows():
            text += f"\n{row.plate}: {row.size_MB:.0f}M"

    display_data[(x, y)] = text

    # worst case per cell determines color
    if 'low' in group['category'].values:
        low_outliers = group[(group['category'] == 'low')]
        if len(low_outliers) == 1 and low_outliers.iloc[0]['plate'] in ['p001', 'p057']:
            color_grid[(x, y)] = 4  # light red
        else:
            color_grid[(x, y)] = 3  # normal red
    elif 'medium' in group['category'].values:
        color_grid[(x, y)] = 2
    elif 'high' in group['category'].values:
        color_grid[(x, y)] = 1
    else:
        color_grid[(x, y)] = 0

# --- Convert to grid ---
grid_x = sorted(set(df["x"]))
grid_y = sorted(set(df["y"]))
table = [[display_data.get((x, y), "") for y in grid_y] for x in grid_x]
color_vals = [[color_grid.get((x, y), 0) for y in grid_y] for x in grid_x]

# --- Define color map (white, yellow, orange, red) ---
cmap = ListedColormap(["white", "yellow", "orange", "red", "#ffcccc"])  # light red at index 4

# --- Plot ---
fig, ax = plt.subplots(figsize=(len(grid_y) * 1.2, len(grid_x) * 1))
sns.heatmap(color_vals, annot=table, fmt="", cbar=False, ax=ax,
            xticklabels=grid_y, yticklabels=grid_x,
            linewidths=0.5, linecolor='gray', cmap=cmap)

ax.xaxis.set_ticks_position("top")
ax.xaxis.set_label_position("top")
ax.set_xlabel("&2 (Y)")
ax.set_ylabel("&1 (X)")
ax.set_title(f"{brick_dir} – Plate Size Categories (relative to mean ± σ)")
plt.tight_layout()
plt.subplots_adjust(top=0.92)
plt.savefig(f"{brick_name}_cell_grid_sizes.png", dpi=300)
plt.show()
legend_elements = [
    Patch(facecolor='white', edgecolor='gray', label='OK'),
    Patch(facecolor='yellow', edgecolor='gray', label='High (mild)'),
    Patch(facecolor='orange', edgecolor='gray', label='Medium'),
    Patch(facecolor='red', edgecolor='gray', label='Low'),
    Patch(facecolor='#ffcccc', edgecolor='gray', label='Low (p001/p057 only)')
]
ax.legend(handles=legend_elements, bbox_to_anchor=(1.05, 1), loc='upper left', borderaxespad=0.)


# --- Save outliers per severity to CSV files ---
from collections import defaultdict

by_cat = {
    'yellow': defaultdict(list),
    'orange': defaultdict(list),
    'red': defaultdict(list),
}

for _, row in df.iterrows():
    cell = row["cell"]
    plate = row["plate"]
    cat = row["category"]
    if cat == "high":
        by_cat['yellow'][cell].append(plate)
    elif cat == "medium":
        by_cat['orange'][cell].append(plate)
    elif cat == "low":
        by_cat['red'][cell].append(plate)

# Write separate CSVs
for color in ["yellow", "orange", "red"]:
    rows = []
    for cell in sorted(by_cat[color]):
        plates = " ".join(sorted(by_cat[color][cell]))
        rows.append({"cell": cell, "broken_plates": plates})
    if rows:  # only write if not empty
        pd.DataFrame(rows).to_csv(f"{color}.csv", index=False)
        print(f"Saved {len(rows)} cells to {color}.csv")

# Optionally, for 'white.csv' (cells with only OK plates)
ok_cells = set(df["cell"].unique()) - set(by_cat['yellow']) - set(by_cat['orange']) - set(by_cat['red'])
if ok_cells:
    pd.DataFrame([{"cell": c, "broken_plates": ""} for c in sorted(ok_cells)]).to_csv("white.csv", index=False)
    print(f"Saved {len(ok_cells)} cells to white.csv")

# stats
num_cells = df["cell"].nunique()
outliers_df = df[df['category'] != 'ok'][["cell", "plate", "size_MB", "category"]]
outliers_df.sort_values(by=["cell", "plate"], inplace=True)

print(f"\nSummary for {brick_name}:")
print(f"  Total plates scanned: {len(df)}")
print(f"  Total cells found: {num_cells}")
print(f"  Outlier plates flagged: {len(outliers_df)}")
print(f"  Global average plate size: {global_avg:.1f} MB")
