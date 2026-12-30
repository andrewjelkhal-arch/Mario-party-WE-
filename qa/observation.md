# Observing a full table

[Open the offline scorecard](../design/playtest.html) on the observer's device. Choose **Print blank sheet** if a browser would distract. Let the group finish before anyone asks about another game. Log the first match of each session and mark later matches as rematches. Keep real reactions separate from automated results.

## Interpreting the numbers

* The three targets are three unsolicited rematch requests in the first five group sessions, one documented highlight in each and no qualified 12-round game over 45 minutes. There must be at least one complete timing sample. An additional full-table rematch still counts toward the time limit. The founder judges what happened in the room.
* A group needs at least two people initially and at the end. New reports also need a prompt answered beyond rolling by at least two seats. An auto-roll uses the same command as a roll. Votes, bids, calls, passes, purchases and landlord decisions signal participation. These totals cannot verify that different people held the controls.
* A full-table timing sample needs eight people continuously, ordinary clocks and no seat replacements. New reports require an answer beyond rolling from every seat. A 45:00 game passes the time check. At 45:01 it fails. Older reports without complete attendance can be entered by hand if the observer recorded these facts. Resumed matches, training and practice produce no uninterrupted record.
* The organizer sees **landlord seats** who made a decision out of those who got an offer. Each seat counts once per match even with repeat offers. Cut and Rig count decisions. The breakdown separates manual choices from the combined total including bots and defaults. The count of seats that played a duel excludes a proxy appearance when the landlord hires a temp. Playing the finale does not count as playing a rent duel.
* The wait estimate runs between chances to act, starting as soon as a seat locks a call or a ticket. It excludes pauses. Wall time includes pauses. The opening screen and closing awards sit outside the match clock. A gold bar marks the first offered landlord choice, including those offered to bots.
* All reports are optional. The game keeps recent reports in memory, saves only on request and sends the private service copy only to the organizer. The extra seat sets live on the authority during a match. Only totals leave it. Reports contain no names, button sequences, addresses, join codes, seeds or recordings.
* The local log keeps up to 50 entries. Export a backup before moving the page. Importing a backup can restore notes to a matching, unannotated entry. Existing observations take priority. Avoid identifying anyone in notes.

## Checks

* [Economy and decision tests](../tests/terms.gd) cover repeated offers, automatic rolls, a timeout, a temp, an ineligible responder, lock-in timing, invalid counters and a fresh rematch.
* [Hosted tests](../tests/hosted.gd) check the organizer-only copy and field filtering. [Eight socket clients](../tests/fulltable.gd) exercise both kinds of landlord choice and interrupt two seats.
* With a separate Playwright installation, run `node tests/scorecard.cjs` and `node tests/scorecard.cjs --webkit` from the repo. The tests use temporary browser profiles and synthetic fixtures. They check the attendance and timing boundary, duplicates, persistence, restored notes, source filtering, mobile widths and offline operation. Chromium also generates the blank worksheet in memory on A4 and Letter.

The test fixtures supply no evidence about human enjoyment or actual play time.
