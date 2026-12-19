"""Aggregate diagnostics only. No strings, identifiers or truth labels exported."""
import re,sys,collections,json,subprocess
from pathlib import Path
# Source a known lexicon from the locked parser, no new vocabulary from evaluations.
swift=subprocess.check_output(['git','show','112b6d5:apps/InventoryBots/App/Core/InventorySolver.swift'],text=True)
def items(name):
    return re.search('static let '+name+r'.*?"([^"]+)"',swift).group(1).split('|')
words=set(items("countedProducts")+items("serviceItems"))-{""}
groups=dict(
    has_item=r'\b(?:'+'|'.join(sorted(words))+r')\b',
    has_request=r"\b(?:how many|what do|what's|what is)\b",
    simple_target=r"\b(?:how many (?:[a-z]+ )?(?:are left|are there|do we have|have we got|do we have left|are on hand|remain|are physically here|are still here|are left in stock|should be left|can we sell|can i sell|are available|are available to sell|are available to pick|can we pick|are free to sell)|what's left|what is left|what do we have|what do we have left|what's my count|what's our count|what's the count|what is the count|what's on hand|what's still on hand)(?: now)?\?",
    has_cue=r'\b(?:started|opened|opening|had|baked|made|prepped|prepared|sold|shipped|received|served|used|tossed|discarded|at the start|on hand|in stock|reserved|allocated|holding|set aside)\b',
    has_container=r'\b(?:box|boxes|cases?|cartons?|packs?|crates?|trays?|pallets?)\b',
    has_measure=r'\b(?:lb|lbs|pounds?|oz|ounces?|l|ml|liters?|kg|kilograms?|grams?|g|percent|price|cost)\b|[%$]',
    notation_outside_activity=r"[^a-z0-9' ,.;:?]|[.,:;][^ ]|[0-9][a-z]|[a-z][0-9]",
    place_time=r'\b(?:store|shop|shelf|rack|display|cooler|freezer|aisle|bin|yesterday|today|morning|last night|tonight|noon|evening|afternoon|pm|am)\b',
    other_scope=r'\b(?:own|vendor|consigned|owned|owner|ours|transit|belong|belongs|supplier|third party|customer)\b'
)
t=collections.Counter()
for line in Path(sys.argv[1]).read_text().splitlines():
    s=json.loads(line)['question'].lower().replace('’',"'").strip()
    counts={k:bool(re.search(p,s)) for k,p in groups.items()}
    t.update(counts)
    t['rows']+=1
    basic=all(counts[k] for k in ['has_item','has_request','has_cue']) and s.count('?')==1 and not counts['notation_outside_activity']
    t['basic_entry_conditions']+=basic
    t['basic_and_simple_target']+=basic and counts['simple_target']
print(json.dumps(t,sort_keys=True))
