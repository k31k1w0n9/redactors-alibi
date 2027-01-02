# Handoff to Antigravity: keep building The Redactor's Alibi

Claude built test-6 to test-11, and then a new look for all rooms, made after 13 preview pictures that I sent on 26 December. That is **test-14**. **If I give you this file, you are the builder now.** Do Step 0 first, then Step 0B. Only one of you changes the game at a time. I am Keiki, and it is my game.

Four files belong together. Read them in this order:

1. **HANDOFF.md** (this file): what to do, my rules, what comes next
2. **KEIKIS-NOTES.md**: all my issues in my own words, what is still open, and the research I sent
3. **CODE-GUIDE.md**: how the code works, how to run every check, traps
4. **STORY.md**: the whole secret story with both endings. Never show it to test players, and never pack it into the game

If I say something else in chat, I win. If a file and the game differ, the game is right. Tell me where they differ.

Sterling was called Marsh until Dec 27, so file names still say marsh.

---

## 1. Get the right version first

- Private repo `k31k1w0n9/redactors-alibi`, branch **`club/fencing-hall`**, the newest commit. Since 2 January 2027 it has everything that is finished in one place: test-14 (all new rooms), the fencing club, and the words, clue photos, doors, keys and the hall of October 2005. Two other branches are still being worked on: `look/bodies` (movement, clothes, new heads) and `look/faces` (faces and looks). Don't join them yourself, ask me.
- Four old branches may still be on GitHub: `visuals/target-pictures`, `gameplay/core-loop`, `gameplay/core-loop-fixes` and `test/fencing-bout`, and also `look/rules-2005`. Everything in them is in `club/fencing-hall` already. Don't build on them.
- `main` and your own older copy are out of date. Don't mix them into this branch.
- **How to see that you have the right one:** the title page says "Nobody started the game." If it says "Start game" or "Do not start the game", you have an old version. In the hall of City Hall hangs a camera, and a shelf with seven post boxes. If they are missing, you have test-11 or older. If the hall ends right beside the door of Office 304, you have test-12. If Office 304 has no window beside its door, you have test-13. If City Hall's hall has no elevator, you have a version from before 2 January 2027.
- If your folder has changes that are not saved in git, stop and show me. Don't throw them away.

## 2. Step 0: look, don't touch

Do only this first. Change nothing.

1. Open the project and run every check in CODE-GUIDE.md. Tell me which pass.
2. Play Case 1 and Case 2 to the end.
3. Test what Claude couldn't test: the .exe on my Windows laptop, the speed, and the sounds. For the speed, press F11 and F3, then write down FPS and lowest in Office 304, with Reyes and with Sterling, on High and on Low (F5). 60 is smooth. If you can't hear sounds, say so, and tell me which ones I should listen to.
4. Your check of test-9 was cut off in my chat at story hole 3 ("Leah's actions in Case 1 fight against her own secret plan"). If you still have the rest, send it again. First compare it with STORY.md, because some of it may be fixed.
5. Tell me what you found, and what you would do in Step 0B. Then wait.

## Step 0B: my answer to the new rooms (the next job)

All rooms of City Hall are built after my preview pictures: Office 304, Sterling's room, Hale's room, the hall, Novak's closet, and Room 303 in the first minute. New in test-13: Hale has the same rank as Victor, so both offices have the same size and the same standard furniture. Room 303 is the biggest room (45 m2), and the hall is 4 m longer.
New in test-14: in both offices the door is beside a window with shut blinds, and you see the visitor's chair first. Victor's red lamp stands at his papers. Hale's room has the same light as Victor's. The morning starts at Hale's open door, and Leah comes in through it. And there are 8 quiet signs of what each person is like: the list is in CODE-GUIDE.md, "Each room shows its person". I said "Build all" to them. Don't explain them in the game.

1. Read my rules for rooms: CODE-GUIDE.md, "Build a room in City Hall", and KEIKIS-NOTES.md, part 2.
2. Ask me which room I want to change. Change only this room.
3. Before you move a piece of furniture, look at how real rooms are set up and show me the room from above.
4. The previews of the fencing hall, the train station, the ballroom and the card night are for later. These places aren't in the game yet.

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

