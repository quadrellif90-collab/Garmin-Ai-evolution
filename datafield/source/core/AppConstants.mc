import Toybox.Lang;
// Shared sizes, declared at module level: class constants are not reliably reachable
// as ClassName.CONST from other files, module-level consts are.
const TAPE_LENGTH = 600;        // 10 min of 1 Hz samples for the power tape
const SAMPLE_WINDOW = 1800;     // 30 min of 1 Hz samples
const NP_WINDOW_SAMPLES = 30;   // 30 s rolling window for NP
const DURABILITY_KJ = 1500.0;   // work after which late 5 min power is compared
const TILE_COUNT = 4;           // configurable tiles on the Ride page
const TILE_SAMPLES = 30;        // 30 s of history for the mini graph of each tile
const PROFILE_POINTS = 40;       // climb profile: 40 altitude samples, one every 5 s
