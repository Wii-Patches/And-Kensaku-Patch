# Changelog

Each release is a tag; CI attaches the patcher for macOS, Linux and Windows. Re-patch your original disc
with the newest patcher: patched discs are not updated in place.

## v1.0.9

- Save data: the Wii save banner showed a lone quotation mark as its title and description. The two single-character
  entries the game swaps the player's name into (`ID000_save_data_text` 10000/10001) had been translated to `"`; they are
  the original `｢` `｣` again, and the title reads "And-Kensaku".
- The Goal / Now label edits and the 300-character Dotch comment header from v1.0.8 are backed out while a crash after the
  Professor's tutorial is looked into (Dotch snippets are clipped at 100 characters again).
- Phrase serial raised (2010040607), so saves that took the v1.0.8 tables take the restored ones.
- `https://` is rewritten to `http://` in the game's code, as in earlier releases (checked again in the built DOL).

## v1.0.8

- Goal / Now labels: text table updates (`ID000_hattori_text`, `ID000_share_text`).
- The Dotch comment tables now declare room for 300-character snippets (the header said 100, so the game clipped
  longer ones).
- Phrase serial raised (2010040606), so saves take the updated tables.

## v1.0.7

- **GameCube controller support.** With no Wii Remote connected, a GameCube controller in port 1 plays the game:
  the sticks move the cursor, A and B are A and B, X and Y are 2 and 1, Start is +, the D-pad is the D-pad,
  and **Z opens the HOME Menu**.
- **Classic Controller support.** The Classic Controller (and Pro) works the same way, both when it is plugged into a
  Wii Remote and as the only controller. Its sticks move the cursor; A/L/ZL press A, B/R/ZR press B, X and Y are 2 and 1,
  and the HOME, +, − and D-pad buttons are the Wii Remote's.
- **Search hit counts read `1,234,567`** instead of Japanese 万/億 groups, so results like `6万543` no longer appear.
- Phrase serial raised (2010040605), so saves take the corrected update data.
- Tested in the Dolphin emulator only; neither pad has been tried on a real console.

## v1.0.6

- Fixed the Word Chain (Word Link) and Bomb puzzle crashes: the reversed card lines are listed in the puzzle data
  and the bomb round/times suffixes are shorter.
- Raised the phrase serial so existing saves take the corrected data. v1.0.3 to v1.0.5 all shared one serial,
  so a save that had loaded any of them kept the old, crashing puzzle data.
- The search button lettering no longer covers the magnifier.

## v1.0.5

- Fixed the crash on crossword stage 5: the English words now sit inside the 5×5 cells, only letter cells are open,
  and every stage's slots are checked when the patch is built.

## v1.0.4

- Word Chain and the rest of the crossword are translated into English (new English stages, hit counts and
  prefecture names); readings for the speech engine are written as katakana.

## v1.0.3

- Dotch snippets are wrapped by pixel width and use plain text like the DLS1 update.
- The app bundles `graphics/` and finds it when frozen.

## v1.0.0 – v1.0.2

- First English patch: translated text tables, the English blog and Dotch quizzes with real hit counts,
  re-signed update data and the patcher apps.
