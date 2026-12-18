# Game design: what is in the slice

This describes the game as implemented. Numbers live in `scripts/core/config.gd`
and in the resources under `resources/`.

## How you see it

First person, from inside the flat: four rooms with full-height walls, doorways
between them, a ceiling, curtains and pictures. You look with the mouse and walk
with WASD. A dot in the middle of the screen is your reach (about two metres):
put it on an object and its name and what it does appear; E or a click uses it.
Sitting and lying move your eyes to where your head would be, and you can
still look around from the sofa. The work computer, the phone and calls are
flat screens over the view, and the mouse becomes a pointer while they are up.

The look is a drab low-poly house under an overcast sky: flat faces, colours
with most of the colour taken out, dark floorboards, a haze that takes the far
side of every room, and a picture drawn small and blown up so its pixels show.
The jokes are bright; the house is not.

## Who you are

A new game asks who you are: one of six authored characters, or one you put
together (skin, hair, beard, build, height, clothes, and any habits you want).
A character is a look, a handful of traits that change the numbers, and
perhaps a habit.

| | Traits | Habit | Starts with |
| --- | --- | --- | --- |
| Offermane | Stomach x1.6, food x1.25, leisure x1.1; speed x0.86, walking costs x1.5 | Drink | Two cans of beer |
| The Manager | +8% on every lie, Illusion fades x0.8; walking costs x1.25 | Smoke, Drink, Weed | A pack, a can and a joint |
| Nass Boulette | Speed x1.18, walking costs x0.7, +7% on lies by message, absence noticed x0.8; -8% on lies on any call, stomach x0.7 | None | Nothing |
| Cockpit | Leisure x1.35, desk drain x0.6, stomach x1.2; Illusion fades x1.25, time to answer x0.85 | Smoke, Weed | A pack and a joint |
| Moritz | Energy costs x0.75, time to answer x1.15; leisure x0.85, stomach x0.85 | Drink, Smoke | Two cans of beer and a pack |
| The Fintech Bro | +10% on lies on any call, speed x1.1, $180 extra on Monday; -4% on lies by message, stomach x0.65, leisure x0.8 | Smoke, Drink, Weed, Coke | A pack, a can, a joint and a little bag |

Each of them also does one thing nobody else does, wears something nobody
asked about, and has an answer to anything that works once a meeting:

| | Only they | Also | In any meeting, once |
| --- | --- | --- | --- |
| Offermane | Eats rubbish: a wrapper or a can in his hand is +2 Energy and one thing less to bin | A fly, and crumbs in the beard | Eats into the microphone until they move on |
| The Manager | A cigarette is a meeting: each one smoked in work hours is five minutes of cover | Sunglasses indoors, a gold chain, a spare cigarette behind each ear | "Let's take that offline." |
| Nass Boulette | People keep his meetings short: each question costs half the Health | A clothes peg on his nose, a head that shines, a meatball in his pocket | Answers in full, through his nose |
| Cockpit | Every morning there is something in his pocket he cannot account for | A pilot's cap, and a slight list to one side | "This is your captain speaking." |
| Moritz | Binning rubbish does him three times the good with no daily limit; rubbish left overnight costs him double | A stopwatch round his neck, three pens, socks in sandals | "That is not on the agenda." |
| The Fintech Bro | The portfolio: at 17:00 his money moves by itself, between a fifth down and a quarter up | Earbuds, a conference lanyard, legs a quarter longer than anybody's | "What if this was an app?" |

About once every hour and a half of game time your character says something
to nobody, as a line at the top of the screen. It means nothing.

Height is real: a tall character's eyes are higher, a short one's lower. Each
of the six has a voice of their own, heard when they answer on a call. A
character of your own has no traits.

Offermane owns one outfit: a T-shirt with holes in it and a pair of boxer
shorts, over tattoos. His wardrobe offers the same three choices as anybody's
with the same effects, under other names: the T-shirt and boxers, a tie over
the T-shirt, and the T-shirt and boxers he slept in.

The difficulty list on the same screen shows names only; hover a name (or
its "?") for what it means.

## Habits

A habit is a bar from 0 to 100, shown under the four resources for the
characters who have one. It starts the week at 72, starts every later day at
55, and falls every minute you are awake (Smoke fastest, Weed slowest).
With more than one habit low at once, the worst counts in full and each of
the others by half, and Health only ever goes at the one rate.

