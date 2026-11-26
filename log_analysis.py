#!/usr/bin/env python3
"""Analyze log files using PySpark RDD operations.

Analyzes:
- Total requests by unique IP
- Total requests by request method
- Total requests by OS

Input format per line:
IP METHOD OS

Example:
43.245.48.37 GET Debain
54.207.57.55 GET Debain
"""

from __future__ import annotations

import argparse
import os
from urllib.parse import urlparse

from pyspark.sql import SparkSession


def normalize_input_path(path: str) -> str:
    """Convert local paths to file:// URIs for Spark compatibility."""
    parsed = urlparse(path)
    if parsed.scheme:
        return path
    return f"file://{os.path.abspath(path)}"


def main() -> int:
    parser = argparse.ArgumentParser(description="Analyze log files with Spark RDD")
    parser.add_argument("log_file", help="Path to logs.txt")
    parser.add_argument(
        "output_dir",
        nargs="?",
        default="log_analysis_output",
        help="Directory for output files (default: log_analysis_output)",
    )
    args = parser.parse_args()

    spark = SparkSession.builder.appName("LogAnalysis").getOrCreate()
    sc = spark.sparkContext

    # Read log file and filter empty lines
    logs = sc.textFile(normalize_input_path(args.log_file)).filter(lambda x: x.strip())

    # Parse each log line into (ip, method, os)
    parsed_logs = logs.map(lambda line: tuple(line.strip().split()))

    # Count requests by unique IP
    print("\n=== Requests by IP ===")
    requests_by_ip = parsed_logs.map(lambda x: (x[0], 1)).reduceByKey(lambda a, b: a + b)
    requests_by_ip_sorted = requests_by_ip.sortBy(lambda x: -x[1]).collect()

    ip_output = []
    for ip, count in requests_by_ip_sorted:
        line = f"{ip}: {count}"
        print(line)
        ip_output.append(line)

    # Count requests by method (GET, POST, PUT, etc.)
    print("\n=== Requests by Method ===")
    requests_by_method = parsed_logs.map(lambda x: (x[1], 1)).reduceByKey(lambda a, b: a + b)
    requests_by_method_sorted = requests_by_method.sortBy(lambda x: -x[1]).collect()

    method_output = []
    for method, count in requests_by_method_sorted:
        line = f"{method}: {count}"
        print(line)
        method_output.append(line)

    # Count requests by OS
    print("\n=== Requests by OS ===")
    requests_by_os = parsed_logs.map(lambda x: (x[2], 1)).reduceByKey(lambda a, b: a + b)
    requests_by_os_sorted = requests_by_os.sortBy(lambda x: -x[1]).collect()

    os_output = []
    for os_name, count in requests_by_os_sorted:
        line = f"{os_name}: {count}"
        print(line)
        os_output.append(line)

    # Create output directory if it doesn't exist
    os.makedirs(args.output_dir, exist_ok=True)

    # Write results to files
    with open(os.path.join(args.output_dir, "requests_by_ip.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(ip_output) + "\n")

    with open(os.path.join(args.output_dir, "requests_by_method.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(method_output) + "\n")

    with open(os.path.join(args.output_dir, "requests_by_os.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(os_output) + "\n")

    print(f"\nResults saved to: {args.output_dir}")

    spark.stop()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
