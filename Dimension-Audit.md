# GymApp layout dimension audit

- 9 mobile frames, each 393 × 852 px.
- Checked screen shapes and text bounds; none extend beyond their frame.
- Replaced the 45 bottom-tab font glyphs with 20 × 20 vector icon groups.
- Centered each vector icon on its 19 px tab circle and each tab label on the same slot center; measured offsets are 0 px.
- Split and repositioned the History month arrows so neither extends past the frame.
- Penpot file validation reports no issues.

The individual screen SVGs and overview sheet were regenerated from the updated Penpot frames.
- Measured visible vector-path bounds against each circle: top and bottom gaps match on all 45 tab instances (0 px difference). Per-icon gaps: Today 2 px, Sessions 3.25 px, History 2.42 px, Exercises 6.17 px, Settings 3.67 px.
- Vertically centered the suggested-exercise names and add symbols in all four row boxes: names have 16 px top/bottom gaps; add symbols have 15 px top/bottom gaps.
- Centered the three target-muscle chip labels (Chest target, Shoulder target, Add muscle): each has 6 px top and bottom text-bound gaps.
- Added separate reps and weight value fields for each displayed set: two rows in the template editor and two rows in each of the two live exercises shown.
- Expanded live workout cards and repositioned the session actions; all nine frames validate cleanly, and every shape remains within its frame.
- Kept each expanded exercise’s “+ Add set” button at the bottom of its card with 8 px bottom space.
- Placed a completion checkbox at the far right after the weight field for each of the four live set rows.
- Added automatic rest timer controls between consecutive live sets; each shows “Start break · 01:30”. Template set rows show the configured “REST · 01:30” duration.
- Removed the top exercise-add action and kept one workout-level “Add break” beside “Finish session” for breaks between exercises.
- Set live break controls between the displayed set rows at 38 px high, with 8 px gaps on both sides; template rest-duration rows have 4 px gaps on each side.
- Enlarged live reps and weight fields, break controls, and Add set buttons to 38 px high; checkboxes are 38 × 38 px. The Add break and Finish session buttons are 48 px high. Template set inputs are 20–24 px high.
- Repositioned both live exercise order numbers and icons with their cards; number text boxes are centered on the icon circles (0 px horizontal and vertical offset).
- Centered reps/weight values and column headings in their fields, widened the exercise-name and button-label text boxes, and removed the duplicate first-set number in the template.
- Increased the live REPS/WEIGHT heading boxes to 12 px high with a 2 px gap above the first set row; template column headings also have 12 px text boxes and 2 px row clearance.
- Increased the gap between live exercise cards from 3 px to 8 px.
- Sized both live exercise cards to 263 px for 38 px controls, preserving 8 px gaps and 8 px top/bottom padding; removed the third card to keep the screen at phone size.
- Expanded the session-time panel to 74 px tall, with 8 px top and bottom padding. Increased SESSION TIME text from 8 px to 12 px and the timer from 22 px to 28 px; kept both left-aligned.
- Shifted the workout cards and action row down to accommodate the taller timer panel while preserving 8 px card padding and 8 px gaps between cards. Aligned the bottoms of IN PROGRESS and SESSION TIME; positioned the status above the exercise counter with 2 px clearance and aligned right edges.

- Kept the live-workout frame at 393 × 852 px, with two exercise cards and the action row above the bottom navigation.

- Made each Add set button 38 px tall and preserved 8 px below it.

- Enlarged the live-workout title to 24 px and the date to 12 px. Centered each bottom-tab label under its icon; measured horizontal center offset is under 0.01 px for all five tabs.

- Renamed the bottom navigation label from Today to Current on all nine screens and centered each label under its matching tab icon.

- Removed exercise-type/equipment words from the muscle-group labels, leaving CHEST only; expanded both live-card divider lines to the 325 px Start break button width.

- Enlarged the Current Ready screen typography and cards for phone readability: 24 px screen title, 26 px welcome line, 48 px Start button, 80 px saved-session rows, and 12–26 px supporting text/icons. Centered all tab labels under their icons.

- Removed the UP NEXT badge from the Ready screen. Restyled both saved-session cards to match the dark-green featured plan card, with light text and lime accents.

- Replaced the featured plan block with three equal 80 px saved-session cards. The initial Ready state has no Start button; clicking a card opens its selected state with a 48 px Start session button below it. Start navigates to the live workout.
