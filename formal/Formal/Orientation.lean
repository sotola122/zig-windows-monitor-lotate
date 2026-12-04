/-!
# Rotation steps

A model of the orientation logic in `src/logic.zig`:

* `nextOrientation` is `logic.nextOrientation` (one step on a `DMDO_*` value);
* `fromDisplayConfig` / `toDisplayConfig` are `logic.fromDisplayConfig` /
  `logic.toDisplayConfig` (`DISPLAYCONFIG_ROTATION` 1..4 versus `DMDO_*` 0..3);
* `rotationStep` is `logic.rotationStep` (the `SetDisplayConfig` step on a
  path's raw `rotation`);
* `swapsDimensions` is `logic.swapsDimensions` (the fallback path swaps width
  and height when the mode turns between landscape and portrait);
* `directionForHotkey` is `logic.directionForHotkey`.

The Zig code works on `u32`; the Lean model on `Nat`. The functions only
compare against the constants 0..4, so the two agree on every `u32` (the
vectors check this at the edges, including `0xFFFFFFFF`).

Values outside the valid range are kept faithfully: they behave like the
default orientation (`nextOrientation_unknown`, `fromDisplayConfig_unknown`),
and a step from one always lands on a valid value.
-/

namespace Formal.Orientation

inductive Direction where
  | cw
  | ccw
  deriving DecidableEq, Repr

def Direction.opposite : Direction → Direction
  | .cw => .ccw
  | .ccw => .cw

/-- `DMDO_DEFAULT`, `DMDO_90`, `DMDO_180`, `DMDO_270` are 0..3. -/
def Valid (o : Nat) : Prop := o < 4

/-- `logic.nextOrientation`. -/
def nextOrientation : Direction → Nat → Nat
  | .cw, 0 => 1
  | .cw, 1 => 2
  | .cw, 2 => 3
  | .cw, 3 => 0
  | .cw, _ => 1
  | .ccw, 0 => 3
  | .ccw, 1 => 0
  | .ccw, 2 => 1
  | .ccw, 3 => 2
  | .ccw, _ => 3

/-- `logic.fromDisplayConfig`: `DISPLAYCONFIG_ROTATION` to `DMDO_*`. -/
def fromDisplayConfig : Nat → Nat
  | 1 => 0
  | 2 => 1
  | 3 => 2
  | 4 => 3
  | _ => 0

/-- `logic.toDisplayConfig`: `DMDO_*` to `DISPLAYCONFIG_ROTATION`. -/
def toDisplayConfig : Nat → Nat
  | 0 => 1
  | 1 => 2
  | 2 => 3
  | 3 => 4
  | _ => 1

/-- `logic.rotationStep`: read the raw rotation, step, write it back. -/
def rotationStep (d : Direction) (r : Nat) : Nat :=
  toDisplayConfig (nextOrientation d (fromDisplayConfig r))

/-- `logic.isPortrait`. -/
def isPortrait (o : Nat) : Bool := o == 1 || o == 3

/-- `logic.swapsDimensions`. -/
def swapsDimensions (from_ to : Nat) : Bool := isPortrait from_ != isPortrait to

/-- `logic.directionForHotkey`: `RegisterHotKey` ids 1 and 2. -/
def directionForHotkey : Int → Option Direction
  | 1 => some .cw
  | 2 => some .ccw
  | _ => none

/-- A display path as far as rotation is concerned: the raw `rotation` field
and everything else, which a step must leave alone. -/
structure Path (α : Type) where
  rotation : Nat
  rest : α

/-- `rotateDisplay` in `src/main.zig`, steps 6 and 7: read the rotation of the
chosen path, compute the next one, write it back. -/
def applyStep {α : Type} (d : Direction) (p : Path α) : Path α :=
  { p with rotation := rotationStep d p.rotation }

/-- Every `Nat` is 0, 1, 2, 3, or at least 4. -/
theorem cases4 (n : Nat) : n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 ∨ 4 ≤ n := by omega

theorem cases_lt4 {n : Nat} (h : n < 4) : n = 0 ∨ n = 1 ∨ n = 2 ∨ n = 3 := by omega

theorem cases_1to4 {r : Nat} (h1 : 1 ≤ r) (h2 : r ≤ 4) : r = 1 ∨ r = 2 ∨ r = 3 ∨ r = 4 := by
  omega

/-! ## `nextOrientation` -/

/-- A value that is not a `DMDO_*` value steps like the default orientation. -/
theorem nextOrientation_unknown (d : Direction) {n : Nat} (h : 4 ≤ n) :
    nextOrientation d n = nextOrientation d 0 := by
  obtain ⟨m, rfl⟩ := Nat.exists_eq_add_of_le' h
  cases d <;> rfl

theorem nextOrientation_valid (d : Direction) (n : Nat) : Valid (nextOrientation d n) := by
  unfold Valid
  rcases cases4 n with rfl | rfl | rfl | rfl | h
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · rw [nextOrientation_unknown d h]
    cases d <;> decide

/-- `ccw` undoes `cw`, and `cw` undoes `ccw`, on every valid orientation. -/
theorem step_opposite (d : Direction) {n : Nat} (h : Valid n) :
    nextOrientation d.opposite (nextOrientation d n) = n := by
  rcases cases_lt4 h with rfl | rfl | rfl | rfl <;> cases d <;> rfl

/-- Four steps in the same direction are the identity on valid orientations. -/
theorem step_four (d : Direction) {n : Nat} (h : Valid n) :
    nextOrientation d (nextOrientation d (nextOrientation d (nextOrientation d n))) = n := by
  rcases cases_lt4 h with rfl | rfl | rfl | rfl <;> cases d <;> rfl

/-- Every step is a real quarter turn: no orientation is a fixed point. -/
theorem step_ne (d : Direction) (n : Nat) : nextOrientation d n ≠ n := by
  rcases cases4 n with rfl | rfl | rfl | rfl | h
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · rw [nextOrientation_unknown d h]
    have := nextOrientation_valid d 0
    unfold Valid at this
    omega

/-! ## The `DISPLAYCONFIG_ROTATION` mapping -/

/-- Unknown raw rotations (0 and anything above 4) read as the default. -/
theorem fromDisplayConfig_unknown {r : Nat} (h : r = 0 ∨ 5 ≤ r) :
    fromDisplayConfig r = 0 := by
  rcases h with rfl | h
  · rfl
  · obtain ⟨m, rfl⟩ := Nat.exists_eq_add_of_le' h
    rfl

/-- Unknown orientations write as the identity rotation. -/
theorem toDisplayConfig_unknown {o : Nat} (h : 4 ≤ o) : toDisplayConfig o = 1 := by
  obtain ⟨m, rfl⟩ := Nat.exists_eq_add_of_le' h
  rfl

theorem toDisplayConfig_fromDisplayConfig {r : Nat} (h1 : 1 ≤ r) (h2 : r ≤ 4) :
    toDisplayConfig (fromDisplayConfig r) = r := by
  rcases cases_1to4 h1 h2 with rfl | rfl | rfl | rfl <;> rfl

theorem fromDisplayConfig_toDisplayConfig {o : Nat} (h : Valid o) :
    fromDisplayConfig (toDisplayConfig o) = o := by
  rcases cases_lt4 h with rfl | rfl | rfl | rfl <;> rfl

theorem fromDisplayConfig_valid (r : Nat) : Valid (fromDisplayConfig r) := by
  unfold Valid
  rcases cases4 r with rfl | rfl | rfl | rfl | h
  · decide
  · decide
  · decide
  · decide
  · rcases Nat.lt_or_ge r 5 with h5 | h5
    · have : r = 4 := by omega
      subst this
      decide
    · rw [fromDisplayConfig_unknown (Or.inr h5)]
      decide

theorem toDisplayConfig_range {o : Nat} (h : Valid o) :
    1 ≤ toDisplayConfig o ∧ toDisplayConfig o ≤ 4 := by
  rcases cases_lt4 h with rfl | rfl | rfl | rfl <;> decide

/-- The mapping is injective on the valid values, hence a bijection onto 1..4. -/
theorem toDisplayConfig_injective {a b : Nat} (ha : Valid a) (hb : Valid b)
    (h : toDisplayConfig a = toDisplayConfig b) : a = b := by
  have := congrArg fromDisplayConfig h
  rwa [fromDisplayConfig_toDisplayConfig ha, fromDisplayConfig_toDisplayConfig hb] at this

/-! ## The `SetDisplayConfig` step -/

/-- Whatever the raw value was, a step writes a rotation in 1..4. -/
theorem rotationStep_range (d : Direction) (r : Nat) :
    1 ≤ rotationStep d r ∧ rotationStep d r ≤ 4 :=
  toDisplayConfig_range (nextOrientation_valid d _)

/-- An unset or unknown raw rotation steps like `IDENTITY`. -/
theorem rotationStep_unknown (d : Direction) {r : Nat} (h : r = 0 ∨ 5 ≤ r) :
    rotationStep d r = rotationStep d 1 := by
  unfold rotationStep
  rw [fromDisplayConfig_unknown h]
  rfl

/-- Four steps in one direction return to the starting rotation. -/
theorem rotationStep_four (d : Direction) {r : Nat} (h1 : 1 ≤ r) (h2 : r ≤ 4) :
    rotationStep d (rotationStep d (rotationStep d (rotationStep d r))) = r := by
  rcases cases_1to4 h1 h2 with rfl | rfl | rfl | rfl <;> cases d <;> rfl

/-- Two opposite steps cancel. -/
theorem rotationStep_opposite (d : Direction) {r : Nat} (h1 : 1 ≤ r) (h2 : r ≤ 4) :
    rotationStep d.opposite (rotationStep d r) = r := by
  rcases cases_1to4 h1 h2 with rfl | rfl | rfl | rfl <;> cases d <;> rfl

/-- The same on a whole path: the write touches only `rotation`. -/
theorem applyStep_rest {α : Type} (d : Direction) (p : Path α) :
    (applyStep d p).rest = p.rest := rfl

theorem applyStep_four {α : Type} (d : Direction) (p : Path α) (h1 : 1 ≤ p.rotation)
    (h2 : p.rotation ≤ 4) :
    applyStep d (applyStep d (applyStep d (applyStep d p))) = p := by
  cases p with
  | mk rot rest =>
    simp only [applyStep] at *
    rw [rotationStep_four d h1 h2]

theorem applyStep_opposite {α : Type} (d : Direction) (p : Path α) (h1 : 1 ≤ p.rotation)
    (h2 : p.rotation ≤ 4) : applyStep d.opposite (applyStep d p) = p := by
  cases p with
  | mk rot rest =>
    simp only [applyStep] at *
    rw [rotationStep_opposite d h1 h2]

/-! ## Swapping width and height -/

theorem isPortrait_unknown {n : Nat} (h : 4 ≤ n) : isPortrait n = false := by
  simp only [isPortrait, Bool.or_eq_false_iff, beq_eq_false_iff_ne]
  omega

/-- On valid orientations the dimensions swap exactly when the parity of the
orientation changes. -/
theorem swapsDimensions_iff {a b : Nat} (ha : Valid a) (hb : Valid b) :
    swapsDimensions a b = true ↔ a % 2 ≠ b % 2 := by
  rcases cases_lt4 ha with rfl | rfl | rfl | rfl <;>
    rcases cases_lt4 hb with rfl | rfl | rfl | rfl <;> decide

/-- The fallback path always swaps: every step is a quarter turn, from any
starting value, valid or not. -/
theorem swapsDimensions_step (d : Direction) (n : Nat) :
    swapsDimensions n (nextOrientation d n) = true := by
  rcases cases4 n with rfl | rfl | rfl | rfl | h
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · cases d <;> decide
  · have e := isPortrait_unknown h
    rw [nextOrientation_unknown d h]
    simp only [swapsDimensions, e]
    cases d <;> decide

/-! ## Hotkeys -/

theorem directionForHotkey_cw : directionForHotkey 1 = some .cw := rfl
theorem directionForHotkey_ccw : directionForHotkey 2 = some .ccw := rfl

/-- Only the two registered ids map to a direction. -/
theorem directionForHotkey_none {id : Int} (h1 : id ≠ 1) (h2 : id ≠ 2) :
    directionForHotkey id = none := by
  unfold directionForHotkey
  split <;> simp_all

end Formal.Orientation
