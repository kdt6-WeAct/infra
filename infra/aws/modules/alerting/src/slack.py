"""CloudWatch 알람을 Slack 으로 보낸다."""

import json
import os
import urllib.request

import boto3

secrets = boto3.client("secretsmanager")


def handler(event, context):
    alarm = event["alarmData"]
    state = alarm["state"]["value"]
    previous = alarm.get("previousState", {}).get("value")

    # 알람을 처음 만들면 OK 로 한 번 바뀐다. 장애였다가 돌아온 것만 복구로 알린다
    if state == "OK" and previous != "ALARM":
        return
    if state not in ("ALARM", "OK"):
        return

    firing = state == "ALARM"
    message = {
        "attachments": [
            {
                "color": "danger" if firing else "good",
                "title": f"{'[장애]' if firing else '[복구]'} {alarm['alarmName']}",
                "text": alarm.get("configuration", {}).get("description", ""),
                "footer": "CloudWatch",
            }
        ]
    }

    # 주소를 바꿔도 바로 적용되도록 매번 읽는다
    secret = secrets.get_secret_value(SecretId=os.environ["SLACK_SECRET_NAME"])
    url = json.loads(secret["SecretString"])["url"]

    request = urllib.request.Request(
        url,
        data=json.dumps(message).encode(),
        headers={"Content-Type": "application/json"},
    )
    # 실패하면 예외가 나고 Lambda 가 두 번까지 다시 시도한다
    with urllib.request.urlopen(request, timeout=10):
        pass
