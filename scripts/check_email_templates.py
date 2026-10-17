#!/usr/bin/env python3
"""Static checks for Mupy Supabase email templates.

Usage: python scripts/check_email_templates.py [templates_dir]
Exit code 1 if any check fails. Checks per template:
- every {{ if ... }} has a matching {{ end }} and there is an {{ else }} (English fallback)
- no "supabase" text anywhere (templates and subjects)
- a Vietnamese branch exists
- required Supabase variables are present
- a subject exists for it in subjects.json
"""
import json
import re
import sys
from pathlib import Path

REQUIRED = {
    "confirm-sign-up": ["{{ .ConfirmationURL }}"],
    "invite-user": ["{{ .ConfirmationURL }}"],
    "magic-link-or-otp": ["{{ .Token }}", "{{ .ConfirmationURL }}"],
    "change-email-address": ["{{ .ConfirmationURL }}", "{{ .NewEmail }}"],
    "reset-password": ["{{ .ConfirmationURL }}"],
    "reauthentication": ["{{ .Token }}"],
}
VI_CHARS = re.compile(
    r"[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]", re.I
)


def main() -> None:
    default = Path(__file__).resolve().parent.parent / "assets" / "email-templates"
    if not default.exists():
        default = Path(__file__).resolve().parent.parent / "docs" / "email-templates"
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else default
    errors = []
    subjects = json.loads((root / "subjects.json").read_text(encoding="utf-8"))
    for name, needed in REQUIRED.items():
        f = root / f"{name}.html"
        if not f.exists():
            errors.append(f"{name}: file missing")
            continue
        text = f.read_text(encoding="utf-8")
        opens = len(re.findall(r"\{\{\s*if\b", text))
        ends = len(re.findall(r"\{\{\s*end\s*\}\}", text))
        if opens != ends:
            errors.append(f"{name}: {opens} 'if' vs {ends} 'end'")
        if not re.search(r"\{\{\s*else\s*\}\}", text):
            errors.append(f"{name}: missing else branch (English fallback)")
        if "supabase" in text.lower():
            errors.append(f"{name}: contains the word 'Supabase'")
        if not VI_CHARS.search(text):
            errors.append(f"{name}: no Vietnamese branch detected")
        for var in needed:
            if var not in text:
                errors.append(f"{name}: missing {var}")
        subj = subjects.get(name)
        if not subj:
            errors.append(f"{name}: no subject in subjects.json")
        elif "supabase" in subj.lower():
            errors.append(f"{name}: subject contains 'Supabase'")
    if errors:
        print("FAIL")
        for e in errors:
            print(" -", e)
        sys.exit(1)
    print(f"OK: {len(REQUIRED)} templates passed all checks")


if __name__ == "__main__":
    main()
