"""CloudWatch 알람과 RDS 이벤트를 Slack 으로 보낸다."""

import json
import os
import urllib.request

import boto3

secrets = boto3.client("secretsmanager")

# 자주 오는 RDS 메시지의 우리말 (앞부분이 같으면 사용). 없으면 원문만 보낸다
RDS_MESSAGES = {
    "DB instance shutdown": "DB 가 꺼졌습니다.",
    "DB instance restarted": "DB 가 다시 켜졌습니다.",
    "DB instance deleted": "DB 가 삭제됐습니다.",
    "DB instance created": "DB 가 새로 만들어졌습니다.",
}
GOOD_WORDS = ("restarted", "created", "completed")


def from_alarm(alarm):
    state = alarm["state"]["value"]
    previous = alarm.get("previousState", {}).get("value")
    name = alarm["alarmName"]

    if state == "ALARM":
        text = alarm.get("configuration", {}).get("description", "")
        return "danger", f"[장애] {name}", text

    # 알람을 처음 만들면 OK 로 한 번 바뀐다. 장애였다가 돌아온 것만 복구로 알린다
    if state == "OK" and previous == "ALARM":
        return "good", f"[복구] {name}", "정상으로 돌아왔습니다."

    return None


def from_rds(detail):
    message = detail.get("Message", "")
    korean = next(
        (text for start, text in RDS_MESSAGES.items() if message.startswith(start)), ""
    )
    color = "good" if any(word in message for word in GOOD_WORDS) else "danger"
    text = f"{korean}\n{message}" if korean else message
    return color, f"[DB 알림] {detail.get('SourceIdentifier', '')}", text


def handler(event, context):
    if "alarmData" in event:
        result = from_alarm(event["alarmData"])
    elif event.get("source") == "aws.rds":
        result = from_rds(event["detail"])
    else:
        result = None
    if result is None:
        return

    color, title, text = result
    message = {
        "attachments": [
            {"color": color, "title": title, "text": text, "footer": "AWS"}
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