**The look.** The faces, the room with Sterling and the report desk match pictures that I chose. The rooms of City Hall match my 13 preview pictures of 26 December. Room 303 is the only warm room. Don't change models, lights, colours or cameras in any room unless I ask for it.

**The rules of the game:**

- What the pen blacks out never happened. Only Hale remembers. It costs a person. It can't bring back the dead.
- The hero is always M. Hale, 2217. Players never type a name.
- The city is in America.
- One day is missing, and Hale did it. No tunnel story.
- The game breaks the 4th wall.
- Strings are checked in groups of 3: "1 of 3 is wrong", but never which one. A right group gives hints, and a hint never tells the answer.
- The game stops for every new person and shows them on the people board.
- The answers of Case 1 and Case 2, and all right pairs for the strings, stay the same.

**Your check of test-9 is already used.** These 10 changes are in the game since test-10, so don't build them again: police first, City Hall as the one building, Reyes's name at the copy machine, the letter from the Review Board, one police report, Case 2 can't send a report that warns Sterling, "Nobody started the game.", no "Compare with", photo cards for questioning, one case book with tabs and right-click to zoom.

**New in test-11:**

- Faces for Victor and Novak
- Two lines in Hale's handwriting: "My pen can open a door. It can't bring back the dead." and "My pen makes things go missing."
- **Hale's job, from your comment about real oversight jobs.** Hale is an **Investigator in the Department of Investigation**, in City Hall. The department checks police cases and city money, may enter every city office, and city workers must answer. The boss is the city's Review Board. That is why Hale can check the bakery report, answer Novak, search Office 304, question Sterling and look for Voucher 409

**Please keep these words:** "Investigator", not "Inspector", because Inspector is a police rank, also in New York, and Hale is not police. The real New York department says Investigator too. No short form "DOI" in the game, because new players don't know it.

**Already fixed before your comment:** the police come first, then Novak calls (test-10). The letter comes from the Review Board, not from Sterling (test-10). Since test-11 it gives Hale until Friday noon, so Hale can still question Sterling on Friday morning.

**Changed in the story plan:** the other M. Hale, 2211, was the head of the Department of Investigation in Room 303, Hale's own boss, and not the Director of the police. No text in the game may name or hint at a head of the department before Case 5.

## 6. What to build next, in this order

This order is a suggestion. I can change it. Each step needs my yes.

Your five ideas for a fun game that you can play again are all in here. "Your idea 1" to "Your idea 5" shows where. Some details in them didn't fit the game, so the steps below say it the right way.

### Step 1: The end of Case 1, where the pen takes a person

**Why first:** players use the pen in the first minute, and then never again. And the letter gives Hale only until Friday noon, with no proof and no witness. The pen can make this letter disappear, but it costs a person.

**Where:** Thursday morning, when the player leaves the talk with Sterling, and before the card "Thursday 11:00". CODE-GUIDE.md, part 3, has the exact place in the code. Today the letter is only a sentence on a card. On the table in front of Sterling lies a folder, so the letter in her hand is something new to make.

**What happens:**

1. Sterling has the letter from the Review Board. The proof is gone, and so is the witness.
2. Hale sees that there is ink in the pen again.
3. One page, made like the page in the first minute. Three lines stand on it:
   - "Reyes quit this morning. There is no witness."
   - "Novak cleaned Office 304 at 05:30."
   - "Victor is dead."
4. The player blacks out one line. "Victor is dead." takes no ink, because the pen can't bring back the dead.
5. All sounds stop for half a second. The letter in Sterling's hand is an empty page.
6. On the people board, the person from that line is gone, with all their strings. A small pin hole stays. **The game says nothing about it.**

**After it:** the person is gone from everything on paper. What is in a computer stays, and so does your case book. STORY.md has the list under "What must change in the game". For example, "Note from Reyes" becomes "A note with no name", but the door log still says "19:30 Reyes leaves".

**The choice changes Case 2 (your idea 2).** The one who stays gives the player a different way through Case 2. Both ways must lead to the same answer, and the right strings stay the same. STORY.md has one small difference for Reyes and one for Novak. Two details from your comment don't work: the night copies and the wax key are not Reyes's work, and the basement lights are on in Case 2.

