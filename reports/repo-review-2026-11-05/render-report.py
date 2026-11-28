#!/usr/bin/env python3
"""Render the review from sanitized evidence; no network or external assets."""

import collections
import html
import json
from pathlib import Path
from urllib.parse import quote

HERE = Path(__file__).resolve().parent
DATA = json.loads((HERE / "report-data.json").read_text())


def esc(value):
    """Treat every evidence field as text, including shell fragments."""
    return html.escape(str(value), quote=True)


def pretty(value):
    return "<pre>" + esc(json.dumps(value, indent=2)) + "</pre>"


def source_link(source):
    return f'<a href="{esc(source["url"])}" rel="noreferrer">{esc(source["title"])}</a>'


def finding_card(finding):
    references = []
    for evidence in finding.get("evidence", []):
        path = evidence["file"]
        label = path + (":" + str(evidence["line"]) if evidence.get("line") else "")
        references.append(f'<a href="../../{quote(path)}"><code>{esc(label)}</code></a>')
    references.extend(source_link(s) for s in finding.get("sources", []))
    extra = ""
    for key, label in [("recommendation", "Next step"), ("limitation", "Validation limit")]:
        if finding.get(key):
            extra += f'<p><b>{label}.</b> {esc(finding[key])}</p>'
    return f'''<article class="finding" id="{esc(finding['id'])}" data-state="{esc(finding['state'])}" data-area="{esc(finding['area'])}">
      <div class="meta"><span class="badge {esc(finding['severity'])}">{esc(finding['severity'])}</span>
      <span>{esc(finding['id'])} · {esc(finding['area'])}</span><span class="state">{esc(finding['state'])}</span></div>
      <h3><a href="#{esc(finding['id'])}">{esc(finding['title'])}</a></h3>
      <p>{esc(finding['summary'])}</p>
      <details><summary>Evidence and next step</summary><p class="references">{'<br>'.join(references)}</p>
      <p><b>Review status.</b> {esc(finding['status'])}</p>{extra}</details></article>'''


def proposals(items):
    return "".join(
        f'<article class="proposal"><h3>{esc(item["title"])}</h3><p>{esc(item["detail"])}</p></article>'
        for item in items
    )


counts = collections.Counter(f["state"] for f in DATA["findings"])
stats = "".join(
    f'<div><strong>{value}</strong><span>{esc(label)}</span></div>'
    for label, value in [("tracked files reviewed", DATA["tracked_files_reviewed"]), *counts.items()]
)
cards = "".join(finding_card(f) for f in sorted(DATA["findings"], key=lambda f: (f["severity"], f["id"])))
areas = "".join(f'<option>{esc(a)}</option>' for a in sorted({f["area"] for f in DATA["findings"]}))
states = "".join(f'<option>{esc(s)}</option>' for s in counts)
check_rows = "".join(
    f'<tr><td>{esc(c["area"])}</td><td>{esc(c["name"])}</td><td>{esc(c["result"])}</td><td>{esc(c["detail"])}</td></tr>'
    for c in DATA["checks"]
)
inventory_rows = "".join(
    f'<tr><td><code>{esc(i["path"])}</code></td><td>{"edited" if i["modified"] else "reviewed"}</td><td>{esc(i["review"])}</td><td><code>{i["sha256"][:12]}</code></td></tr>'
    for i in DATA["inventory"]
)
ha_cards = ""
for item in DATA["home_assistant"]:
    citation = source_link({"url": item["source"], "title": "Official documentation"}) if item["source"] else "Proposed local workflow"
    ha_cards += f'<article class="proposal"><h3>{esc(item["title"])}</h3><p>{esc(item["proposal"])}</p><p><b>Try it:</b> {esc(item["verification"])}</p><p>{citation}</p></article>'
limits = "".join(f"<li>{esc(line)}</li>" for line in DATA["limits"])
logs = "".join(
    f'<details><summary>{label}</summary>{pretty(value)}</details>'
    for label, value in [
        ("System, authentication and login records", DATA["reviews"]["system"]["logs"]),
        ("Herdr, ARC, relays, OpenCode, OpenRig and WorkIQ", DATA["reviews"]["ai"]["logs"]),
        ("Desktop and user-service warnings", DATA["reviews"]["home"]["log_review"]),
        ("Credential-bearing sudo argument counts (no values)", DATA["credential_log_summary"]),
        ("Inaccessible log checks", DATA["extra_log_availability"]),
        ("Shell workflow counts (read-only Atuin aggregation)", DATA["usage"]),
        ("Process and memory-pressure snapshot", DATA["reviews"]["home"]["performance_snapshot"]),
    ]
)

