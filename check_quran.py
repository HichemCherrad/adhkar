"""Fails the build if the bundled Quran text differs from the verified copy."""
import hashlib, json
q = json.load(open("Adhkar/Resources/quran.json", encoding="utf-8"))
text = "\n".join(a for s in q for a in s["ayahs"])
assert len(q) == 114 and sum(len(s["ayahs"]) for s in q) == 6236
digest = hashlib.sha256(text.encode()).hexdigest()
assert digest == "fe8fd2e0ae4fd4c2d53975e7fce4da96480c7347d872adeaf71d2aac37d5e5a2", digest
pages = json.load(open("Adhkar/Resources/pages.json"))
assert len(pages) == 604 and pages == sorted(pages) and pages[0] == [1, 1]
assert all(1 <= a <= len(q[s - 1]["ayahs"]) for s, a in pages)
print("Quran text OK")
