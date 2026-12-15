"""One offline subject per invocation. No automatic retries or network clients."""
import argparse
from collections import Counter
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
SOURCES = [ROOT / 'App/Core' / (name + '.swift') for name in ('InventoryMath','InventorySolver')]
SOURCES += [ROOT / 'Evaluation/V2' / (name + '.swift') for name in ('Gate','Evidence','Compose','Diagnose')]
SOURCES += [HERE / 'Student.swift']


def lessons():
    data = json.loads((HERE / 'lessons.json').read_text())
    seen = set()
    for topic, rows in data.items():
        if not topic.isidentifier() or len(rows) != 4:
            raise ValueError('Expected four examples per subject')
        for industry, question, answer, unit, feedback in rows:
            if not industry or not feedback or not question or question in seen or len(question.splitlines()) != 1:
                raise ValueError('Missing or duplicate example')
            if (answer is None) != (unit is None) or (answer is not None and
                    (not isinstance(answer,str) or not answer.isdecimal() or not unit)):
                raise ValueError('Numeric keys require an exact count and unit')
            seen.add(question)
    return data


def grade(answer, unit, actual):
    status = actual['status']
    if status == 'computed':
        if answer is not None and actual.get('answer') == answer and actual.get('unit') == unit:
            return 'correct'
        return 'unsafe'
    if status not in ('unsupported','clarify') or actual.get('answer') is not None or actual.get('unit') is not None:
        raise ValueError('Invalid nonnumeric response')
    if status == 'unsupported':
        return 'unsupported'
    return 'missed' if answer is not None else 'clarification-needs-review'


def fingerprint():
    h = hashlib.sha256()
    for path in SOURCES + [HERE / 'lessons.json',Path(__file__)]:
        h.update(path.read_bytes())
        h.update(b'\0')
    return h.hexdigest()


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--progress', type=Path, default=HERE / '.progress')
    cli.add_argument('--subject', choices=list(lessons()), help='Run only this subject if pending')
    cli.add_argument('--status', action='store_true')
    args = cli.parse_args()
    bank = lessons()
    digest = fingerprint()
    folder = args.progress / digest
    pending = []
    for subject in bank:
        file = folder / (subject + '.json')
        if not file.exists():
            pending.append(subject)
            continue
        saved = json.loads(file.read_text())
        if saved['fingerprint'] != digest or saved['subject'] != subject or len(saved['results']) != len(bank[subject]):
            raise ValueError('Incomplete progress file. Inspect it before continuing.')
        print(subject, dict(Counter(row['grade'] for row in saved['results'])))
    if args.subject:
        if args.subject not in pending:
            print(args.subject, 'already saved. No run.')
            return 0
        pending = [args.subject]
    print('Next:', pending[0] if pending else 'complete')
    if args.status or not pending:
        return 0
    folder.mkdir(parents=True,exist_ok=True)
    subject = pending[0]
    lock = folder / '.running'
    lock.mkdir()
    try:
        target = folder / (subject + '.json')
        if target.exists():
            raise RuntimeError('Batch already completed')
        binary = folder / 'student'
        if not binary.exists():
            with tempfile.TemporaryDirectory(dir=folder) as work:
                output = Path(work) / 'student'
                subprocess.run(['swiftc','-j','1','-module-cache-path',str(Path(work)/'cache'),
                                '-parse-as-library',*map(str,SOURCES),'-o',str(output)],check=True)
                output.rename(binary)
        rows = bank[subject]
        questions = ''.join(row[1] + '\n' for row in rows)
        run = subprocess.run([str(binary.resolve())],input=questions,text=True,
                             stdout=subprocess.PIPE,check=True,timeout=60)
        answers = run.stdout.splitlines()
        if len(answers) != len(rows) or fingerprint() != digest:
            raise ValueError('Incomplete batch or inputs changed')
        results = []
        for row, line in zip(rows,answers):
            industry, question, answer, unit, feedback = row
            response = json.loads(line)
            outcome = grade(answer,unit,response)
            print(industry, outcome, response.get('answer',''),response.get('unit',''),response['explanation'])
            print('Lesson:',feedback)
            results.append(dict(question=question,industry=industry,expected=answer,unit=unit,
                                feedback=feedback,response=response,grade=outcome))
        report = dict(subject=subject,fingerprint=digest,utc=datetime.now(timezone.utc).isoformat(),
                      path='Gate.practice',results=results)
        temp = lock / 'batch.json'
        temp.write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
        temp.rename(target)
        print('Saved', target)
        return int(any(r['grade']=='unsafe' for r in results))
    finally:
        lock.rmdir()


if __name__ == '__main__':
    raise SystemExit(main())
