# Changelog

## 1.5.1 (2026-12-04)

v1.5.1, no false "wore off":

- An XP buff that still has time left is only reported gone when the game confirms it is no longer on you. Before,
  a buff the aura list could not read (or one listed after an unreadable aura) was reported "wore off" while it was
  still running (Andy: Well-Rested x3 with 14 min left).
- Queued wore-off alerts recheck your buffs when combat ends. The last 20 wear-off decisions are kept in the saved
  data (`xpGoneLog`) to check against the real client.

## 1.5.0 (2026-12-04)

v1.5.0 (ILL-1299 follow-up), XP buffs and a clearer timeline:

- Any buff that raises the XP you earn is now tracked: the Cozy Sleeping Bag's Well-Rested, a food buff, or any
  other aura whose description mentions experience (Forever's own included, found by reading the spell's text).
- A few minutes before a timed XP buff ends you get a toast and a chat line, "Hearty Feast ends in 5 min", once per
  application. Choose how many minutes (1 to 15, default 5) in Settings, or with `/rlvl xpwarn <minutes>`.
- When one wears off you get "Hearty Feast wore off". For the sleeping bag it says "Sleeping bag buff wore off · lie
  down again for +3% XP" when the bag is ready, or when it will be ("ready in 34m"). Eating again before it runs out,
  dying and loading screens don't count as wearing off.