- **Under 40** you want one: -8% on every lie, leisure does 15% less, and
  Energy leaks.
- **Under 12** you need one: -16% on every lie, leisure does barely half,
  Energy leaks, and Health goes with it, about seven points an hour
  (once, however many habits have run out).

| | Fills | Also |
| --- | --- | --- |
| Pack of Cigarettes (6) | Smoke +34 each | A little Health each |
| Joint (3 drags) | Weed +60, Smoke +30 | 90 minutes high; you are hungry again |
| Special Brownie (2 bites) | Weed +80 | 120 minutes high |
| Can of Beer (3 gulps) | Drink +36 | 1 unit of alcohol |
| Bottle of Red (6) | Drink +100 | 3.2 units. Does not fit in a pocket |
| Flask of Whisky (3) | Drink +86 | 2.4 units |
| Little Bag (4 lines) | Coke +33 each | 30 minutes buzzing each; Energy up, a little Health down |

Anybody can smoke, drink or get high; only somebody with the habit has a bar
for it to fill.

- **Alcohol** is counted in units, and you lose one about every hour and a
  half. Tipsy (+5% on lies, leisure does more) at about one unit, drunk (-14%
  on lies, a fifth less time to answer, slower on your feet, and the room
  moves) at about two and a half, plastered (worse, and it costs Health)
  past four. A habitual drinker carries an extra 1.3 units without showing
  it. Go to bed drunk and you wake up with a hangover.
- **High**: leisure and food do a fifth more. For anybody but a habitual
  smoker it also costs 5% on lies and 15% of the time to answer.
- **Buzzing** (cocaine): +6% on lies, 12% faster, everything costs 15% less
  Energy, and leisure does 15% less because you cannot sit still. When it
  wears off it takes nine Energy back.
- Martin may notice: a drunk message gets "Everything OK over there?", and
  red eyes on a video call get a question at the start of it.

Where it comes from: your pocket on Monday, two cans in the fridge door every
morning, a parcel from your mum on Monday morning (she does not send
cocaine), the QuickStop (beer and cigarettes), the Tabac, and for cocaine a
man who stands by a grey car outside the QuickStop from 10:30 to 23:30: walk
up to the driver's door. When a bar runs low the coach says where the
nearest one is, down to which key takes it out of your pocket, and Dave
offers to cover for you while you have it.

## Knowing what to do

- **The opening.** With the guided first day on, a new game starts with three
  cards: who you are, what the job is, and the three ways it ends.
- **The checklist.** One list per day in the corner of the screen. Each step
  has somewhere to be, and a yellow point hangs over it, visible through
  walls. The clock does not start until you log in for the first time.
- **What now.** Once the checklist has nothing to say, one line under your
  stats names the most useful thing to do right now, in this order: a call
  ringing, a habit that has run out, burnout, a message about to expire,
  exhaustion, a habit running low, a message waiting, an unexplained absence,
  nobody knowing what you do, a meeting about to start, a ticket about to be
  due. The same yellow point follows it. "Contextual tips" in Settings turns
  both off.

## The loop

A workday is 08:59 to 17:00 at 1.25 game minutes per real second (about 6.5
minutes), followed by a free evening that ends when you sleep. A run is five
days. Timed activities fast-forward the clock, so a run lands between 20 and
40 minutes.

The central tension: **the desk is where you defend yourself, and everywhere
else is where you recover.**

- At the desk you can answer messages, fake progress and manage gadgets, and
  you show as Available. But sitting there slowly drains Health, and every lie
  costs Energy.
- Away from the desk you restore Health and Energy, but your status turns Away
  within minutes, Suspicion climbs, and you may not even notice messages.

Everything else is a way to bend that trade-off: lies explain an absence,
gadgets fake a presence, bureaucracy and favours make work disappear.

## Resources

| | Falls | Rises |
| --- | --- | --- |
| Health | Real work, accepted responsibilities, each meeting question, time at the desk | Leisure, food, sleep |
| Energy | Lies, fake work, bureaucracy, walking, gadget upkeep | Food, coffee, naps, sleep |
| Suspicion | Convincing answers, stories that check out, real work, Illusion above 60, a friend vouching for you | Unexplained absence, ignored messages, missed meetings, failed lies, contradictions, gadget failures, failed scans, missed deadlines, a colleague telling Martin you can't be reached |
| Productivity Illusion | Time (faster when away), missed meetings and deadlines, failures | Fake updates, fake reports, emoji reactions, jargon, the Keyboard Duck, closed tickets |