**Before you build it:** show me every new line for both ways, and how many lines each way needs. If it is too much text, the simple way is: always Reyes.

**Done when:** a new player understands that the letter is gone, and sees on their own that a person is missing. Both cases still play to the end each way. An old save from Case 2 still opens, with nobody missing.

### Step 2: Small clues for the big secret

They are only things in the room. They are never clue cards, they get no strings, and the game never points at them.

- **Done in test-14:** a calendar in Office 304 that goes from 2 March to 4 March
- A sign for Room 301. Never write "303" anywhere between the first minute and Case 5
- **Done in test-12:** one key in Novak's closet that fits no door. It hangs on the last hook, and its label is empty
- 4 seconds of computer noise on Victor's tape recorder
- A pin hole beside Hale's own photo on the people board, from the start
- The number 22 on the sign of Hale's department. 2211 and 2217 both start with it
- "You: where were you?" on the People page. A click gives only "Not now."
- Help lines in two styles in the whole game: typed is Leah, by hand is Hale. The start does this already

### Step 3: More life, and things to touch (your ideas 1 and 4)

- Sterling and Reyes blink and breathe, like Leah does. Their faces stay the same
- Turn a clue in your hand
- **The FALSE stamp:** hold the mouse button, press it down, and hear it hit the desk
- **More small reports in the morning:** today there is only the bakery on Wednesday. Add two short ones on Thursday, before Case 2: a report, a photo, True or False. Each one has a different kind of mistake: a clock, a map, a name. No points, no money and no bribes, unless I ask for them
- A small sound of their own for each person who talks
- The sounds that are missing. Give me a list first

### Step 4: Case 2

- One text error that is still in the game: a clue says "Nobody opened locker B-14.", but another clue says that a bag went into it at 06:45. Better: "Nobody opened locker B-14 after 06:45."
- At the report desk, a black bar hides a line. That looks like the pen, but it isn't. Use paper tape there
- **The blue lamp in your hand (your idea 1):** move the light over the lock of B-14, and later over Sterling's sleeve. It is only for the powder. It doesn't show new clues on old papers
- Move the red glass on the report desk with the mouse
- Hale stamps Sterling's report about Victor: FALSE
- The end of Case 2 with the pen, like Step 1. The lines are in STORY.md
- **A card at the end of each case (your idea 5):** how many mistakes you made in questioning, and which lie Sterling believed. Two limits: wrong strings cost nothing, so the card doesn't count them. And if a person is missing, there is only an empty place. The card never says it in words

### Step 5: The game comes out of its window

- After each case, one real text file from Leah in the game's own folder. The menu says only "1 new file."
- The photo with everybody on Hale's desk, and the credits. Both lose the same person. (The photo stands there since test-14, with everybody on it)

The game only writes in its own folder. It never reads or changes anything else on the computer.

### New parts: the club, the city map, the cut tape and the fax

I said yes to these parts **in the story**. That is not a yes to build them. The steps are a suggestion, and each one needs my yes. STORY.md has the story behind every step.

**Step A comes first, before the other new parts.** It needs nothing from Steps 1 to 5.

#### Step A: One fencing bout, very plain

**This is built.** First as a plain test (`scenes/fencing/fencing_test.tscn`, see FENCING-TEST.md), then as the whole club evening in `scenes/club/`, on the branch `club/fencing-hall`. Read `docs/club/README.md` before you change anything here. The text below is the first plan.

A grey room and two simple figures. No club, no music, no story. It starts on its own, so I can try it without playing Case 1.

- The sword is the **épée**. A hit counts on the whole body, also on the hand and the foot
- First to 5 touches. If both hit at the same moment, both get a touch. Only at 4 : 4 a double hit does not count, and they go on until one of them hits alone
- Three moves: attack, block, step back. A hit into an attack counts too, because in épée nobody has the right to go first. Sometimes the other person makes a fake attack, and the player must see it in time
- When the player is hit, one key says "Touché". The player may also say nothing. The game counts both
- Two people to try: one always attacks first, one only waits and hits the arm that comes. Don't write on the screen which one it is

I love fencing, so I decide if it feels right. If the bout isn't fun, stop here, because a pretty club doesn't help then.

