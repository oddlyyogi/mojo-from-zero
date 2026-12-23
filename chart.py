import csv

import matplotlib.pyplot as plt

rows = list(csv.DictReader(open("sweep.csv")))
fig, axes = plt.subplots(1, 2, figsize=(12, 5))
titles = {
    "denoise": "photo width and height",
    "blur": "blur radius (2048 x 2048)",
}
for axis, job in zip(axes, titles):
    mine = [r for r in rows if r["job"] == job]
    sizes = [int(r["size"]) for r in mine]
    cpu = [float(r["cpu_ms"]) for r in mine]
    gpu = [float(r["gpu_ms"]) for r in mine]
    axis.plot(sizes, cpu, "o-", label="CPU, all cores")
    axis.plot(sizes, gpu, "s-", label="GPU, copies included")
    axis.set(xscale="log", yscale="log", title=job)
    axis.set(xlabel=titles[job], ylabel="milliseconds")
    axis.set_xticks(sizes, [str(s) for s in sizes])
    axis.minorticks_off()
    axis.legend()
fig.tight_layout()
fig.savefig("sweep.png", dpi=150)
print("saved sweep.png")