Illusion saturates: the more impressive you already look, the less each fake
update adds and the faster it fades. Suspicion has a floor of 12 that looking
busy cannot get under.

## Difficulty

| | Suspicion | Work costs | Also |
| --- | --- | --- | --- |
| Intern | x0.6 | 2 HP | Forgiving boss, long reaction windows, generous recovery, cheaper gadgets |
| Corporate Survivor | x1.0 | 8 HP | The intended experience |
| Senior Bullshitter | x1.7 | 20 HP | More frequent checks, less reliable gadgets, harder lies |
| Professional Unemployed | x1.5 | run over | Any legitimate work action ends the run |

## Actions and their classes

Every action carries one class, shown as a badge wherever it is offered:

- **REAL WORK** costs Health and logs worked minutes. On Professional
  Unemployed it ends the run.
- **RESPONSIBILITY** (volunteering, accepting duties) costs Health, never ends
  the run, and usually hands you another ticket.
- **FAKE WORK**, **DELEGATE**, **AUTOMATION**, **DECEPTION**, **BUREAUCRACY**,
  **SOCIAL**, **LEISURE**, **UPKEEP** are all allowed, each with its own costs
  and risks.

The distinction the game enforces: writing a real report is work, generating a
fake one is not; fixing the bug is work, pretending to investigate is not;
doing the ticket is work, handing it to a colleague or an AI clone is not.

## Deception

Every lie is remembered. Telling one creates a **claim** in the Alibi Ledger
(ShadowIT on the work computer), and while it is active the game watches what
you do.

**Example.** At 10:00 you tell Martin your internet is down. The claim is on
record for an hour: you must not appear Available, send anything from your
work computer, or join a call on camera. IT pings your router about twelve
minutes later. If you join the 10:15 meeting on video, the game detects the
contradiction: Suspicion rises, Martin trusts you less, and a few minutes
later he asks, "You're on camera. In HD. I thought your internet wasn't
working?" You then have to explain: "It just came back", "I'm tethering", or
come clean. Joining from your phone would have been fine.

Each of the ten categories has its own evidence, weak points and follow-up:

| Category | Stronger with | Exposed by | May lead to |
| --- | --- | --- | --- |
| Internet outage | Router unplugged; a reported outage | Anything your computer does online; IT pinging the router | |
| Computer crash | Laptop really updating | Posting, ticket updates, gadgets, video | IT opening a remote session |
| Medical appointment | Doctor's note; calendar block | Showing as Available, desk activity | HR asking for the note |
| Family emergency | | Cheerful chat in channels, video calls | Martin asking who it was (you must remember) |
| Conflicting meeting | Calendar block over the time | Martin checking your calendar | Being asked for the notes |
| Production incident | A real incident in progress | Nobody else knowing about it | Being asked to write the postmortem |
| Data validation | Looking busy | Hard to disprove | Being asked for the results |
| Waiting for another team | A clarification request on the ticket | That team denying it; touching the ticket | A call to "unblock" you |
| Corporate process blocker | A Form 27-B on file | No paperwork; touching the ticket | Martin "expediting" the approval |
| Hardware malfunction | A jammed printer | Joining any call on camera for five hours | An IT hardware diagnostic (a scan) |

Rules that apply to all of them:

- Credibility depends on Suspicion, Illusion, the listener's trust in you,
  evidence, your outfit on video, coffee jitters, and how often you have used
  that story. A fourth use backfires by itself.
- Two stories that cannot both be true (at the doctor *and* firefighting an
  incident) are caught the moment the second is told to someone who heard the
  first. Colleagues gossip, so a story told to Kevin can reach Martin.
- An accepted story gives **cover**: your absence is explained while it lasts.
- A story that expires or is verified without incident counts as a successful
  deception. From Wednesday, Martin checks far more of what he is told.

## Junk food

Every morning there is junk food lying about the flat: on the desk, the coffee
table, the kitchen counter, the nightstand. Nobody remembers buying it.

- **39 kinds** (the cigarettes and bottles under "Habits" are extra, and never
  turn up by themselves) in five groups: sweet (donut, cookie, chocolate bar, cupcake,
  cake, pretzel...), frozen (cone, tub, ice lolly, pudding), crunchy (crisps,
  popcorn, nachos, dry cereal, onion rings), hot (pizza, burger, hot dog,
  fries, nuggets, taco, burrito, toastie, drumsticks, corn dog, noodles,
  pancakes, waffle) and drinks (cola, energy drink, large soda, milkshake,
  chocolate milk). Each has its own model.
