# Tavern recruitment contract

TAD §§9.2 and 9.5 and issue #292.

- Query `tavern_status(seat, gate)` for the active faction’s friendly Tavern. It returns the current candidate IDs and price, refresh day, occupation flag, and any legacy pending job. Use `hero_recruitment_restriction(seat, gate)` for the current command restriction.
- Call `recruit_hero(seat, gate, candidate_id)` with the selected settlement's gate. A successful return commits the charge, consumes the candidate and daily allowance, and immediately places a level-1 hero without troops or artifacts. A rejected command leaves all state unchanged.
- On success, re-read `visiting_army_id(gate)` and the shared army's hero roster. A vacant gate gets a new army with full movement. A friendly visitor gets the new hero if it has room and keeps its spent movement fraction. Recruitment preserves existing army selection unless the faction had none. The settlement remains addressable at the same gate.
- The save schema already represents both active and pending heroes. Loading a legacy paid job retains its candidate consumption, scheduled day and daily allowance. Normal owner turns complete it when legal. Occupation or a blocked gate can delay completion, and capture cancels it without refund. Loading itself never completes the job or charges gold.
