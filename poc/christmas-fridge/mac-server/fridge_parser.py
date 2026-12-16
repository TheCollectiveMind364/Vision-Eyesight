"""Parsing, name cleanup and a reference list merger for the Christmas fridge PoC.

Standard library only. The merger mirrors
apps/collective-vision-ios/CollectiveVision/FridgePoC/FridgeListMerger.swift so both sides agree on
what "3 seconds looking at one milk carton" means: one carton, not 30.
"""

from __future__ import annotations

import json
import re
from dataclasses import dataclass, field
from typing import Any, Dict, List, Optional

MAX_COUNT = 99

# Leading words that describe a container or amount, not the item ("carton of milk" -> "milk").
LEADING_FILLERS = (
    "half gallon of", "gallon of", "carton of", "bottle of", "jug of", "pack of", "package of",
    "box of", "can of", "jar of", "tub of", "bag of", "container of", "case of", "dozen",
    "some", "a", "an", "the",
)
# Trailing container words ("milk carton" -> "milk", "egg carton" -> "egg").
TRAILING_WRAPPERS = {
    "carton", "cartons", "bottle", "bottles", "jug", "jugs", "pack", "packs", "package",
    "packages", "box", "boxes", "can", "cans", "jar", "jars", "tub", "tubs", "bag", "bags",
    "container", "containers", "case", "cases", "cup", "cups",
}
SYNONYMS = {
    "oj": "orange juice",
    "pop": "soda",
    "soda pop": "soda",
    "catsup": "ketchup",
}
NO_SINGULAR = {
    "hummus", "asparagus", "molasses", "couscous", "citrus", "grits", "greens", "oats",
    "swiss", "brussels", "lettuce", "cheese", "salsa", "glass", "glasses", "leftovers",
}
FENCE = re.compile(r"\x60\x60\x60(?:json)?\s*(.*?)\x60\x60\x60", re.S | re.I)


def _singular(word: str) -> str:
    if word in NO_SINGULAR or len(word) <= 3:
        return word
    if word.endswith("ies"):
        return word[:-3] + "y"
    if word.endswith("oes"):
        return word[:-2]
    if word.endswith(("ches", "shes", "xes")):
        return word[:-2]
    if word.endswith("s") and not word.endswith(("ss", "us")):
        return word[:-1]
    return word


def _clean(name: Any) -> str:
    """Lowercase, trimmed name without containers or filler words, but not singularised."""
    if not isinstance(name, str):
        return ""
    text = name.lower().replace("_", " ")
    text = re.sub(r"[^a-z0-9&' -]+", " ", text)
    text = re.sub(r"\s+", " ", text).strip(" -'")
    text = re.sub(r"^\d+(\s*x)?\s+", "", text).strip()
    changed = True
    while changed and text:
        changed = False
        for filler in LEADING_FILLERS:
            if text.startswith(filler + " "):
                text = text[len(filler) + 1:].strip()
                changed = True
    words = text.split(" ") if text else []
    while len(words) > 1 and words[-1] in TRAILING_WRAPPERS:
        words.pop()
    text = " ".join(words)
    return SYNONYMS.get(text, text)


def canonical_key(name: Any) -> str:
    """Grouping key: cleaned, singular, lowercase ("Carton of Eggs" -> "egg")."""
    words = _clean(name).split(" ")
    if not words or not words[0]:
        return ""
    words[-1] = _singular(words[-1])
    text = " ".join(words)
    return SYNONYMS.get(text, text)


def display_name(name: Any) -> str:
    """Name to show: cleaned, title case, plural kept ("carton of eggs" -> "Eggs")."""
    return " ".join(w[:1].upper() + w[1:] for w in _clean(name).split(" ") if w)


def validate_count(value: Any) -> Optional[int]:
    """Count as an int from 1 to MAX_COUNT. Missing or unreadable means 1; zero or negative means drop."""
    if value is None or isinstance(value, bool):
        return 1
    if isinstance(value, (int, float)):
        number: float = float(value)
    elif isinstance(value, str):
        match = re.search(r"-?\d+(\.\d+)?", value)
        if not match:
            return 1
        number = float(match.group(0))
    else:
        return 1
    if number != number or number in (float("inf"), float("-inf")):
        return 1
    rounded = int(round(number))
    if rounded < 1:
        return None
    return min(rounded, MAX_COUNT)


def extract_json(text: Any) -> Any:
    """First JSON object or array in model output, including fenced or chatty replies. None if absent."""
    if isinstance(text, (dict, list)):
        return text
    if not isinstance(text, str):
        return None
    cleaned = text.strip()
    fence = FENCE.search(cleaned)
    candidates = [fence.group(1).strip()] if fence else []
    candidates.append(cleaned)
    decoder = json.JSONDecoder()
    for candidate in candidates:
        try:
            return json.loads(candidate)
        except ValueError:
            pass
        for index, char in enumerate(candidate):
            if char in "{[":
                try:
                    value, _ = decoder.raw_decode(candidate[index:])
                    return value
                except ValueError:
                    continue
    return None