CSS = """
:root{color-scheme:light;--ink:#18302e;--muted:#526865;--paper:#f3f5ef;--card:#fff;--line:#d8dfd6;--accent:#176654}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.6 system-ui,sans-serif}
main{max-width:1120px;margin:auto;padding:45px 25px 80px}header{padding:18px 0 32px}h1{font-size:clamp(2rem,5vw,3.5rem);line-height:1.1;letter-spacing:-.04em;margin:16px 0}h2{font-size:1.8rem;line-height:1.2;margin:0 0 18px}h3{line-height:1.35;margin:12px 0}p{margin:10px 0 18px}a{color:var(--accent);text-underline-offset:3px}h3 a{color:inherit;text-decoration:none}a:hover{text-decoration:underline}.eyebrow{font-size:13px;text-transform:uppercase;letter-spacing:.12em;color:var(--muted)}.lead{font-size:1.18rem;max-width:850px}.subtle{color:var(--muted);font-size:14px}.stats{display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin:25px 0}.stats div{background:var(--card);padding:18px;border:1px solid var(--line);border-radius:9px}.stats strong{display:block;font-size:30px;line-height:1.2}.stats span{font-size:13px;color:var(--muted)}nav{display:flex;gap:16px;flex-wrap:wrap;padding:15px 0;border-top:1px solid var(--line);border-bottom:1px solid var(--line)}section{padding-top:42px;scroll-margin-top:15px}.callout{padding:20px 24px;border-left:4px solid var(--accent);background:#e4eee5;margin:22px 0}.callout p:last-child{margin-bottom:0}.filters{display:flex;flex-wrap:wrap;gap:12px;padding:15px;background:#e8ede5;border-radius:9px;margin:20px 0}.filters label{display:flex;flex-direction:column;font-size:13px;gap:4px}.filters label:first-child{flex:1;min-width:230px}input,select,button{font:inherit;padding:9px 12px;border:1px solid #adbeb3;border-radius:5px;background:white;color:var(--ink)}button{cursor:pointer}.finding{background:var(--card);padding:24px;border:1px solid var(--line);border-radius:9px;margin:16px 0;scroll-margin-top:20px}.finding:target{outline:3px solid #6e9b81}.meta{display:flex;gap:12px;align-items:center;flex-wrap:wrap;font-size:12px;color:var(--muted)}.badge{border-radius:5px;background:#e3e8df;padding:2px 7px;font-weight:750;color:var(--ink)}.P1{background:#f6d8d2;color:#813326}.P2{background:#f4e8c9;color:#694e1f}.state{margin-left:auto;font-weight:650}summary{cursor:pointer;color:var(--accent);font-weight:600}details{margin:14px 0}pre{font-size:12px;line-height:1.65;overflow:auto;max-height:600px;padding:18px;background:#eaf0e8;border-radius:8px}code{font:13px/1.5 ui-monospace,monospace;overflow-wrap:anywhere}.references{line-height:1.85}.grid{display:grid;grid-template-columns:1fr 1fr;gap:16px}.proposal{background:var(--card);border:1px solid var(--line);padding:22px;border-radius:9px}.proposal p{font-size:15px}.table-scroll{overflow:auto}table{border-collapse:collapse;width:100%;font-size:13px;background:white}td,th{padding:12px;text-align:left;border-bottom:1px solid var(--line);vertical-align:top}th{background:#e6ece2}li{padding:5px 0}footer{border-top:1px solid var(--line);margin-top:40px;padding-top:20px;color:var(--muted);font-size:13px}[hidden]{display:none!important}
@media(max-width:700px){main{padding:24px 15px}.stats{grid-template-columns:1fr 1fr}.grid{grid-template-columns:1fr}.state{margin-left:0}.finding{padding:18px}}
@media print{.filters,nav,button{display:none!important}main{max-width:none;padding:0}body{background:white;font-size:11pt}.finding,.proposal{break-inside:avoid}.grid{display:block}.proposal{margin:10px 0}pre{max-height:none;white-space:pre-wrap}.finding[hidden]{display:block!important}section{padding-top:20px}.stats{grid-template-columns:repeat(4,1fr)}}
"""

# Filtering only inspects already-rendered text; no data or user input becomes HTML.
JS = """
const cards=[...document.querySelectorAll('.finding')];
const search=document.getElementById('search'),state=document.getElementById('state'),area=document.getElementById('area');
function apply(){const words=search.value.toLowerCase().trim().split(/\\s+/).filter(Boolean);let count=0;for(const card of cards){const visible=(!state.value||card.dataset.state===state.value)&&(!area.value||card.dataset.area===area.value)&&words.every(w=>card.textContent.toLowerCase().includes(w));card.hidden=!visible;if(visible)count++;}document.getElementById('count').textContent=`${count} of ${cards.length} findings shown`;}
for(const element of [search,state,area])element.addEventListener('input',apply);
document.getElementById('reset').addEventListener('click',()=>{search.value='';state.value='';area.value='';apply();});
document.getElementById('print').addEventListener('click',()=>window.print());
function reveal(){const id=decodeURIComponent(location.hash.slice(1)),card=cards.find(c=>c.id===id);if(!card)return;search.value='';state.value='';area.value='';apply();card.querySelector('details').open=true;card.scrollIntoView();}
window.addEventListener('hashchange',reveal);
let printState;window.addEventListener('beforeprint',()=>{printState=[...document.querySelectorAll('details')].map(d=>[d,d.open]);document.querySelectorAll('details').forEach(d=>d.open=true);});
window.addEventListener('afterprint',()=>{for(const [d,open] of printState||[])d.open=open;});
apply();reveal();
"""

