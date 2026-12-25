#!/usr/bin/env python3
"""Parse xcrg 2023.2 HTML code-coverage report into machine-readable summaries.

xcrg 2023.2 writes HTML only for code coverage (the text format is not
supported).  Its dashboard/files pages carry scores, while the per-file pages
carry the exact Total/Covered counts for statement, branch, condition and
toggle.  This script extracts those counts, classifies files (RTL, BPU, IFU,
EXU, TB, UVM library) and writes CSV, JSON and Markdown summaries next to the
HTML report.

Usage:
  xsim_codecov_report.py <report_dir> --scr1 <repo>/scr1 [--meta run_meta.json]

Scope definitions mirror scr1/sim/codecov_report.py (M6):
  BPU = bpred + bht + btb + ibtb + ras
  IFU = scr1_pipe_ifu.sv, EXU = scr1_pipe_exu.sv
  scope = BPU + IFU + EXU; RTL = all scr1/src/** files.
"""

import argparse
import csv
import html
import json
import os
import re
import sys
from collections import OrderedDict

BPU_FILES = [
    "src/core/pipeline/scr1_pipe_bpred.sv",
    "src/core/pipeline/scr1_pipe_bht.sv",
    "src/core/pipeline/scr1_pipe_btb.sv",
    "src/core/pipeline/scr1_pipe_ibtb.sv",
    "src/core/pipeline/scr1_pipe_ras.sv",
]
IFU_FILES = ["src/core/pipeline/scr1_pipe_ifu.sv"]
EXU_FILES = ["src/core/pipeline/scr1_pipe_exu.sv"]
SCOPE_FILES = set(BPU_FILES + IFU_FILES + EXU_FILES)

METRICS = ["stmt", "branch", "cond", "toggle"]


def strip_tags(s):
    s = re.sub(r"<[^>]+>", "", s)
    return html.unescape(s).replace("\xa0", " ").strip()


def parse_files_page(report_dir):
    """Return rows from files.html: id, path, modules, instances, scores..."""
    path = os.path.join(report_dir, "files.html")
    text = open(path, encoding="utf-8", errors="replace").read()
    rows = []
    for tr in re.findall(r"<tr[^>]*>(.*?)</tr>", text, re.S):
        cells = [strip_tags(c) for c in re.findall(r"<td[^>]*>(.*?)</td>", tr, re.S)]
        if len(cells) >= 10 and cells[0].isdigit():
            rows.append({
                "file_id": int(cells[0]),
                "path": cells[1],
                "modules": int(cells[2] or 0),
                "instances": int(cells[3] or 0),
                "stmt_score": float(cells[4] or 0),
                "lines": int(cells[5] or 0),
                "statements": int(cells[6] or 0),
                "branch_score": float(cells[7] or 0),
                "cond_score": float(cells[8] or 0),
                "toggle_score": float(cells[9] or 0),
            })
    if not rows:
        # Do not exit here: let main() write the (empty) summaries and report a
        # uniform exit code 3 together with UNMAPPED/all-zero errors.
        print("xsim_codecov_report: WARNING: no file rows parsed from %s" % path, file=sys.stderr)
    return rows


def parse_dashboard(report_dir):
    """Parse the xcrg dashboard aggregate row."""
    path = os.path.join(report_dir, "dashboard.html")
    if not os.path.isfile(path):
        return {}
    text = open(path, encoding="utf-8", errors="replace").read()
    rows = []
    for tr in re.findall(r"<tr[^>]*>(.*?)</tr>", text, re.S):
        cells = [strip_tags(c) for c in re.findall(r"<td[^>]*>(.*?)</td>", tr, re.S)]
        if len(cells) >= 7:
            rows.append(cells)
    for i, row in enumerate(rows):
        if row and "Total Files" in row[0]:
            if i + 1 >= len(rows):
                return {}
            v = rows[i + 1]
            try:
                return {
                    "total_files": int(v[0]), "total_modules": int(v[1]),
                    "total_instances": int(v[2]),
                    "statement_score": float(v[3]), "branch_score": float(v[4]),
                    "condition_score": float(v[5]), "toggle_score": float(v[6]),
                }
            except (ValueError, IndexError):
                return {}
    return {}


