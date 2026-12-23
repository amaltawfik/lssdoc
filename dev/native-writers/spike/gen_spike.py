"""Synthetic document for the Typst spike: 6 groups, 180 question cards,
four languages side by side (one right-to-left), a contents list with links
and page numbers. Usage: gen_spike.py <out.json> [n_questions]"""
import json
import sys

out = sys.argv[1]
n_q = int(sys.argv[2]) if len(sys.argv) > 2 else 180
langs = ["fr", "de", "en", "ar"]
width = 481.9  # A4 minus 2 x 2 cm, in points
sample = {
    "fr": "Dans quelle mesure êtes-vous satisfait·e de votre charge de travail ce semestre ?",
    "de": "Wie zufrieden sind Sie mit Ihrer Arbeitsbelastung in diesem Semester?",
    "en": "How satisfied are you with your workload this term? Use {TOKEN:FIRSTNAME} & <b>.",
    "ar": "ما مدى رضاك عن عبء العمل هذا الفصل؟",
}
help_ = {
    "fr": "Une seule réponse possible.",
    "de": "Nur eine Antwort möglich.",
    "en": "One answer only. # * _ $ @ are plain characters here.",
    "ar": "إجابة واحدة فقط.",
}
opts = {
    "fr": ["Pas du tout", "Plutôt non", "Plutôt oui", "Tout à fait", "Sans avis"],
    "de": ["Gar nicht", "Eher nicht", "Eher ja", "Voll und ganz", "Keine Angabe"],
    "en": ["Not at all", "Rather not", "Rather yes", "Completely", "No opinion"],
    "ar": ["إطلاقاً", "ليس كثيراً", "إلى حد ما", "تماماً", "لا رأي"],
}


def t(text, **kw):
    r = {"kind": "text", "text": text}
    r.update(kw)
    return r


def par(runs, **kw):
    b = {"kind": "par", "runs": runs}
    b.update(kw)
    return b


def cell(runs, **kw):
    c = {"blocks": [par(runs)]}
    c.update(kw)
    return c


blocks = [
    par([t("Workload survey 2026", bold=True, size=24, color="#1F4E5F")],
        align="center", space_before=120, space_after=12),
    par([t("Documentation of the questionnaire, four languages", size=13)],
        align="center", space_after=6),
    par([t("Source: "), {"kind": "link", "url": "https://www.limesurvey.org/",
                         "runs": [t("limesurvey.org", color="#1F4E5F")]}],
        align="center"),
    {"kind": "pagebreak"},
    {"kind": "heading", "level": 1, "id": "toc", "runs": [t("Contents")]},
]
n_g = 6
per_g = n_q // n_g
for g in range(n_g):
    nums = ", ".join(str(g * per_g + i + 1) for i in range(per_g))
    blocks.append(par([
        {"kind": "ref", "target": f"g{g + 1}",
         "runs": [t(f"Group {g + 1}", bold=True), t("  " + nums, size=8, color="#666666")]},
        {"kind": "leader"},
        {"kind": "pageref", "target": f"g{g + 1}"},
    ]))
blocks.append({"kind": "pagebreak"})

lw = (width - 40) / 4
q = 0
for g in range(n_g):
    blocks.append({"kind": "heading", "level": 1, "id": f"g{g + 1}",
                   "runs": [t(f"Group {g + 1}")]})
    for i in range(per_g):
        q += 1
        code = f"Q{q:03d}"
        blocks.append({
            "kind": "table", "keep_next": True, "breakable": False,
            "widths": [40, 90, 150, 80, width - 360],
            "rows": [[
                cell([t(str(q), bold=True, color="#FFFFFF")], fill="#1F4E5F", id=f"q{q}"),
                cell([t(code, code=True, color="#FFFFFF")], fill="#1F4E5F"),
                cell([t("List (radio)", color="#FFFFFF")], fill="#1F4E5F"),
                cell([t("Mandatory", color="#FFFFFF")], fill="#1F4E5F"),
                cell([t("Filter: ", color="#FFFFFF"),
                      {"kind": "ref", "target": f"q{max(1, q - 1)}",
                       "runs": [t(f"Q{max(1, q - 1):03d} == 'A1'", code=True, color="#FFFFFF")]}],
                     fill="#1F4E5F"),
            ]],
        })
        blocks.append({
            "kind": "table", "keep_next": True,
            "widths": [40] + [lw] * 4,
            "header": [[cell([t("")], fill="#E8EEF0")] +
                       [cell([t(l, bold=True)], fill="#E8EEF0") for l in langs]],
            "rows": [
                [cell([t("Text", italic=True, size=8)])] +
                [cell([t(sample[l], lang=l)]) for l in langs],
                [cell([t("Help", italic=True, size=8)])] +
                [cell([t(help_[l], lang=l, italic=True, color="#555555")]) for l in langs],
            ],
        })
        blocks.append({
            "kind": "table", "space_after": 10,
            "widths": [40] + [lw] * 4,
            "rows": [
                [cell([t(f"A{k + 1}", code=True)], fill="#F5F7F8")] +
                [cell([t(opts[l][k], lang=l)]) for l in langs]
                for k in range(5)
            ],
        })

doc = {
    "meta": {"title": "Workload survey 2026", "author": "lssdoc spike",
             "lang": "en", "header_right": "LimeSurvey 123456"},
    "theme": {"font": "Calibri", "font_code": "Consolas", "size": 10,
              "accent": "#1F4E5F", "muted": "#777777", "border": "#B8C4C8"},
    "blocks": blocks,
}
with open(out, "w", encoding="utf-8", newline="\n") as f:
    json.dump(doc, f, ensure_ascii=False)
n_tables = sum(1 for b in blocks if b["kind"] == "table")
n_cells = sum(len(r) for b in blocks if b["kind"] == "table"
              for r in b.get("header", []) + b["rows"])
print(f"{len(blocks)} blocks, {n_tables} tables, {n_cells} cells")
