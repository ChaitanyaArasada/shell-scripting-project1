#!/usr/bin/env python3
"""Send the generated GitHub audit report using SMTP settings from the environment."""

import os
import smtplib
import ssl
from email.message import EmailMessage
from pathlib import Path

report_path = Path("audit-report.md")
if not report_path.is_file():
    raise SystemExit("audit-report.md was not generated")

host = os.environ.get("SMTP_HOST", "")
username = os.environ.get("SMTP_USERNAME", "")
password = os.environ.get("SMTP_PASSWORD", "")
sender = os.environ.get("MAIL_FROM") or username
recipient = os.environ.get("MAIL_TO") or "chaitanyaarasada300@gmail.com"
port = int(os.environ.get("SMTP_PORT") or "587")

missing = [
    name
    for name, value in (
        ("SMTP_HOST", host),
        ("SMTP_USERNAME", username),
        ("SMTP_PASSWORD", password),
        ("MAIL_FROM or SMTP_USERNAME", sender),
    )
    if not value
]
if missing:
    raise SystemExit("Missing required email settings: " + ", ".join(missing))

message = EmailMessage()
message["Subject"] = "Daily GitHub repository access and commit report"
message["From"] = sender
message["To"] = recipient
message.set_content(report_path.read_text(encoding="utf-8"))

if port == 465:
    with smtplib.SMTP_SSL(host, port, context=ssl.create_default_context()) as server:
        server.login(username, password)
        server.send_message(message)
else:
    with smtplib.SMTP(host, port) as server:
        server.ehlo()
        server.starttls(context=ssl.create_default_context())
        server.ehlo()
        server.login(username, password)
        server.send_message(message)

print("Daily audit report sent.")