- **You hold one thing at a time.** E picks it up, right click sets it down
  where you are looking, Q throws it. It goes where you go: to the sofa, to
  the desk, into a meeting.
- **A click is a bite.** Each bite gives a share of the item's Energy (and for
  comfort food a little Health), and the model shrinks: fries leave the
  carton one by one, slices leave the box.
- **Your stomach has a limit.** Every bite fills you up; past the limit you
  cannot eat, and near it you are Stuffed and walk slower. It settles with
  time. A whole pizza is more than one sitting.
- **The fridge** hands out cold things (three a day, shared with eating at the
  fridge). **The microwave** heats what you are holding if it is the kind of
  thing that should be hot: 40% more from every bite. An **energy drink**
  counts as a coffee, jitters included.
- **A pizza** can be ordered at the Gaming PC: eight slices on the doormat
  twenty minutes later, once a day.
- **What is left** is a wrapper, a can, a box. Carry it to the kitchen bin or
  throw it at one (there is a recycling bin in the office): a little Health
  for tidying, and for a long shot. Rubbish still lying about when you wake up
  costs Health, up to five points.
- What you carried off is replaced the next morning; what you left untouched
  is still there, so the flat never offers more than five new things a day.

Two toys live on the desk: a stress ball (squeezing it helps, a little, a few
times a day) and a rubber duck (it squeaks). More objects are in "The town".

## The town

The front door (in the living room) opens as you walk up to it, onto a street.
There is no loading screen: the flat and the street are one place.

| Place | What it is for |
| --- | --- |
| QuickStop | Sweets, crisps, drinks, ice cream, beer, cigarettes, scratch cards, the paper. Open 07:00 to 23:30 |
| Corner Tabac | A kiosk next door, to the right of your front door: cigarettes, joints, brownies, beer, wine, whisky, all on the counter. Open 07:30 to 23:30 |
| Patty's Take-Away | Hot food. Open 10:30 to 22:00 |
| Odds & Ends | Objects: gnome, cactus, trophy, teddy, snow globe, basketball, a business book, flowers, a rubber duck. Open 10:00 to 19:00 |
| Coffee cart | Take-away coffee (counts as a coffee), donuts, pretzels. Open 07:30 to 16:30 |
| Vending machine | Cola, energy drinks, crisps, nougat. Always open. Sometimes keeps your money |
| Newspaper box | The paper: read it for an idea for an excuse |
| Park | A bench (fresh air: Health and a little Energy), a basketball hoop (each basket is good for you, a few times a day) |

- **Buying.** Each shop puts a different selection on its shelves every day.
  Look at an item to see its price and what it gives; E buys it into your
  hand. The till lists the same goods if you would rather read than browse.
- **Pockets.** Eight slots, shown along the bottom of the screen with a
  picture of each thing. A second item in the hand pockets the first; R puts
  away what you hold; 1 to 8 or the wheel takes things out. A traffic cone, a
  gnome, a basketball or a pizza box does not fit in a pocket.
- **Objects.** Besides food there are things that only exist to be owned.
  Some do something in your hand (read the paper or the book, scratch a card,
  squeeze the teddy, shake the snow globe). Ornaments left standing on your
  desk add to how believable you are on camera. Anything that is not rubbish
  can be given to a colleague: flowers go down best.
- **People.** Shopkeepers, a barista and five neighbours, all of whom will
  say something. Colleagues turn up at set times: Brenda at the coffee cart
  in the morning and mid-afternoon, Kevin getting his steps in, Dave on the
  park bench from ten to four, Priya at the corner shop after work, and
  Martin at the coffee cart at 10:30.
- **Being seen.** At home your absence shows only as a status dot. In the
  street it has a face on it. During work hours a colleague who sees you (you
  are in front of them, within about eight metres) may tell Martin, by the
  same odds as when you ignore them: Kevin nearly always, a friend never.
  Martin seeing you himself is the worst of all. Nobody minds at lunch
  (12:00 to 12:45), in the evening, or while a story covers your absence.
  Sitting with a friend in the park counts as being in a meeting with them.

## The work computer

