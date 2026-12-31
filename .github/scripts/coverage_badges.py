"""Export minimal Shields.io endpoint payloads from a canonical Hering report."""

import argparse
import json
from pathlib import Path

METRICS = ("line", "statement", "function", "branch", "condition")


def endpoint(metric, summary, completeness):
    covered, total = summary["covered"], summary["total"]
    if (
        type(covered) is not int
        or type(total) is not int
        or not 0 <= covered <= total
        or completeness not in ("complete", "incomplete", "unknown")
    ):
        raise ValueError(f"Invalid evidence for {metric}")

    if total:
        # Truncate rather than round 99.99% up to an apparent 100%.
        tenths = covered * 1000 // total
        whole, fraction = divmod(tenths, 10)
        percent = f"{whole}.{fraction}%" if fraction else f"{whole}%"
    else:
        percent = "n/a"

    # Show the observed ratio for supported sites, never an apparent 100%
    # when evidence is incomplete or unknown.
    message = percent
    if completeness != "complete" and total and covered == total:
        message = completeness

    if completeness == "unknown":
        color = "lightgrey"
    elif completeness == "incomplete":
        color = "orange"
    elif not total:
        color = "lightgrey"
    else:
        # Informational colour: complete evidence is not a coverage gate pass.
        color = "blue"

    return {
        "schemaVersion": 1,
        "label": metric.capitalize(),
        "message": message,
        "color": color,
    }


def export(report_path, output_dir):
    report = json.loads(report_path.read_text(encoding="utf-8"))
    if report["schema_version"] != 1:
        raise ValueError("Unsupported Hering report schema")

    payloads = {
        metric: endpoint(metric, report["summary"][metric], report["completeness"][metric])
        for metric in METRICS
    }
    output_dir.mkdir(parents=True, exist_ok=True)
    for metric, payload in payloads.items():
        (output_dir / f"{metric}.json").write_text(
            json.dumps(payload, ensure_ascii=False) + "\n", encoding="utf-8"
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    export(args.report, args.output)