- These alerts wait until you leave combat, never mention an ignored character, and each has its own switch ("XP buff
  ending soon", "XP buff wore off", both on). Right-click one to dismiss it or turn that kind off, like every alert.
- NOW PLAYING shows a small green tag next to its heading while you have an XP buff: "+3% XP · 1h 12m" (the
  bonuses added up and the soonest end). Hover it for each buff and its time left. Buffs with no end, such as
  Discoverer's Delight, are shown there but never alerted.
- Timeline: the end of a lane also says the time left where that helps tell lanes apart: "Sun 6 · 2d 1h" on the
  first two, and on any lane that ends on the same day as the one before or after it. A label too long for the room
  at the right edge moves inside, over the end of its bar.
- Timeline: when the days run into a new month, its first label names the month ("Dec 1"), and a lane end or the
  heading in another month than today reads "Tue 1 Dec".
- Timeline: the percent column has a heading, RESTED.

## 1.4.2 (2026-12-04)

v1.4.2 (ILL-1299 follow-up), a timeline that says something:

- The timeline is no longer a fixed 48 hours. It now runs from now to when your last resting character is full,
  in whole days (at least 2, at most 12), so the bars no longer all stretch to the same edge.
- Each bar ends when that character is full, with the day there ("Sun 6", or "Sun 06:22" within the next two
  days), so the shortest bar is the one full soonest. A character already full is a green dot on Now. One that fills
  after 12 days runs to the edge with an arrow and its date.
- The axis has a tick and the day ("Sat 5") at each midnight, labelled every day or every second day so labels never
  collide, with alternate days faintly banded. The night shading, the +12h/+24h labels and the "FULL AFTER 48h"
  column are gone.
- A character logged out in the wild gets a red lane with a short stub and "Not resting · log in and hearth"
  instead of a date weeks away. These lanes sort after every filling character.
- The heading reads "WHEN EACH IS FULL · Le Beouf full Sun 06:22" (whoever fills next).
- Scrolling the timeline no longer redraws its axis.

## 1.4.1 (2026-12-02)

v1.4.1, menus you can read:

- Hovering an item in the right-click menus (a character's Ignore / Open details, and an alert's Dismiss / Disable) no longer hides its text.

## 1.4.0 (2026-12-02)

v1.4 (ILL-1299 follow-up), ignore characters:

- Ignore a character you don't level here, such as a bank alt: right-click its row (or the #1 card) and choose
  "Ignore <Name>", click Ignore on its card, or type `/rlvl ignore <name>`. The same places offer "Stop ignoring",
  and so does the new "Ignored characters" section of the settings. `/rlvl hide|show` still work.
- Ignored characters are greyed out in a list of their own at the very bottom, under an IGNORED · N heading, after
  the max level characters. Click the heading to fold the list away or open it again (remembered). The heading
  takes a row of the five-row list and scrolls with it. They show whatever "Show max level characters" (the switch
  that was "Show max level and hidden") is set to.
- An ignored character never counts: it is never #1 or "next", it has no timeline lane, no alerts mention it, and
  the legend, compact pips and datatext leave it out.
- Logged into an ignored character: no logout, ran-out or low-rest warning and no card under the Esc menu, and
  NOW PLAYING says "Ignored" in muted words instead of a red NOT RESTING.
- Ignoring is local to each WoW account's saved data and is never synced. A linked account's character can be
  ignored the same way.

v1.3.2, a minimap button you can read:

- The minimap button and the compact bar now use a bold glyph (a golden crescent moon with a white sleep z) made to
  read at the minimap's 18 px. The detailed hourglass stays the addon-list icon and the Settings > About logo.

v1.3.1 (ILL-1299 follow-up), a window that stays one size:

- The list under the #1 card shows five characters, and the window keeps one height however many characters you
  have: fewer than five leave the empty slots blank, and more than five get a scrollbar. Drag its thumb, click the
  track to move a page of five, or use the mouse wheel to move one row. The window opens at the top of the list, and
  the list keeps its place while it updates.
- The rows always leave room for the scrollbar, so the columns never move, and the state chips stay lined up with
  NOW PLAYING's.
- Under ElvUI the scrollbar goes through ElvUI's own scrollbar skin, so a skin such as WC3 dresses it too.
- The timeline shows five lanes and uses the same scrollbar. The Settings page, when it scrolls, uses it as well.

v1.3 (ILL-1299), icon, title bar and settings:

- An app icon: a golden hourglass under a silver crescent moon, with blue moonlight sand (generated for this addon).
  It is the minimap button, the datatext icon, the addon list icon and the logo in Settings > About.
- The minimap button now shows by default, with or without ElvUI (1.2 hid it whenever ElvUI was loaded, so it
  looked missing). One switch, "Minimap button", and `/rlvl minimap` hide or show it; a button you hid stays hidden.
  Left-click opens the window, right-click opens the settings, drag moves it around the minimap. Saved data moves to
  version 3 (the old "even with ElvUI" flag is dropped).
- The title bar's top right is now chevron, cog and X: the chevron (up) goes to compact mode, the cog opens the
  settings (right-click it to unlock or lock the notifications), X closes. The compact bar has the same three, with
  the chevron pointing down to expand. While compact mode is on, /rlvl and a minimap left-click show or hide the
  compact bar (its X hides it too); the chevron is the way back to the full window. Under ElvUI they go
  through ElvUI's own close and arrow-button skins, so a skin such as WC3 dresses them as its own.
- A Settings window of its own (the cog, the minimap right-click, `/rlvl options`): General, Accounts (whose
  characters show, link or unlink), Alerts (each alert and the low rest threshold), Positions and About. Esc closes
  it, and it opens where you last dragged it; on a screen too short for it the page scrolls. The page in Esc >
  Options > AddOns shows the same content, and a change on one shows on the other.
- Positions: "Unlock notifications" enters move mode with the settings window docked beside the placeholders, and
  reads "Lock notifications" until you lock them again; "Reset positions" puts them all back. `/rlvl move` still
  works.
- The roster tip stays on screen when it opens by a minimap button in the top-right corner.

v1.1 (ILL-1272), sync:

- Once two accounts are paired, logging in on one while the other is online syncs both ways at once: the online
  client answers the login hello, so the newcomer sends its roster too (before, it waited for the 15-minute ticker
  unless the two shared a guild or group).
- A long roster no longer fails to arrive: the half-received buffer expires 60 s after its last chunk, not its first.
- /rlvl unlink frees that account's peer slot (at most 8), so a new account can pair later.
- A sender's "-Realm" is kept when it is not our realm, so a same-named character on another realm never matches a
  link (Forever reports no realm, so nothing changes there).

v1.1 (ILL-1272), options:

- Show accounts: all, this account, or one linked account (options page, the ElvUI /ec page, /rlvl accounts, and a
  button in the main window's footer when more than one account is in the roster). Hidden accounts leave the hero,
  the roster, compact mode and the datatext; alerts still cover every account.
- Low rest warning threshold: 5 to 50% of a full bar (default 10%), on the options page, /ec and /rlvl low. The chat
  line says it: "running low here: 0.1 levels left, under 10% of full".
- Saved data moves to version 2; v1 files load with the defaults, and damaged values are reset.

v1.1 (ILL-1272), movable notifications:

- /rlvl move (or "Move notifications" on the options page or /ec) shows the logout warning, the toasts and the Esc
  menu card as labelled placeholders in their real size and style. Drag them; Reset puts one back, Reset all puts all
  back, Done or Esc finishes. Not in combat (combat closes it).
- Positions are saved per account, anchored to the nearest screen edge, kept on screen, and applied again when the
  UI scale or the window size changes. Toasts stack away from the nearer edge.
- The Esc menu card stays attached under the menu until you move it; Reset attaches it again.
- With ElvUI, the three are also ElvUI movers in their own "Rested Leveling" group in /moveui. Moving or resetting
  them either way saves to the same place.

v1.1 (ILL-1272), 48-hour fill timeline:

- The main window's band has two tabs, ROSTER and TIMELINE (remembered). The timeline runs from now to 48 hours
  ahead with the nights shaded and a NOW line: one lane per character, soonest full first, a bar in its state colour
  up to the moment it is full and the clock time there. One already full sits on NOW; one that fills later runs to
  the edge, fades, and gives the date. Hover a lane for "Full in ... (clock)"; click it for the card.

Fixes from the first in-game run (ILL-1274):

- Button labels stay readable on hover (every button and the close cross): the label draws above the hover face.
- Real-life time to full everywhere a character's rest shows (hero, rows, card, mini-roster, tooltips):
  "Full in 9d 23h (Thu 4 Dec, 22:40)", "Full in 6h 20m (today 18:40)", "Full for 2d 4h". The card's rest line
  explains the maths on hover (5% of a level per 8h in an inn or city, full at 1.5 levels: 10 days from empty).
- When nobody has rest banked, the hero no longer says "play next" a 0.0: it says who fills first and when. "First,
  take ... to an inn" is always about the character you are on.
- Professions are listed once each (Forever reported some twice); saved duplicates are cleaned on login.
- "Link account..." links in place: it opens a name field in the guide (or the footer), Enter links the same way as
  /rlvl link, Esc cancels. The field then says "Linked to ... Waiting for them to link you back" or "Paired with ...,
  synced 5m ago", with Unlink.
- Offline characters show their class crest with a grey race emblem instead of a stock face that was not theirs (the
  game cannot draw another character's look while it is offline; see docs/API.md). Only the character you are on is
  drawn live, on the card's 3D stage too.
- The Esc-menu card and the logout banner lay out the same on the first open as on later ones: the card is sized from
  the menu and hangs under it, Details sits on the right edge in line with the close X, and the next-character line
  is shortened instead of pushing the button out. Nobody is offered as "next" when nobody has rest banked.

Review follow-ups (ILL-1274):

- With nothing banked anywhere, the Esc-menu card and the logout banner now name the same character as the hero: the
  one that fills first (least time to full), not the one with a little more banked outside.
- When the hero is the one that fills first, the roster below it is numbered from 1 in sort order.
- The inline link field closes (and lets go of the keyboard) when its window hides mid-edit. A link that does not take
  (at most 8 links) keeps the field open with the name and says why under it.
- Shortened lines never cut a character in half ("·", accented names).
- Roster rows drop the clock time when full is more than two days away ("~30% · Full in 27d 22h"), so the line never
  clips; the tooltip and the card keep it.
- The race emblem on offline portraits is only partly washed out and slightly lifted, so the race reads at a glance.
- Riding is no longer listed as a profession.
- Not changed: Unlink still acts at once, without a confirmation step (it is one click to link again).

Speech bubble (ILL-1276):

- The card's speech bubble never cuts a line short ("Give me 9 days 2..."): it wraps to as many lines as the line
  needs, in balanced lines without an orphan word, and grows down the stage. Only if it would reach the note under it
  does it drop one font step. It measures again a frame after the card opens, when ElvUI's wider font has settled.

Save my look (ILL-1279):

- On your own card (click the NOW PLAYING strip, or right-click it for a menu): "Save my look". Out of combat, the
  UI hides for about a second, your character stands alone on a dark backdrop, the game takes one .tga screenshot and
  everything comes back (Esc or a click cancels; combat, a failed shot or a loading screen also put everything back).
  It is refused while a merchant, bank, mailbox, quest, trade or similar window or a popup is open ("Close the merchant
  window first."), since hiding the UI would close it. Each save is about 8 MB; old screenshots in
  `_forever_\Screenshots` can be deleted.
- After a game restart, that character's portrait everywhere else (hero, rows, card, alerts, and on your linked
  account) is its own face, cropped from the screenshot into the usual ring. If the file is gone it quietly shows the
  class crest again. "Clear look" removes it. The character you are on always shows its live portrait.
- The hidden `/rlvl shotprobe` experiment is gone; what it found is in docs/API.md.

Save my look, round 2 (ILL-1279, from Andy's 1.1.1 run):

- Your own card frames the live model from the waist up in the right half of the stage, and the speech bubble stays in
  the left half: it ends, tail included, at least 12 px short of the figure (it ran into her head). Lines that need
  the room wrap instead. Same on everyone else's card, against their portrait. "Save my look" moved under the bubble.
- The shot is a still stand: the stand animation is frozen on its first frame with weapons sheathed and hidden, so it
  no longer catches an idle fidget (a shrug, eyes shut).
- Badges follow what is in the disc: a face (your live portrait or a saved look) gets the class crest as its badge; no
  face, the class crest is the picture and the race emblem the badge.
- A card line is no longer cut ("Feathermoon Stronghold...") when ElvUI's wider font settles after the card opens.
- The next-step line above NOW PLAYING fits whole: a smaller size or two lines, never under the button.

## 1.0.0 (unreleased)

First release.

- Roster of every character, sorted so the top one is the one to play next: full first (longest full on top), then
  nearly full, then most double XP banked, then empty, then max level / hidden (dimmed).
- State colours with a word and icon for each: green full, yellow 90%+, orange resting, red logged out outside.
- PLAY NEXT hero card, current-character strip (rested left, double-XP kills left, rested used this session).
- Character card: the character on a stage (an inn at night, or a cold road if parked outside), a speech line made
  from its own data, and tidbits (/played, hearth, gold, professions, guild, gear, ...).
- Cross-account sync between paired accounts: /rlvl link <Name> on both sides; nothing is sent to or accepted from
  an unpaired name.
- Scope for 1.0: no account filter (other accounts' rows carry an account tag) and the low-rest warning is fixed at
  10% of the cap.
- Cross-account roster through hidden addon messages between your own clients (same realm and faction).
- Alerts without popups: logging out outside a rested area (banner, sound, chat: move to cancel), a strip under the
  Esc menu, rested ran out (who's next), alts filling up, login digest, sleeping bag ready. Each can be turned off.
- Compact mode, LibDataBroker feed (ElvUI datatext), minimap button, Settings page, ElvUI options page.
- Default style, and an ElvUI style that goes through ElvUI's own skin functions (ElvUI_WC3 applies on top).
- Builds on Rested Watch by doc_biddle (GPL-3.0): projection, calibration, Well Rested rank reader, sleeping bag.