SynerOS opens on **Today**, which is enough to play the whole week from:

- everybody who is waiting for an answer, each with their message, the time
  left and the answers under it (the first three in full, the rest a line
  each);
- the next meeting once it is less than 45 minutes away, with the ways out;
- your open tickets, soonest first, each with the bar Martin sees and one
  button: post a fake progress update;
- two ways to look busy: the day's fake status report, and an emoji.

The full apps are in the sidebar under plain names: Chat (colleagues,
friendship and favours), Tickets (every way out of one), Meetings (the
calendar and fake blocks), Mail and Gadgets (ShadowIT: gadgets and the Alibi
Ledger). Mail appears with the first mail, Gadgets on Tuesday or with your
first lie. On a ticket, the two obvious moves (fake it, say it is blocked)
are showing and the rest are behind "More ways out". Choosing an excuse shows
the four likeliest stories with what each one risks; the others are a click
away.

## Tickets

Each ticket shows what Martin sees and what exists.

- **Fake update** raises the visible bar. At 100% it "looks done" and usually
  auto-closes at the deadline. Three or more make Martin ask for a demo.
- **Tell Martin it's blocked** attaches a story to the ticket (another team,
  process, data validation, an incident) and buys time. Touching the ticket
  afterwards contradicts it.
- **Clarification request** and **Form 27-B** are paperwork: they are the
  evidence that makes those stories check out. The form may also bury the
  ticket for good.
- **Favour**: a colleague does it. Priya is fast and flawless, Kevin is quick
  and cuts corners, Dave is slow, and Gerald can make the ticket stop existing.
  Favours come from covering for colleagues, from their calls, or a gift card.
- **AI Doppelganger** (level 2) works one ticket in the background.
- **Do the actual work** is always available, clearly marked, and hurts.

## Meetings and calls

Scheduled meetings ring at their start time; surprise calls come unannounced.
You can join from the computer or (camera off) from the phone, decline through
a calendar conflict you created, send your clone, make an excuse, or let it
ring out. Inside a call each question is timed; every answer is classified
like any other action, and silence is its own outcome. Friday's performance
review cannot be avoided, and its questions are built from your week.

Calls from colleagues and from unknown numbers are a different thing: see
"Colleagues" and "Strange calls" below.

## Automation

Bought at the gaming PC, managed from ShadowIT or the keyboard. Each gadget
has three levels, a reliability, a Heat (how visible it is to a SynerWatch
scan), and a failure with its own consequences. Running gadgets wear, worn
gadgets fail, and servicing costs Energy.

| Gadget | Does | Level 2 | Level 3 | When it fails |
| --- | --- | --- | --- | --- |
| MouseMover.exe (Tue) | Keeps your status Available | More reliable, less Heat | Passes activity scans | IT notices the identical circles and asks |
| Keyboard Duck (Tue) | Slowly raises Illusion | Fake code window passes screen checks | Fake work costs no Energy | It posts gibberish to the team channel |
| Chatbot Team (Wed) | Answers routine messages | Posts fictional ticket updates | Sends the daily report | It invents a project and a customer |
| Meeting Assistant (Thu) | Offers to answer meeting questions | Steps in when you freeze | More reliable | It answers with something absurd |
| AI Doppelganger (Thu) | Attends optional meetings | Works a ticket | More reliable, more independent | It melts down on camera |

The Doppelganger needs the Chatbot Team and the Meeting Assistant first. It is
autonomous: now and then it decides something on your behalf (volunteers you,
asks for a raise, approves a pull request).

**Combinations** switch on when both gadgets run:

- **Ghost Shift** (MouseMover + Chatbot Team): routine messages are answered
  at once and never reach you. More Heat.
- **Desk Theatre** (MouseMover + Keyboard Duck): less Heat, more fragile.
- **Empty Chair** (Meeting Assistant + Doppelganger): the clone can attend
  mandatory meetings. Much higher risk of it going off-script.

Gadgets also create facts. A chatbot answering while your "internet is down"
contradicts you.

## Martin, and everyone else

Martin is corporate, slightly incompetent, obsessed with productivity and fond
of meetings. The game tracks, for him and for every other character:

- **Relationship**: rises when you help or flatter, falls when you are caught
  or ignore them.
- **Mood** (pleased to furious): shown in SynerTeams; it shifts how readily
  they believe you.
- **Knowledge**: which of your claims they have heard.
- **Caught count**: how often they have seen a story fall apart.