def parse_items(model_output: Any) -> List[Dict[str, Any]]:
    """Model output -> [{"name": "Milk", "count": 1}], one entry per item, counts summed within a frame."""
    data = extract_json(model_output)
    raw: Any = None
    if isinstance(data, dict):
        raw = data.get("items")
        if raw is None:
            for value in data.values():
                if isinstance(value, list):
                    raw = value
                    break
    elif isinstance(data, list):
        raw = data
    if not isinstance(raw, list):
        return []
    merged: Dict[str, int] = {}
    names: Dict[str, str] = {}
    order: List[str] = []
    for entry in raw:
        if isinstance(entry, str):
            name: Any = entry
            count: Optional[int] = 1
        elif isinstance(entry, dict):
            name = entry.get("name") or entry.get("item") or entry.get("label")
            count = validate_count(entry.get("count", entry.get("quantity")))
        else:
            continue
        key = canonical_key(name)
        if not key or count is None:
            continue
        if key not in merged:
            order.append(key)
            merged[key] = 0
            names[key] = display_name(name)
        merged[key] = min(MAX_COUNT, merged[key] + count)
    return [{"name": names[k], "count": merged[k]} for k in order]


@dataclass
class ListItem:
    key: str
    name: str
    count: int
    sightings: int = 0
    manually_adjusted: bool = False


@dataclass
class FridgeListMerger:
    """Reference merger. Each frame says what is visible now, not what is new.

    - An item joins the list after it shows up in confirm_threshold responses (default 2).
    - Its count is the most seen in any single frame (peak visible), so staring at one carton stays 1.
    - Looking away never removes an item. Removing by hand hides it until clear().
    - A manual +/- freezes that item's count against later model answers.
    """

    confirm_threshold: int = 2
    _items: Dict[str, ListItem] = field(default_factory=dict)
    _order: List[str] = field(default_factory=list)
    _pending: Dict[str, ListItem] = field(default_factory=dict)
    _aliases: Dict[str, str] = field(default_factory=dict)
    _removed: set = field(default_factory=set)

    def ingest(self, frame_items: List[Dict[str, Any]]) -> None:
        seen_this_frame: Dict[str, int] = {}
        first_names: Dict[str, str] = {}
        for entry in frame_items:
            key = canonical_key(entry.get("name"))
            count = validate_count(entry.get("count"))
            if not key or count is None:
                continue
            key = self._aliases.get(key, key)
            first_names.setdefault(key, display_name(entry.get("name")))
            seen_this_frame[key] = min(MAX_COUNT, seen_this_frame.get(key, 0) + count)
        for key, count in seen_this_frame.items():
            if key in self._removed:
                continue
            if key in self._items:
                item = self._items[key]
                item.sightings += 1
                if not item.manually_adjusted:
                    item.count = max(item.count, count)
                continue
            pending = self._pending.setdefault(key, ListItem(key, first_names[key], count))
            pending.sightings += 1
            pending.count = max(pending.count, count)
            if pending.sightings >= max(1, self.confirm_threshold):
                self._items[key] = self._pending.pop(key)
                self._order.append(key)

    @property
    def items(self) -> List[ListItem]:
        return [self._items[k] for k in self._order]

    @property
    def pending_names(self) -> List[str]:
        return [p.name for p in self._pending.values()]

    @property
    def item_count(self) -> int:
        return len(self._order)

    @property
    def total_count(self) -> int:
        return sum(i.count for i in self.items)

    def increment(self, key: str) -> None:
        item = self._items.get(key)
        if item:
            item.count = min(MAX_COUNT, item.count + 1)
            item.manually_adjusted = True

    def decrement(self, key: str) -> None:
        """Lower by one, never below 1. Use remove() to take an item off the list."""
        item = self._items.get(key)
        if item:
            item.count = max(1, item.count - 1)
            item.manually_adjusted = True

    def remove(self, key: str) -> None:
        if key in self._items:
            del self._items[key]
            self._order.remove(key)
            self._removed.add(key)
            for alias, target in list(self._aliases.items()):
                if target == key:
                    self._removed.add(alias)

    def rename(self, key: str, new_name: str) -> Optional[str]:
        """Rename an item. Later sightings under the old name still count toward it. Returns the new key."""
        item = self._items.get(key)
        new_key = canonical_key(new_name)
        if not item or not new_key:
            return None
        if new_key == key:
            item.name = new_name.strip()
            return key
        if new_key in self._items:
            target = self._items[new_key]
            target.count = max(target.count, item.count)
            target.sightings += item.sightings
            target.manually_adjusted = target.manually_adjusted or item.manually_adjusted
            del self._items[key]
            self._order.remove(key)
        else:
            del self._items[key]
            self._order[self._order.index(key)] = new_key
            item.key = new_key
            item.name = new_name.strip()
            self._items[new_key] = item
            self._pending.pop(new_key, None)
            self._removed.discard(new_key)
        self._aliases[key] = new_key
        for alias, target_key in list(self._aliases.items()):
            if target_key == key:
                self._aliases[alias] = new_key
        return new_key

    def clear(self) -> None:
        self._items.clear()
        self._order.clear()
        self._pending.clear()
        self._aliases.clear()
        self._removed.clear()