def table_rows(table_html):
    rows = []
    for tr in re.findall(r"<tr[^>]*>(.*?)</tr>", table_html, re.S):
        cells = [strip_tags(c) for c in re.findall(r"<td[^>]*>(.*?)</td>", tr, re.S)]
        if cells:
            rows.append(cells)
    return rows


def parse_detail(file_id, report_dir):
    """Parse exact covered/total counts from file<id>.html."""
    path = os.path.join(report_dir, "file%d.html" % file_id)
    out = {
        "stmt_total": 0, "stmt_covered": 0,
        "branch_total": 0, "branch_covered": 0,
        "cond_total": 0, "cond_covered": 0,
        "toggle_total": 0, "toggle_covered": 0,
        "toggle_vars_total": 0, "toggle_vars_covered": 0,
        "detail_present": False,
    }
    if not os.path.isfile(path):
        return out
    text = open(path, encoding="utf-8", errors="replace").read()
    out["detail_present"] = True

    def first_summary(heading):
        m = re.search(re.escape(heading) + r".*?<table class='fileScoreTable'>(.*?)</table>",
                      text, re.S)
        if not m:
            return None
        rows = table_rows(m.group(1))
        return rows[0] if rows else None

    # Statement / Branch / Condition: Total, Covered, Uncovered, Score.
    for heading, key in (
        ("Statement Coverage Summary", "stmt"),
        ("Branch Coverage Summary", "branch"),
        ("Condition Coverage Summary", "cond"),
    ):
        row = first_summary(heading)
        if row and len(row) >= 3:
            try:
                out[key + "_total"] = int(row[0])
                out[key + "_covered"] = int(row[1])
            except ValueError:
                pass

    # Toggle: two summary tables.  First = variables, second = bits
    # (Total Bits = 2 * signal bits; each bit has 0->1 and 1->0 points).
    m = re.search(r"Toggle Coverage Summary", text)
    if m:
        tables = re.findall(r"<table class='fileScoreTable'>(.*?)</table>",
                            text[m.start():], re.S)
        if tables:
            rows = table_rows(tables[0])
            if rows and len(rows[0]) >= 3:
                try:
                    out["toggle_vars_total"] = int(rows[0][0])
                    out["toggle_vars_covered"] = int(rows[0][1])
                except ValueError:
                    pass
        if len(tables) >= 2:
            for row in table_rows(tables[1]):
                if not row:
                    continue
                label = " ".join(row[0].split()).lower()
                if label.startswith("total bits") and len(row) >= 3:
                    try:
                        out["toggle_total"] = int(row[1])
                        out["toggle_covered"] = int(row[2])
                    except ValueError:
                        pass
    return out


def rel_path(path, scr1):
    try:
        p = os.path.abspath(path)
        if p.startswith(scr1 + os.sep):
            return os.path.relpath(p, scr1)
    except Exception:
        pass
    return path


def classify(rel):
    if rel in SCOPE_FILES:
        if rel in BPU_FILES:
            return "BPU"
        if rel in IFU_FILES:
            return "IFU"
        return "EXU"
    if rel.startswith("src/"):
        return "RTL_OTHER"
    if rel.startswith("tb/") or rel.startswith("sim/"):
        return "TB"
    if "xlnx_uvm_package" in rel or "/xilinx/" in rel or "/Vivado/" in rel:
        return "UVM_LIB"
    return "UNMAPPED"


def pct(covered, total):
    return (100.0 * covered / total) if total else 0.0


def agg(rows, pred):
    sel = [r for r in rows if pred(r)]
    out = {}
    for m in METRICS:
        t = sum(r[m + "_total"] for r in sel)
        c = sum(r[m + "_covered"] for r in sel)
        out[m + "_total"] = t
        out[m + "_covered"] = c
        out[m + "_pct"] = round(pct(c, t), 4)
    # xcrg's dashboard Toggle Coverage Score is the unweighted mean of the
    # per-file toggle scores (verified on the 2-test smoke: 21.9934 -> 21.99),
    # NOT total covered bits / total bits.  Keep both, explicitly labelled.
    tg = [pct(r["toggle_covered"], r["toggle_total"]) for r in sel]
    out["toggle_fileavg_pct"] = round(sum(tg) / len(tg), 4) if tg else 0.0
    out["toggle_vars_total"] = sum(r["toggle_vars_total"] for r in sel)
    out["toggle_vars_covered"] = sum(r["toggle_vars_covered"] for r in sel)
    return out


