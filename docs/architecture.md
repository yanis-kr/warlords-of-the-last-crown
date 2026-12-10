# Architecture

`game_state.gd` owns the deterministic player and round state and applies turn and reset rules without UI dependencies. `main.gd` owns native controls and delegates mutations to state. The headless runner tests state independently and loads and instantiates the scene. Keep future rules deterministic and independently testable; use data-driven definitions when real units and maps are designed. The web export uses Compatibility and single-threaded templates. This is an intentionally small POC, not a commitment to future game rules.
