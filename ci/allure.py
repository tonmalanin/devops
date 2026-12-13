"""Convert actual go test -json events into Allure 2 test results."""
import datetime
import json
import pathlib
import uuid

output = pathlib.Path('allure-results')
output.mkdir(exist_ok=True)
for old in output.glob('*-result.json'):
    old.unlink()
active = {}
def millis(event):
    return int(datetime.datetime.fromisoformat(event['Time'].replace('Z', '+00:00')).timestamp() * 1000)

with open('test-results.json') as stream:
    for line in stream:
        event = json.loads(line)
        if 'Test' not in event:
            continue
        key = (event['Package'], event['Test'])
        action = event['Action']
        if action == 'run':
            active[key] = {'start': millis(event), 'output': []}
        elif action == 'output' and key in active:
            active[key]['output'].append(event['Output'])
        elif action in ('pass', 'fail', 'skip') and key in active:
            data = active.pop(key)
            uid = str(uuid.uuid4())
            result = {'uuid': uid, 'name': key[1], 'fullName': '.'.join(key),
                      'status': {'pass': 'passed', 'fail': 'failed', 'skip': 'skipped'}[action],
                      'stage': 'finished', 'start': data['start'], 'stop': millis(event),
                      'labels': [{'name': 'suite', 'value': key[0]}]}
            if action == 'fail':
                result['statusDetails'] = {'message': ''.join(data['output'])}
            (output / (uid + '-result.json')).write_text(json.dumps(result))
