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
