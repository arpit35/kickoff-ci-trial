# Decisions log

One line for each decision that was applied at its recommendation, confirmed or changed by the owner, and for each rule of working together that the owner set. Newest
last. A decision that has an entry in `../plan/decisions.json` is named by its id; the full reasoning is there.

| Decision | Date | What and why |
| --- | --- | --- |
| The tools | 2026-12-27 | The set-up was taken from 1.3.0 to 1.4.0: a slice runs only its own tests, a checkpoint run comes after every five validated slices, and the areas name their screens. The old way ran older tests in every slice. |