**Done when:** I can win and I can lose, and I can feel which of the two people I just fenced.

#### Step B: The cut tape and the fax, in Case 1

Only small things. No new room and no new clue card.

**Done in test-12:**

- The clue "Door log" has one more line: "Hall tape: 20:48 to 21:08 is cut out." It is still 15 clue cards, and all right pairs are the same
- One camera hangs in the hall. It doesn't look at the closet
- In Novak's closet: the tape recorder, and a shelf with tapes that have the number of the day. Tape 062 is missing. Nobody says why. The screen is dark, because the recorder has been broken since the tape was cut

**Still to do, and I haven't said yes to it:**

- Reyes says a few words before the sharp heels: "First soft steps. Then a fall. I was afraid, so I stayed quiet."
- A small black fingerprint on Victor's note, and Leah puts the tea down with her left hand
- The fax machine starts by itself while the player looks around: "To V. Lindholm: You were right. I found it. Call me. No e-mail." In the bin lies a paper ball: "No such day." Hale only writes: "Not now."

The new words need a little room: Case 1 has a limit of 680 words now. Tell me the new number before you change the check. No date, no month and no room number on the fax or on the tapes.

**Done when:** players ask "Who cut the tape?", and the game doesn't answer.

#### Step C: The city map and the hall

- A paper map on Hale's desk. The player picks a place on it. First there are only two places: City Hall and the Civic Club
- In City Hall, the player walks through the hall from room to room
- **Done in test-13:** next to Office 304 the wall is too long, with room for one more door. Never say why, and never write a number there
- **Post boxes in the hall, done in test-12:** a shelf with seven small boxes for letters. Six have a name card: Hale, Leah, Novak, Reyes, Sterling and Victor. The card on the last box is empty, but the box is full of letters. It is right beside Hale's box, and the player sees only the backs of the letters. A small note from Novak hangs on the front of it: "This box is always full. Whose is it?" Hale writes nothing about it
- The people of the story have a small house with their name on the map. One house has no name

**Done when:** I can go to a place and come back, and Case 1 still plays to the end.

#### Step D: A small club

One fencing hall and one small room with lockers. It opens when the player has read Sterling's club bill, on Wednesday evening, before the report at 22:14. I said "Build the club" on 27 December, and Claude has built it, so please keep it and don't build it twice. The scenes are in `scenes/club/` and `scenes/fencing/`, every line is in `data/locale/club_en.csv`, and `tests/test_club_visit.gd` plays the whole evening.

- Mr. Varga, the old teacher, lets you in, because he always has one glove too many: "Always one too many. I don't know why. So today it is for you." No name and no computer lets you in
- That extra glove is for the left hand, and no other glove looks like it (white, black finger tips, ribbed patch). It is the only hint glove. You get a plain old one for the right hand
- The locker "M. Hale" has no glove: only the name card, an old mask on its bent bib and an empty white jacket on a hanger (`docs/club/empty-gear.md`)
- Mr. Varga shows how to fence, and he is the referee: "En garde! Prêts? Allez!" His book is a real score sheet since 2 January: a grid with V for the winner and the touches for the loser (`docs/club/score-sheet-research.md`). Under Tuesday he wrote "9:00 PM, Varga and Sterling. Her attacks: 0"
- One bout with Sterling. She always attacks first, so it was not Sterling on Tuesday. She keeps her mask on, also for the salute

Case 1 must still work for a player who loses every bout, and for a player who sees nothing in the book.

#### Step E: Card night, in Case 2

Thursday evening, and over before 22:00. A letter in Hale's post box says: "Cards on Thursday. Your usual chair is free, M. Hale." Sterling, Rowe and Renn play cards, and the fourth chair is free. "Key K-14 is at the Civic Club" is a wrong answer in Case 2, so nobody shows a key there.

The other parts come with their cases: Rowe's bout and the stranger with the mask in Case 3, the City Hall ball and the file with the 20 minutes in Case 4. In Case 5, Leah plays this file, and Room 303 is the only warm room in the game. Keep every other place cold and blue until then.

**With the pen (Step 1):** when a person is gone, their name on the map and on their post box is gone too, and their place is empty. The game never says it.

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