def fmt_num(x):
    return "%.2f" % x


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("report_dir")
    ap.add_argument("--scr1", default=os.path.abspath("scr1"))
    ap.add_argument("--meta", default=None)
    ap.add_argument("--out-dir", default=None)
    args = ap.parse_args()
    report_dir = os.path.abspath(args.report_dir)
    scr1 = os.path.abspath(args.scr1)
    out_dir = os.path.abspath(args.out_dir or report_dir)
    os.makedirs(out_dir, exist_ok=True)

    rows = parse_files_page(report_dir)
    dashboard = parse_dashboard(report_dir)
    for r in rows:
        r["rel"] = rel_path(r["path"], scr1)
        r["group"] = classify(r["rel"])
        r.update(parse_detail(r["file_id"], report_dir))
    # If a detail page is absent (xcrg segfault after files.html), keep score
    # only; totals stay 0 and are flagged in the summary.
    missing = [r["rel"] for r in rows if not r["detail_present"]]

    groups = OrderedDict()
    groups["ALL"] = rows
    groups["RTL"] = [r for r in rows if r["rel"].startswith("src/")]
    groups["RTL_TB"] = [r for r in rows if r["rel"].startswith("src/") or r["group"] == "TB"]
    groups["SCOPE"] = [r for r in rows if r["rel"] in SCOPE_FILES]
    groups["BPU"] = [r for r in rows if r["rel"] in BPU_FILES]
    groups["IFU"] = [r for r in rows if r["rel"] in IFU_FILES]
    groups["EXU"] = [r for r in rows if r["rel"] in EXU_FILES]
    groups["RTL_OTHER"] = [r for r in rows if r["group"] == "RTL_OTHER"]
    groups["TB"] = [r for r in rows if r["group"] == "TB"]
    groups["UVM_LIB"] = [r for r in rows if r["group"] == "UVM_LIB"]
    groups["UNMAPPED"] = [r for r in rows if r["group"] == "UNMAPPED"]

    summary = OrderedDict()
    for name, sel in groups.items():
        entry = OrderedDict()
        entry["files"] = len(sel)
        entry.update(agg(sel, lambda r: True))
        summary[name] = entry

    meta = None
    if args.meta and os.path.isfile(args.meta):
        try:
            meta = json.load(open(args.meta))
        except Exception as exc:
            print("xsim_codecov_report: cannot read meta: %s" % exc, file=sys.stderr)

    # ---- per-file CSV
    files_csv = os.path.join(out_dir, "codecov_files.csv")
    with open(files_csv, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["group", "relative_path", "file_id", "modules", "instances",
                    "stmt_total", "stmt_covered", "stmt_pct",
                    "branch_total", "branch_covered", "branch_pct",
                    "cond_total", "cond_covered", "cond_pct",
                    "toggle_total", "toggle_covered", "toggle_pct",
                    "toggle_vars_total", "toggle_vars_covered"])
        for r in rows:
            w.writerow([
                r["group"], r["rel"], r["file_id"], r["modules"], r["instances"],
                r["stmt_total"], r["stmt_covered"], fmt_num(pct(r["stmt_covered"], r["stmt_total"])),
                r["branch_total"], r["branch_covered"], fmt_num(pct(r["branch_covered"], r["branch_total"])),
                r["cond_total"], r["cond_covered"], fmt_num(pct(r["cond_covered"], r["cond_total"])),
                r["toggle_total"], r["toggle_covered"], fmt_num(pct(r["toggle_covered"], r["toggle_total"])),
                r["toggle_vars_total"], r["toggle_vars_covered"],
            ])

    # ---- summary CSV
    summary_csv = os.path.join(out_dir, "codecov_summary.csv")
    with open(summary_csv, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["group", "files",
                    "stmt_total", "stmt_covered", "stmt_pct",
                    "branch_total", "branch_covered", "branch_pct",
                    "cond_total", "cond_covered", "cond_pct",
                    "toggle_total", "toggle_covered", "toggle_pct",
                    "toggle_fileavg_pct", "toggle_vars_total", "toggle_vars_covered"])
        for name, e in summary.items():
            w.writerow([name, e["files"],
                        e["stmt_total"], e["stmt_covered"], fmt_num(e["stmt_pct"]),
                        e["branch_total"], e["branch_covered"], fmt_num(e["branch_pct"]),
                        e["cond_total"], e["cond_covered"], fmt_num(e["cond_pct"]),
                        e["toggle_total"], e["toggle_covered"], fmt_num(e["toggle_pct"]),
                        fmt_num(e["toggle_fileavg_pct"]),
                        e["toggle_vars_total"], e["toggle_vars_covered"]])

    # ---- JSON
    js = OrderedDict()
    js["meta"] = meta
    js["xcrg_dashboard"] = dashboard
    js["missing_detail_pages"] = missing
    js["scope_file_sets"] = {"BPU": BPU_FILES, "IFU": IFU_FILES, "EXU": EXU_FILES}
    js["groups"] = summary
    js["files"] = [{
        "group": r["group"], "path": r["rel"], "file_id": r["file_id"],
        "modules": r["modules"], "instances": r["instances"],
        "stmt": {"total": r["stmt_total"], "covered": r["stmt_covered"],
                 "pct": round(pct(r["stmt_covered"], r["stmt_total"]), 4)},
        "branch": {"total": r["branch_total"], "covered": r["branch_covered"],
                   "pct": round(pct(r["branch_covered"], r["branch_total"]), 4)},
        "cond": {"total": r["cond_total"], "covered": r["cond_covered"],
                 "pct": round(pct(r["cond_covered"], r["cond_total"]), 4)},
        "toggle": {"total": r["toggle_total"], "covered": r["toggle_covered"],
                   "pct": round(pct(r["toggle_covered"], r["toggle_total"]), 4),
                   "variables_total": r["toggle_vars_total"],
                   "variables_covered": r["toggle_vars_covered"]},
    } for r in rows]
    json_path = os.path.join(out_dir, "codecov_summary.json")
    with open(json_path, "w") as f:
        json.dump(js, f, indent=2)
        f.write("\n")

    # ---- Markdown
    md = []
    md.append("# xsim 2023.2 code coverage summary\n")
    if meta:
        md.append("Runs: %s passed, %s failed of %s planned; build/design commit `%s`; "
                  "coverage type `%s`." % (
                      meta.get("passed", "?"), meta.get("failed", "?"),
                      meta.get("planned", "?"), meta.get("commit", "?"),
                      meta.get("cc_type", "sbct")))
        md.append("")
    md.append("Scope: RTL = `scr1/src/**`; scope = BPU (bpred+bht+btb+ibtb+ras) + "
              "IFU (`scr1_pipe_ifu.sv`) + EXU (`scr1_pipe_exu.sv`); TB and UVM library "
              "are reported separately. Toggle counts are direction-bit points "
              "(0->1 and 1->0); condition coverage is outcome coverage, not MC/DC; "
              "FSM and MC/DC are not supported by `--cc_type sbct`.")
    if dashboard:
        md.append("xcrg dashboard aggregate: files=%s, modules=%s, instances=%s; "
                  "statement=%.4f, branch=%.4f, condition=%.4f, toggle=%.2f. "
                  "The dashboard toggle value is the unweighted mean of per-file "
                  "toggle scores; the table below also shows bit-weighted toggle "
                  "coverage (covered toggle bit-directions / total bit-directions)." % (
                      dashboard.get("total_files"), dashboard.get("total_modules"),
                      dashboard.get("total_instances"),
                      dashboard.get("statement_score", 0), dashboard.get("branch_score", 0),
                      dashboard.get("condition_score", 0), dashboard.get("toggle_score", 0)))
    md.append("")
    md.append("| group | files | statement | branch | condition | toggle bits | toggle file-avg |")
    md.append("|---|---:|---:|---:|---:|---:|---:|")
    for name, e in summary.items():
        md.append("| %s | %d | %d/%d (%.2f%%) | %d/%d (%.2f%%) | %d/%d (%.2f%%) | %d/%d (%.2f%%) | %.2f%% |" % (
            name, e["files"],
            e["stmt_covered"], e["stmt_total"], e["stmt_pct"],
            e["branch_covered"], e["branch_total"], e["branch_pct"],
            e["cond_covered"], e["cond_total"], e["cond_pct"],
            e["toggle_covered"], e["toggle_total"], e["toggle_pct"],
            e["toggle_fileavg_pct"]))
    md.append("")
    if missing:
        md.append("**Warning:** %d file detail page(s) missing (scores from files.html "
                  "only; counts unavailable): %s\n" % (len(missing), ", ".join(missing)))
    md.append("## Per-file (RTL and scope)\n")
    md.append("| group | file | statement | branch | condition | toggle |")
    md.append("|---|---|---:|---:|---:|---:|")
    for r in rows:
        if r["rel"].startswith("src/"):
            md.append("| %s | `%s` | %d/%d (%.2f%%) | %d/%d (%.2f%%) | %d/%d (%.2f%%) | %d/%d (%.2f%%) |" % (
                r["group"], r["rel"],
                r["stmt_covered"], r["stmt_total"], pct(r["stmt_covered"], r["stmt_total"]),
                r["branch_covered"], r["branch_total"], pct(r["branch_covered"], r["branch_total"]),
                r["cond_covered"], r["cond_total"], pct(r["cond_covered"], r["cond_total"]),
                r["toggle_covered"], r["toggle_total"], pct(r["toggle_covered"], r["toggle_total"])))
    md.append("")
    md_path = os.path.join(out_dir, "codecov_summary.md")
    with open(md_path, "w") as f:
        f.write("\n".join(md) + "\n")

    # ---- Console/text summary
    print("xsim code coverage summary (files: %d; missing detail pages: %d)" % (len(rows), len(missing)))
    if dashboard:
        print("xcrg dashboard: files=%s modules=%s instances=%s; stmt=%.4f branch=%.4f cond=%.4f toggle=%.2f (toggle dashboard = per-file mean; bit-weighted ALL=%.2f%%)" % (
            dashboard.get("total_files"), dashboard.get("total_modules"),
            dashboard.get("total_instances"), dashboard.get("statement_score", 0),
            dashboard.get("branch_score", 0), dashboard.get("condition_score", 0),
            dashboard.get("toggle_score", 0), summary["ALL"]["toggle_pct"]))
    print("%-10s %5s %16s %16s %16s %16s %10s" % ("group", "files", "statement", "branch", "condition", "toggle bits", "tog-fileavg"))
    for name, e in summary.items():
        print("%-10s %5d %7d/%-7d %7d/%-7d %7d/%-7d %7d/%-7d %9.2f%%" % (
            name, e["files"],
            e["stmt_covered"], e["stmt_total"],
            e["branch_covered"], e["branch_total"],
            e["cond_covered"], e["cond_total"],
            e["toggle_covered"], e["toggle_total"], e["toggle_fileavg_pct"]))
        print("%-10s %5s %15.2f%% %15.2f%% %15.2f%% %15.2f%%" % (
            "", "", e["stmt_pct"], e["branch_pct"], e["cond_pct"], e["toggle_pct"]))
    print("wrote: %s" % summary_csv)
    print("wrote: %s" % files_csv)
    print("wrote: %s" % json_path)
    print("wrote: %s" % md_path)
    # Guard against silently mis-mapped/empty reports (e.g. snapshot reused from a
    # different OUT directory: paths in files.html do not match this --scr1 and
    # every file would otherwise look like an unmapped library with zero counts).
    errors = []
    if summary["UNMAPPED"]["files"] > 0:
        errors.append("%d file(s) could not be mapped to src/ or tb/ under %s (UNMAPPED); "
                      "check that the snapshot/cc_dir matches this build (rebuild without --no-build)"
                      % (summary["UNMAPPED"]["files"], scr1))
    if (not rows) or (summary["ALL"]["stmt_total"] == 0 and summary["ALL"]["branch_total"] == 0):
        errors.append("all parsed coverage counts are zero or no files parsed (%d files); report is unusable" % len(rows))
    if errors:
        for e in errors:
            print("xsim_codecov_report: ERROR: %s" % e, file=sys.stderr)
        sys.exit(3)


if __name__ == "__main__":
    main()
