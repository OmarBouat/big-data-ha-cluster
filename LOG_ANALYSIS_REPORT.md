# Log File Analysis with Spark RDD

## Objective
Analyze web server log files using Apache Spark RDD operations to extract insights about:
1. Total number of requests by unique IP address
2. Total number of requests by HTTP method (GET, POST, PUT, etc.)
3. Total number of requests by Operating System (OS)

## Input Data Format
Each log entry contains three space-separated fields:

```
IP_ADDRESS HTTP_METHOD OS_NAME
```

Example:
```
43.245.48.37 GET Debain
54.207.57.55 GET Debain
216.46.173.126 PUT Debain
```

## Solution Overview
The application uses PySpark RDD operations (not DataFrames) as required. It performs three independent aggregation tasks using `map` and `reduceByKey` operations.

## Implementation Code

```python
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
```

## Key RDD Operations Used

### 1. **textFile()** - Read distributed dataset
```python
logs = sc.textFile(normalize_input_path(args.log_file))
```
- Reads the log file into an RDD
- Each element is a log line

### 2. **map()** - Transform data
```python
parsed_logs = logs.map(lambda line: tuple(line.strip().split()))
```
- Splits each line into (IP, METHOD, OS)
- Creates tuples for structured processing

### 3. **reduceByKey()** - Aggregate by key
```python
requests_by_ip = parsed_logs.map(lambda x: (x[0], 1)).reduceByKey(lambda a, b: a + b)
```
- Maps each IP to a count of 1
- Uses `reduceByKey` to sum up counts for duplicate IPs
- Same pattern used for METHOD and OS fields

### 4. **sortBy()** - Order results
```python
requests_by_ip_sorted = requests_by_ip.sortBy(lambda x: -x[1])
```
- Sorts by count in descending order (highest first)
- Negative value `-x[1]` ensures descending order

### 5. **collect()** - Return to driver
```python
requests_by_ip_sorted = requests_by_ip.sortBy(lambda x: -x[1]).collect()
```
- Brings RDD data back to the driver for printing/writing

## Execution Command
```bash
vagrant ssh master1 -c 'sudo -i -u hadoop spark-submit --master yarn --conf spark.ui.enabled=false /vagrant/log_analysis.py /vagrant/logs.txt /tmp/log_analysis_output'
```

- `--master yarn`: Run on the full Hadoop cluster via YARN
- `/vagrant/log_analysis.py`: Path to the Spark application
- `/vagrant/logs.txt`: Input log file
- `/tmp/log_analysis_output`: Output directory on the cluster VM

## Results

### Requests by IP Address
```
216.46.173.126: 3
54.167.122.205: 3
54.207.57.55: 2
54.73.104.54: 2
54.183.198.11: 2
43.245.48.37: 1
```
**Insight:** Two IPs (216.46.173.126 and 54.167.122.205) made the most requests (3 each).

### Requests by HTTP Method
```
GET: 9
POST: 3
PUT: 1
```
**Insight:** GET is the dominant request method (9 out of 13 total requests, ~69%).

### Requests by Operating System
```
Debain: 8
Ubuntu: 3
CentOS: 2
```
**Insight:** Debain users made the majority of requests (8 out of 13, ~62%).

## Output Files
Three separate output files are generated in the `log_analysis_output` directory:
- `requests_by_ip.txt` - IP addresses and their request counts
- `requests_by_method.txt` - HTTP methods and their request counts
- `requests_by_os.txt` - Operating systems and their request counts

## Summary
This Spark RDD application demonstrates distributed log analysis using core RDD operations. By leveraging the YARN cluster, it processes log files in parallel and produces aggregated insights about request patterns, request methods, and client operating systems. The approach scales to much larger log files by distributing the computation across all available cluster nodes.