Martin additionally has an **escalation state** driven by Suspicion: Unbothered,
Keeping an eye on you, Micromanaging (hourly status lines), Building a case
(a formal warning, unannounced scans). Each step makes him contact you more
often and scrutinise meetings harder.

## Colleagues

Five people at SynerCorp are colleagues rather than management. Each one can
tell on you, and each one can be turned into the reason you don't have to work.

| | Who | Tells Martin when ignored | As a friend |
| --- | --- | --- | --- |
| Priya Nair | Does everyone's job | Sometimes | Takes tickets (fast, flawless), takes a question for you in team meetings, vouches for you to Martin |
| Kevin Marsh | Reports everything, loves visibility | Nearly always | Takes tickets (they may bounce), reads you Martin's calendar, talks you up in the channel every day, fixes your numbers on his dashboard |
| Dave Kowalski | Has not done a ticket since 2019 | Almost never | Covers for you (45 or 90 minutes of official absence), takes tickets (slowly), warns you before surprise checks |
| Brenda Okafor | Office manager, knows everything | Often | Warns you before surprise checks, loses your invite to a meeting, keeps Martin busy for 45 minutes |
| Gerald Pym | Records, sub-basement 3 | Never | Misfiles a ticket so it stops existing, puts you on the basement rota (an hour of official absence) |

**Friendship** is the relationship value (0 to 100) every character already
had, read in five tiers: Has it in for you, Cold, Colleague, Friendly, Partner
in crime. It rises when you pick up their calls, cover for them, answer
kindly, make small talk (once a day each) or send a gift card (one a day),
and falls when you ignore, refuse or blame them. Each colleague's page in
SynerTeams shows the tier, how far the next one is, and what it unlocks.

**Telling on you.** When a colleague's message expires or their call rings
out, they may tell Martin: Suspicion rises, and four times out of ten he then
asks you about it himself, naming who told him. The chance is the colleague's
own readiness to tell (Kevin 75%, Brenda 40%, Priya 20%, Dave 8%, Gerald 0%)
scaled by the tier: more for someone cold or hostile, and zero from Friendly
up. Rejecting a call halves it, an accepted excuse cancels it, and nobody
tells on someone who is officially out. A colleague tells at most twice a
day. One who has it in for you also reports any absence of 25 minutes.

**Friends** never tell on you, keep your stories to themselves (stories told
to people who dislike you reach Martin faster), and do favours. Some are
automatic once the friendship is there (warnings, a wingman in meetings,
public praise); the rest are asked for on their SynerTeams page and cost
favours, the currency colleagues owe you.

**Their calls.** Colleagues ring you, sometimes asking by message first.
These calls are not meetings: they cost no Health, the time counts as paid
slacking, and missing one never reaches Martin unless the caller takes it
there. Each colleague has a story told over the week in calls, and what you
said earlier changes what comes next:

- **Brenda** introduces the cast on Monday, trades secrets on Wednesday
  (what you learn about Kevin or Dave is a card you can play once, on
  anything they ask of you), and tells you what is in your review file on
  Friday.
- **Dave** rings from the driving range on Tuesday needing a fake vendor, and
  on Thursday when Martin asks for the vendor's name.
- **Priya** needs someone to listen on Tuesday, and on Thursday has her
  resignation written. If she sends it, her work lands on you.
- **Kevin** shows you a dashboard on Wednesday on which your status is green
  99.7% of the time, including at 3am.
- **Gerald** rings from sub-basement 3 on Tuesday, and on Friday a box has
  split and some of your tickets are on the floor.

A colleague whose call you miss tries once more later that day.

## Strange calls

From Tuesday, unknown numbers ring. Nobody at SynerCorp ever hears about
these calls, so they can be rejected freely, but most are worth taking:

| Call | Sounds like | Worth it for |
| --- | --- | --- |
| The chair-warranty robocall | A robot, one word at a time | Leave it on speaker: a 25-minute "vendor call" appears in your calendar |
| A fax machine | A fax machine | Screech back convincingly and it faxes you a Form 27-B, which is evidence for a process blocker |
| Somebody's Nana | A warbling landline | She thinks you are Tobias. Stay on and she will back up a family emergency |
| Number withheld | A cheap voice changer | Sells you what Martin does at two on Tuesdays and Thursdays: a card to play on him, once |
| Martin's pocket | Fabric | Say nothing and you overhear the rest of his plans for the day |
| You | You, corrupted | Your AI Doppelganger wants Fridays and a name (only if you own one) |