PAGE = f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="description" content="Nix Lifestyle source review, verified fixes, log findings, and workflow recommendations.">
<title>{esc(DATA['title'])}</title><style>{CSS}</style></head><body><main>
<header><div class="eyebrow">5 November 2026 · four reviewers · two independent flakes</div>
<h1>Nix Lifestyle<br>Repository review</h1>
<p class="lead">The largest confirmed failure is WorkIQ’s native startup: 2,151 retained abort records, reproduced locally and fixed with a successful package build. The review also repairs S3 mount dispatch, worktree validation, editor formatting and several shell failure paths.</p>
<p class="subtle">Baseline <code>{esc(DATA['baseline_commit'][:12])}</code> · initially clean worktree · {DATA['nix_files']} Nix modules · changes remain uncommitted and unactivated.</p>
<div class="stats">{stats}</div>
<nav aria-label="Report sections"><a href="#findings">Findings</a><a href="#logs">Logs</a><a href="#workflow">Herdr / worktrees</a><a href="#ha">Home Assistant</a><a href="#checks">Validation</a><a href="#scope">Scope</a><button id="print">Print / save PDF</button></nav></header>
<div class="callout"><b>First follow-ups</b><p>Rotate the GitHub credential exposed in 212 retained sudo command records. Review and activate the fixes, then verify WorkIQ startup and S3 access. Verify the 2022 laptop’s disk identity before a reinstall. Decide backup coverage and SSH/direnv access policy before changing those behaviors.</p></div>
<p>Comments now describe current intent for another reviewer. All three agent guides prohibit change history in comments except active bug workarounds. Archived evidence and the changelog retain their purpose as records.</p>
<section id="findings"><h2>Findings and disposition</h2><p>“Fixed in checkout” means the source change and stated checks are complete. It does not mean deployed. P1 denotes high impact; P2 is a material defect or policy risk; P3 is a smaller defect or improvement. Some findings share an underlying concern across layers.</p>
<div class="filters"><label>Search<input id="search" type="search" placeholder="WorkIQ, credentials, worktree…"></label><label>Disposition<select id="state"><option value="">All</option>{states}</select></label><label>Area<select id="area"><option value="">All</option>{areas}</select></label><button id="reset">Reset</button></div><p id="count" aria-live="polite"></p>{cards}</section>
<section id="logs"><h2>What the logs show</h2><p>Retained system journals cover 129 boots from June through November. The Herdr tunnel’s 203,903 scheduled restarts are historical: its current configuration is already opt-in, and current relevant services showed zero restarts. WorkIQ’s repeated aborts are a current reproduced packaging defect. Desktop warnings are evidence for targeted triage, not proof that one extension or power setting caused them.</p>
<p>No accepted/failed SSH-login markers appeared in the retained auth-facility scan. Empty relay audit logs and transport diagnostics do not establish who accessed a service. Remote access audit trails were unavailable.</p>{logs}</section>
<section id="workflow"><h2>Move through parallel work faster</h2><p>The read-only shell-history aggregation contains 1,399 <code>git co</code> and 464 <code>git stash</code> invocations. That suggests frequent context switching; it does not capture GUI or agent worktree usage. The useful next step is making task Spaces and handoffs consistent.</p><div class="grid">{proposals(DATA['workflow'])}</div>
<p>Detailed commands: <a href="../../home-manager/doc/TOOLING-REFERENCE.md">Tooling reference</a>. Shared-state semantics: <a href="https://git-scm.com/docs/git-worktree">Git worktree manual</a>.</p></section>
<section id="ha"><h2>Home Assistant proposals</h2><p>No instance details or HA configuration were available. These are practical integration proposals for this laptop/agent setup, based on current official documentation. They have not been deployed.</p><div class="grid">{ha_cards}</div></section>
<section id="checks"><h2>Validation</h2><p>Both laptop configurations and Home Manager pass dry builds. WorkIQ and ARC also pass real package builds. Targeted fixtures exercise the changed shell/error paths without accessing real Jira issues, credentials, or home devices.</p><div class="table-scroll"><table><thead><tr><th>Area</th><th>Check</th><th>Result</th><th>Evidence / limits</th></tr></thead><tbody>{check_rows}</tbody></table></div></section>
<section id="scope"><h2>Coverage and limits</h2><ul>{limits}</ul><details><summary>Tracked-file inventory and reviewed snapshot hashes</summary><div class="table-scroll"><table><thead><tr><th>File</th><th>Disposition</th><th>Review depth</th><th>SHA-256 prefix</th></tr></thead><tbody>{inventory_rows}</tbody></table></div></details></section>
<footer>All content is local; this report performs no network requests and loads no external assets. Follow source links explicitly. <a href="report-data.json" download>Download sanitized evidence JSON</a> · Re-render with <code>python3 render-report.py</code>.</footer>
</main><script>{JS}</script></body></html>'''
(HERE / "index.html").write_text(PAGE)
