# Handoff to Antigravity: keep building The Redactor's Alibi

Claude built test-6 to test-11. After test-11, Claude first gives Office 304 a new look, because the room is too close to a picture that I used at the start. **So do only Step 0 for now, and change nothing. When the new look is in the game, I tell you, and then you are the builder.** Only one of you changes the game at a time. I am Keiki, and it is my game.

Three files belong together. Read them in this order:

1. **HANDOFF.md** (this file): what to do, my rules, what comes next
2. **CODE-GUIDE.md**: how the code works, how to run every check, traps
3. **STORY.md**: the whole secret story with both endings. Never show it to test players, and never pack it into the game

If I say something else in chat, I win. If a file and the game differ, the game is right. Tell me where they differ.

---

## 1. Get the right version first

- Private repo `k31k1w0n9/redactors-alibi`, branch `gameplay/core-loop-fixes`, the newest commit. It is test-11.
- `main` and your own older copy are out of date. Don't mix them into this branch.
- **How to see that you have the right one:** the title page says "Nobody started the game." If it says "Start game" or "Do not start the game", you have an old version.
- If your folder has changes that are not saved in git, stop and show me. Don't throw them away.

## 2. Step 0: look, don't touch

Do only this first. Change nothing.

1. Open the project and run every check in CODE-GUIDE.md. Tell me which pass.
2. Play Case 1 and Case 2 to the end.
3. Test what Claude couldn't test: the .exe on my Windows laptop, the speed, and the sounds. For the speed, press F11 and F3, then write down FPS and lowest in Office 304, with Reyes and with Marsh, on High and on Low (F5). 60 is smooth. If you can't hear sounds, say so, and tell me which ones I should listen to.
4. Your check of test-9 was cut off in my chat at story hole 3 ("Leah's actions in Case 1 fight against her own secret plan"). If you still have the rest, send it again. First compare it with STORY.md, because some of it may be fixed.
5. Tell me what you found, and what you would do in Step 1. Then wait.

## 3. How we work

1. **One step at a time.** Tell me your plan in a few lines. Wait for my yes. Build it. Show me. Wait again.
2. **Nothing goes into the game that I didn't ask for.** If you have a better idea, tell me, but don't build it yet.
3. **Before you say "done":** all checks pass, both cases play to the end, and an old saved game still opens.
4. **Show me:** pictures from the real game, before and now, and a list of every text line that changed. Say what you did not test.
5. **Git:** save your work on this branch. Don't push, don't touch `main`, don't make a pull request and don't delete files until I ask. That includes the 82 old unused files (78 MB, list in `docs/unused-files-list.txt`).
6. **Names in git:** I am the only author and the only committer. Use the name and email from the last commits on this branch. No AI name and no "Co-authored-by" line.
7. **Free things only:** CC0 pictures, models and sounds. No tools that cost money.
8. **Don't guess.** If you didn't see it in the files or on the screen, say so.
9. **Talk to me in short, easy English.** I am not a native speaker.

## 4. What I care about

I found these problems myself. Look for the same kind in your own work before you show it to me:

- "Too wordy." Texts in the game are very short: easy words, one thought in a line.
- "A big jump from the intro straight to the gameplay." Every new scene needs a reason.
- "If the pen blacks out Start game, doesn't it disappear?" The pen must follow its own rules everywhere.
- "Auditor, but for what? Who does he work for?" A new player must understand the job without asking. (It is Investigator now.)
- "Sleeping pills, out of nowhere?" Prepare a thing before you use it.
- "The tick is ugly." When something looks cheap, look at how good games do it first.

## 5. Finished, so please keep it

**The look.** The faces, the room with Marsh and the report desk match pictures that I chose. Office 304 gets a new look right now, from Claude. Don't change models, lights, colours or cameras in any room unless I ask for it.

**The rules of the game:**

- What the pen blacks out never happened. Only Hale remembers. It costs a person. It can't bring back the dead.
- The hero is always M. Hale, 2217. Players never type a name.
- The city is in America.
- One day is missing, and Hale did it. No tunnel story.
- The game breaks the 4th wall.
- Strings are checked in groups of 3: "1 of 3 is wrong", but never which one. A right group gives hints, and a hint never tells the answer.
- The game stops for every new person and shows them on the people board.
- The answers of Case 1 and Case 2, and all right pairs for the strings, stay the same.

**Your check of test-9 is already used.** These 10 changes are in the game since test-10, so don't build them again: police first, City Hall as the one building, Reyes's name at the copy machine, the letter from the Review Board, one police report, Case 2 can't send a report that warns Marsh, "Nobody started the game.", no "Compare with", photo cards for questioning, one case book with tabs and right-click to zoom.

**New in test-11:**

- Faces for Victor and Novak
- Two lines in Hale's handwriting: "My pen can open a door. It can't bring back the dead." and "My pen makes things go missing."
- **Hale's job, from your comment about real oversight jobs.** Hale is an **Investigator in the Department of Investigation**, in City Hall. The department checks police cases and city money, may enter every city office, and city workers must answer. The boss is the city's Review Board. That is why Hale can check the bakery report, answer Novak, search Office 304, question Marsh and look for Voucher 409

**Please keep these words:** "Investigator", not "Inspector", because Inspector is a police rank, also in New York, and Hale is not police. The real New York department says Investigator too. No short form "DOI" in the game, because new players don't know it.

**Already fixed before your comment:** the police come first, then Novak calls (test-10). The letter comes from the Review Board, not from Marsh (test-10). Since test-11 it gives Hale until Friday noon, so Hale can still question Marsh on Friday morning.

**Changed in the story plan:** the other M. Hale, 2211, was the head of the Department of Investigation in Room 303, Hale's own boss, and not the Director of the police. No text in the game may name or hint at a head of the department before Case 5.

