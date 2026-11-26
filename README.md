# ESAT Physics prep

Free practice resources for the Physics module of the Engineering and Science Admissions Test (ESAT).

By Joshua Stafford-Haworth (JSHPhysics / @educatorJSH). Not affiliated with UAT-UK, Pearson VUE or any university.

## Status

Research phase. Nothing has been built yet.

## What this will be

- ESAT-style Physics questions, each tagged to the official content specification (P1.1 to P7.4)
- practice tests of different lengths at the real pace of 27 questions in 40 minutes
- progress tracking by specification section
- worked solutions that explain why each wrong option is wrong
- a prompt, built from a student's own mistakes, that they can paste into an LLM for further help

## Decisions so far

- Every question is original. Past paper questions belong to their publishers and are linked to, never copied.
- Physics only to begin with, because every question is checked by a physics teacher before it goes in. Mathematics may follow if a mathematics teacher can check those questions.
- Free to use.

## What is in the repository

| Path | Contents |
| --- | --- |
| `research/ESAT-Physics-research-summary.html` | Test format, specification outline, scoring, official materials, other free resources and copyright notes, with links to every source. Open it in a browser. |
| `research/ESAT-Physics-style-catalogue.html` | How the predecessor papers' physics questions are built: balance of content, formats, option counts, arithmetic, wrong-answer patterns and wording, with draft house rules for original questions. Machine-read and not yet spot-checked. |
| `research/past-paper-physics-index.csv` | One row per NSAA Section 1 physics question, 2016 to 2023: topic label, provisional specification code, option count and format. No question text. |
| `scripts/Get-ESAT-Files.ps1` | Downloads the official specification, guides, past papers and reports into a local `official-files` folder. Not yet run. |

The official PDFs are not stored here. `official-files/` and all `.pdf` files are ignored by git.

## Next steps

1. Spot-check the style catalogue against the papers and mark the questions crossed out as outside the ESAT specification.
2. Work through the official Physics specimen and sample tests by hand and note how the explained answers are laid out.
3. Read the rest of the official Physics guide and correct the provisional specification codes.
4. Decide the question data format and the order in which specification sections get written.