Every character has a voice: gibberish, but with their own pitch, pace and
melody, played line by line on calls. Dave on the driving range has one bar
of signal, and Gerald sounds like he is at the bottom of a lift shaft.

## The week

| Day | Introduces | Notable events |
| --- | --- | --- |
| Monday | Controls, the workstation, messaging, fake progress, the first lie | Standup, sprint planning, first tickets, the timesheet, Brenda's welcome call, a parcel from your mum, Dave on where the Tabac is, Priya on lunch |
| Tuesday | Automation: MouseMover and the Keyboard Duck go on sale | Phishing test, the calendar-conflict trick, a reply-all storm, Gerald, Dave at the driving range, Priya |
| Wednesday | "Trust, but verify": stories get checked; the Alibi Ledger | A device scan, a production incident, the connection-trouble question, Mandatory Fun, Brenda's secrets, Kevin's dashboard |
| Thursday | Gadget strain, failures and combinations | SynerWatch goes live, the skip-level with senior management, a productivity audit, a 1:1, Dave's vendor, Priya's resignation |
| Friday | The performance review | Another scan, a demo demand, Gerald's box, Brenda on your file, the review at 15:30 |

The ten events the design calls for: a surprise boss message, the daily
standup, an urgent unfinished task (when a deadline is close and nothing is
done), an accidental screen share (during a video call), the internet-outage
excuse, a mouse-jiggler malfunction, a surprise video call, the corporate
productivity audit, the meeting with senior management, and the Friday
review. Around sixty more fill the week, among them ten scripted calls from
colleagues and six strange ones.

## The apartment

Every interactive object has a purpose:

| Room | Object | Purpose |
| --- | --- | --- |
| Office | Work Computer | SynerOS: Today, Chat, Tickets, Meetings, Mail, Gadgets |
| | Keyboard & Mouse | Wiggle to stay Available; switch and service gadgets |
| | Coffee Mug | A sip of Energy; wedge it on the spacebar to fake typing |
| | Company Laptop | Force an update: 30 excused minutes, and evidence for a crash |
| | Office Chair | Stage a busy desk; nap near the keyboard |
| | Gaming PC | The shop; order a pizza |
| | Printer | Forge a doctor's note (can jam, which is evidence too) |
| | Router | Create a real outage: evidence, but you go dark |
| Living room | Sofa, Television, Console | Health and Energy; TV can inspire an excuse |
| | Bookshelf | Fluent in Buzzword: better jargon |
| | Exercise Bike | Health, clears jitters, cheaper actions for a while |
| Kitchen | Refrigerator, Microwave, Table | Food; limited stock per day. The fridge also hands you something to carry, and has two cans of beer in the door; the microwave heats what you hold |
| | Kitchen Bin | Rubbish goes here (by hand, or thrown) |
| | Coffee Machine | Energy; refills the mug; too many cause jitters |
| Bedroom | Bed | Naps by day; sleep ends the evening |
| | Wardrobe | Outfit: a shirt helps on video, pajamas help you relax |
| | Phone Charger | Dock to charge; a docked phone cannot be answered |

## Winning and losing

- **Win**: reach Friday 17:00 employed and alive.
- **Fired**: Suspicion reaches 100.
- **Burnout**: Health reaches 0.
- **Disqualified**: any real work on Professional Unemployed.

The final screen shows work avoidance (the share of paid time with no real
work), salary earned, actual work time, successful deceptions, final suspicion,
final health and automation efficiency. A week with zero real work earns the
special rating **IMMACULATE**. It also counts the colleagues you befriended,
the favours you called in and how often you were told on.

The letter grade is separate and is made of *paid slacking*: leisure taken
between 09:00 and 17:00, time on the phone with colleagues included. With zero real work, 8 hours of it over the week is
an A and 14 hours an S; any real work caps the grade at B. This is what stops
"sit at the desk all week" from being the best strategy.

## Not in the slice

Multiple weeks or a campaign, promotions and raises, more apartments, more
bosses, the full AI-clone storyline, Steam features, localisation, gamepad
support, jumping and crouching, cooking, carrying furniture, a view out of the
windows, traffic, more than one street, going into the neighbours' houses,
and accessibility options beyond volume, sensitivity, field of view
and head bob.