## 6. What to build next, in this order

This order is a suggestion. I can change it. Each step needs my yes.

Your five ideas for a fun game that you can play again are all in here. "Your idea 1" to "Your idea 5" shows where. Some details in them didn't fit the game, so the steps below say it the right way.

### Step 1: The end of Case 1, where the pen takes a person

**Why first:** players use the pen in the first minute, and then never again. And the letter gives Hale only until Friday noon, with no proof and no witness. The pen can make this letter disappear, but it costs a person.

**Where:** Thursday morning, when the player leaves the talk with Marsh, and before the card "Thursday 11:00". CODE-GUIDE.md, part 3, has the exact place in the code. Today the letter is only a sentence on a card. On the table in front of Marsh lies a folder, so the letter in her hand is something new to make.

**What happens:**

1. Marsh has the letter from the Review Board. The proof is gone, and so is the witness.
2. Hale sees that there is ink in the pen again.
3. One page, made like the page in the first minute. Three lines stand on it:
   - "Reyes quit this morning. There is no witness."
   - "Novak cleaned Office 304 at 05:30."
   - "Victor is dead."
4. The player blacks out one line. "Victor is dead." takes no ink, because the pen can't bring back the dead.
5. All sounds stop for half a second. The letter in Marsh's hand is an empty page.
6. On the people board, the person from that line is gone, with all their strings. A small pin hole stays. **The game says nothing about it.**

**After it:** the person is gone from everything on paper. What is in a computer stays, and so does your case book. STORY.md has the list under "What must change in the game". For example, "Note from Reyes" becomes "A note with no name", but the door log still says "19:30 Reyes leaves".

**The choice changes Case 2 (your idea 2).** The one who stays gives the player a different way through Case 2. Both ways must lead to the same answer, and the right strings stay the same. STORY.md has one small difference for Reyes and one for Novak. Two details from your comment don't work: the night copies and the wax key are not Reyes's work, and the basement lights are on in Case 2.

**Before you build it:** show me every new line for both ways, and how many lines each way needs. If it is too much text, the simple way is: always Reyes.

**Done when:** a new player understands that the letter is gone, and sees on their own that a person is missing. Both cases still play to the end each way. An old save from Case 2 still opens, with nobody missing.

### Step 2: Small clues for the big secret

They are only things in the room. They are never clue cards, they get no strings, and the game never points at them.

- A calendar in Office 304 that goes from 2 March to 4 March
- A sign for Room 301. Never write "303" anywhere between the first minute and Case 5
- One key in Novak's closet that fits no door
- 4 seconds of computer noise on Victor's tape recorder
- A pin hole beside Hale's own photo on the people board, from the start
- The number 22 on the sign of Hale's department. 2211 and 2217 both start with it
- "You: where were you?" on the People page. A click gives only "Not now."
- Help lines in two styles in the whole game: typed is Leah, by hand is Hale. The start does this already

### Step 3: More life, and things to touch (your ideas 1 and 4)

- Marsh and Reyes blink and breathe, like Leah does. Their faces stay the same
- Turn a clue in your hand
- **The FALSE stamp:** hold the mouse button, press it down, and hear it hit the desk
- **More small reports in the morning:** today there is only the bakery on Wednesday. Add two short ones on Thursday, before Case 2: a report, a photo, True or False. Each one has a different kind of mistake: a clock, a map, a name. No points, no money and no bribes, unless I ask for them
- A small sound of their own for each person who talks
- The sounds that are missing. Give me a list first

### Step 4: Case 2

- One text error that is still in the game: a clue says "Nobody opened locker B-14.", but another clue says that a bag went into it at 06:45. Better: "Nobody opened locker B-14 after 06:45."
- At the report desk, a black bar hides a line. That looks like the pen, but it isn't. Use paper tape there
- **The blue lamp in your hand (your idea 1):** move the light over the lock of B-14, and later over Marsh's sleeve. It is only for the powder. It doesn't show new clues on old papers
- Move the red glass on the report desk with the mouse
- Hale stamps Marsh's report about Victor: FALSE
- The end of Case 2 with the pen, like Step 1. The lines are in STORY.md
- **A card at the end of each case (your idea 5):** how many mistakes you made in questioning, and which lie Marsh believed. Two limits: wrong strings cost nothing, so the card doesn't count them. And if a person is missing, there is only an empty place. The card never says it in words

### Step 5: The game comes out of its window

- After each case, one real text file from Leah in the game's own folder. The menu says only "1 new file."
- The photo with everybody on Hale's desk, and the credits. Both lose the same person

The game only writes in its own folder. It never reads or changes anything else on the computer.

### Later, only when I ask

- Cases 3, 4 and 5, both endings, the black save, and playing Case 1 as Leah
- **Second play (your idea 3):** Leah's notes in the margin of early scenes, and Leah notices when a player uses a secret too early. It needs Case 5 first
- **Endless morning reports after the ending (your idea 4).** It needs many reports first. The missing day is 3 March, not 2 March
- The string board on the real glass wall, statements where you press one sentence, and one shared word list in the case book

## 7. Before you show me something

- [ ] Every clock time still fits every other one. There is a check for it, see CODE-GUIDE.md
- [ ] Each person can really know what they say
- [ ] The pen follows its rules
- [ ] No text gives away the secret too early
- [ ] No text on the screen is smaller than 18 px
- [ ] When a clue or an answer changes, the hints change too
- [ ] Everything is in short, easy English

## 8. What I haven't decided

In STORY.md, **(new)** means that Claude chose it, and I haven't said yes or no yet. That includes the names Review Board and City Hall, and that the other M. Hale was the head of Hale's own department. Ask me before you build something big on one of them.
