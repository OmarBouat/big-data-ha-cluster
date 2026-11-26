# Matrix Multiplication with Spark

## Goal
Compute the product of two matrices stored as text files using PySpark, then save the result into a text file.

## Input format
Each matrix is stored as one entry per line:

```
row;col;value
```

Example:

```
1;1;1
1;2;1
2;1;2
2;2;3
```

## Files used
- `M.txt` — first matrix
- `N.txt` — second matrix
- `matrix_multiply.py` — Spark application
- `output.txt` — generated result file

## Spark application
The program reads both matrices, joins them on the shared index, multiplies matching values, sums the contributions for each output cell, and writes the final product to a text file.

### Main logic
```python
#!/usr/bin/env python3
"""Multiply two matrices stored as text files using PySpark.

Input format per line:
row;col;value

Example:
1;1;1
1;2;1
"""

from __future__ import annotations

import argparse
import os
from urllib.parse import urlparse

from pyspark.sql import SparkSession


def parse_entry(line: str):
    i, j, value = line.strip().split(";")
    return int(i), int(j), float(value)


def normalize_input_path(path: str) -> str:
    parsed = urlparse(path)
    if parsed.scheme:
        return path
    return f"file://{os.path.abspath(path)}"


def main() -> int:
    parser = argparse.ArgumentParser(description="Compute M x N with Spark")
    parser.add_argument("m_file", help="Path to M.txt")
    parser.add_argument("n_file", help="Path to N.txt")
    parser.add_argument(
        "output_file",
        nargs="?",
        default="output.txt",
        help="Path to output text file (default: output.txt)",
    )
    args = parser.parse_args()

    spark = SparkSession.builder.appName("MatrixMultiply").getOrCreate()
    sc = spark.sparkContext

    m = sc.textFile(normalize_input_path(args.m_file)).filter(lambda x: x.strip())
    n = sc.textFile(normalize_input_path(args.n_file)).filter(lambda x: x.strip())

    # M(i, k) -> emit by k
    m_by_k = m.map(parse_entry).map(lambda t: (t[1], ("M", t[0], t[2])))

    # N(k, j) -> emit by k
    n_by_k = n.map(parse_entry).map(lambda t: (t[0], ("N", t[1], t[2])))

    # Join on the shared index k
    joined = m_by_k.join(n_by_k)

    # For each matching pair, emit contribution to C(i, j)
    contributions = joined.map(
        lambda kv: ((kv[1][0][1], kv[1][1][1]), kv[1][0][2] * kv[1][1][2])
    )

    # Sum contributions for each output cell
    result = contributions.reduceByKey(lambda a, b: a + b)

    # Sort for stable output
    output = result.sortBy(lambda kv: (kv[0][0], kv[0][1])).collect()

    lines = [f"(({key[0]},{key[1]}),{value})" for key, value in output]

    with open(args.output_file, "w", encoding="utf-8") as output_handle:
        output_handle.write("\n".join(lines) + "\n")

    for line in lines:
        print(line)

    print(f"Saved result to: {args.output_file}")

    spark.stop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
```

## Important implementation details
- `normalize_input_path()` makes local paths work correctly with Spark.
- If a path has no URI scheme, it is converted to a `file://...` path.
- This avoids Spark/Hadoop trying to interpret `/vagrant/...` as an HDFS path.

## Commands used

### 1) Run the Spark job on the cluster through YARN
```bash
vagrant ssh master1 -c 'sudo -i -u hadoop spark-submit --master yarn --conf spark.ui.enabled=false /vagrant/matrix_multiply.py /vagrant/M.txt /vagrant/N.txt /tmp/output.txt'
```

### 2) Copy the result back to the shared folder and display it
```bash
vagrant ssh master1 -c 'sudo cp /tmp/output.txt /vagrant/output.txt && sudo chmod a+r /vagrant/output.txt && cat /vagrant/output.txt'
```

## Final result
The final output produced was:

```
((1,1),10.0)
((1,2),14.0)
((1,3),13.0)
((2,1),20.0)
((2,2),16.0)
((2,3),21.0)
((3,1),3.0)
((3,2),5.0)
((3,3),4.0)
```

## Summary
The matrix multiplication worked by running the PySpark script on the Hadoop cluster through YARN, reading the input matrices from the shared `/vagrant` folder, computing the product, writing the result to a text file, and then copying the output back to the shared directory for easy access from the host machine.
