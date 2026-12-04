/-!
# Choosing the monitor to rotate

A model of the geometry in `src/logic.zig`:

* `Rect.contains` is `logic.contains` (left/top inclusive, right/bottom
  exclusive);
* `windowCenter` / `hitPoint` are `logic.windowCenter` / `logic.hitPoint`;
* `desktopRect`, `pathRect`, `modeIndex` are `logic.desktopRect`,
  `logic.pathRect`, `logic.modeIndex`;
* `firstMatch` / `selectPath` are `logic.selectPath` (the loop returns the
  index of the first rectangle that contains the point, else 0).

Coordinates are `Int` here and `i64` in Zig, where no value that Win32 can
produce overflows; sizes and flags are `Nat` for the `u32`s of Zig.
-/

namespace Formal.Monitor

structure Point where
  x : Int
  y : Int
  deriving DecidableEq, Repr

structure Rect where
  left : Int
  top : Int
  right : Int
  bottom : Int
  deriving DecidableEq, Repr

/-- `logic.contains`. -/
def Rect.contains (r : Rect) (p : Point) : Bool :=
  decide (r.left ≤ p.x) && decide (p.x < r.right) && decide (r.top ≤ p.y) && decide (p.y < r.bottom)

/-- `logic.origin`. -/
def origin : Point := ⟨0, 0⟩

/-- `logic.windowCenter`: `@divTrunc` is `Int.tdiv`. -/
def windowCenter (r : Rect) : Point :=
  ⟨r.left + Int.tdiv (r.right - r.left) 2, r.top + Int.tdiv (r.bottom - r.top) 2⟩

/-- `logic.hitPoint`. -/
def hitPoint : Option Rect → Point
  | some r => windowCenter r
  | none => origin

/-- `logic.desktopRect`. -/
def desktopRect (x y : Int) (w h : Nat) : Rect := ⟨x, y, x + w, y + h⟩

structure SourceMode where
  x : Int
  y : Int
  width : Nat
  height : Nat

structure Size where
  width : Nat
  height : Nat

/-- `DISPLAYCONFIG_PATH_ACTIVE`. -/
def pathActive : Nat := 1

/-- `logic.pathRect`. -/
def pathRect (flags : Nat) (source : Option SourceMode) (target : Option Size) : Option Rect :=
  if flags &&& pathActive == 0 then none
  else
    match source with
    | none => none
    | some s =>
      let size : Size := target.getD ⟨s.width, s.height⟩
      some (desktopRect s.x s.y size.width size.height)

/-- `logic.mode_idx_invalid`. -/
def modeIdxInvalid : Nat := 0xFFFFFFFF

/-- `logic.modeIndex`. -/
def modeIndex (idx count : Nat) : Option Nat :=
  if idx ≥ count ∨ idx = modeIdxInvalid then none else some idx

/-- The index of the first entry that is a rectangle containing `p`. -/
def firstMatch (p : Point) : List (Option Rect) → Option Nat
  | [] => none
  | none :: rs => (firstMatch p rs).map (· + 1)
  | some r :: rs => if r.contains p then some 0 else (firstMatch p rs).map (· + 1)

/-- `logic.selectPath`: the first match, else path 0. -/
def selectPath (rs : List (Option Rect)) (p : Point) : Nat := (firstMatch p rs).getD 0

/-! ## `contains` -/

theorem contains_iff (r : Rect) (p : Point) :
    r.contains p = true ↔ r.left ≤ p.x ∧ p.x < r.right ∧ r.top ≤ p.y ∧ p.y < r.bottom := by
  simp [Rect.contains, and_assoc]

/-- The right edge is outside. -/
theorem not_contains_right (r : Rect) (y : Int) : r.contains ⟨r.right, y⟩ = false := by
  simp [Rect.contains]

/-- The bottom edge is outside. -/
theorem not_contains_bottom (r : Rect) (x : Int) : r.contains ⟨x, r.bottom⟩ = false := by
  simp [Rect.contains]

/-- The top-left corner is inside as soon as the rectangle is not empty. -/
theorem contains_corner {r : Rect} (hx : r.left < r.right) (hy : r.top < r.bottom) :
    r.contains ⟨r.left, r.top⟩ = true := by
  simp [Rect.contains, hx, hy]

/-- An empty or inverted rectangle contains nothing. -/
theorem not_contains_empty {r : Rect} (h : r.right ≤ r.left ∨ r.bottom ≤ r.top) (p : Point) :
    r.contains p = false := by
  cases hc : r.contains p
  · rfl
  · rw [contains_iff] at hc
    omega

/-! ## Window center -/

theorem tdiv_two_of_nonneg {a : Int} (h : 0 ≤ a) : Int.tdiv a 2 = a / 2 :=
  Int.tdiv_eq_ediv_of_nonneg h

/-- The center of a non-empty window lies inside the window, so it hits the
monitor that the window is mostly on. -/
theorem windowCenter_contains {r : Rect} (hx : r.left < r.right) (hy : r.top < r.bottom) :
    r.contains (windowCenter r) = true := by
  rw [contains_iff]
  have hx' := tdiv_two_of_nonneg (a := r.right - r.left) (by omega)
  have hy' := tdiv_two_of_nonneg (a := r.bottom - r.top) (by omega)
  simp only [windowCenter, hx', hy']
  omega

theorem hitPoint_none : hitPoint none = origin := rfl

/-! ## Desktop rectangles -/

theorem desktopRect_contains (x y : Int) (w h : Nat) (p : Point) :
    (desktopRect x y w h).contains p = true ↔
      x ≤ p.x ∧ p.x < x + w ∧ y ≤ p.y ∧ p.y < y + h := by
  simp [desktopRect, contains_iff]

/-- A monitor without width or height contains nothing. -/
theorem desktopRect_empty (x y : Int) {w h : Nat} (hwh : w = 0 ∨ h = 0) (p : Point) :
    (desktopRect x y w h).contains p = false := by
  apply not_contains_empty
  simp only [desktopRect]
  omega

theorem pathRect_inactive {flags : Nat} (h : flags &&& pathActive = 0) (s : Option SourceMode)
    (t : Option Size) : pathRect flags s t = none := by
  simp [pathRect, h]

theorem pathRect_no_source {flags : Nat} (t : Option Size) : pathRect flags none t = none := by
  simp only [pathRect]
  split <;> rfl

/-- An active path with a source mode and no target mode is the source mode's
rectangle. -/
theorem pathRect_source_only {flags : Nat} (h : flags &&& pathActive ≠ 0) (s : SourceMode) :
    pathRect flags (some s) none = some (desktopRect s.x s.y s.width s.height) := by
  simp [pathRect, h]

/-- With a target mode the position is the source's and the size the target's. -/
theorem pathRect_target {flags : Nat} (h : flags &&& pathActive ≠ 0) (s : SourceMode)
    (t : Size) :
    pathRect flags (some s) (some t) = some (desktopRect s.x s.y t.width t.height) := by
  simp [pathRect, h]

theorem modeIndex_lt {idx count i : Nat} (h : modeIndex idx count = some i) :
    i < count ∧ i = idx := by
  unfold modeIndex at h
  split at h
  · simp at h
  · simp at h
    omega

/-! ## Choosing the path -/

/-- The first match is a rectangle that contains the point, with no earlier
match. -/
theorem firstMatch_some {p : Point} {rs : List (Option Rect)} {i : Nat}
    (h : firstMatch p rs = some i) :
    ∃ r, rs[i]? = some (some r) ∧ r.contains p = true ∧
      ∀ (j : Nat) (r' : Rect), j < i → rs[j]? = some (some r') → r'.contains p = false := by
  induction rs generalizing i with
  | nil => simp [firstMatch] at h
  | cons a rs ih =>
    cases a with
    | none =>
      simp only [firstMatch, Option.map_eq_some_iff] at h
      obtain ⟨k, hk, rfl⟩ := h
      obtain ⟨r, h1, h2, h3⟩ := ih hk
      refine ⟨r, by simpa using h1, h2, ?_⟩
      intro j r' hj hr'
      cases j with
      | zero => simp at hr'
      | succ j => exact h3 j r' (by omega) (by simpa using hr')
    | some r0 =>
      simp only [firstMatch] at h
      split at h
      · rename_i hc
        simp at h
        subst h
        exact ⟨r0, by simp, hc, by intro j r' hj; omega⟩
      · rename_i hc
        simp only [Option.map_eq_some_iff] at h
        obtain ⟨k, hk, rfl⟩ := h
        obtain ⟨r, h1, h2, h3⟩ := ih hk
        refine ⟨r, by simpa using h1, h2, ?_⟩
        intro j r' hj hr'
        cases j with
        | zero =>
          simp at hr'
          subst hr'
          simpa using hc
        | succ j => exact h3 j r' (by omega) (by simpa using hr')

/-- No match: every rectangle in the list misses the point. -/
theorem firstMatch_none {p : Point} {rs : List (Option Rect)}
    (h : firstMatch p rs = none) : ∀ (j : Nat) (r : Rect), rs[j]? = some (some r) → r.contains p = false := by
  induction rs with
  | nil => intro j r hr; simp at hr
  | cons a rs ih =>
    intro j r hr
    cases a with
    | none =>
      simp only [firstMatch, Option.map_eq_none_iff] at h
      cases j with
      | zero => simp at hr
      | succ j => exact ih h j r (by simpa using hr)
    | some r0 =>
      simp only [firstMatch] at h
      split at h
      · simp at h
      · rename_i hc
        simp only [Option.map_eq_none_iff] at h
        cases j with
        | zero =>
          simp at hr
          subst hr
          simpa using hc
        | succ j => exact ih h j r (by simpa using hr)

/-- If some rectangle contains the point, the result is a rectangle that
contains it. -/
theorem selectPath_contains {rs : List (Option Rect)} {p : Point} {i : Nat} {r : Rect}
    (hi : rs[i]? = some (some r)) (hc : r.contains p = true) :
    ∃ r', rs[selectPath rs p]? = some (some r') ∧ r'.contains p = true := by
  unfold selectPath
  cases hf : firstMatch p rs with
  | none => rw [firstMatch_none hf i r hi] at hc; simp at hc
  | some k =>
    obtain ⟨r', h1, h2, _⟩ := firstMatch_some hf
    exact ⟨r', by simpa using h1, h2⟩

/-- First match wins: the result is the least index whose rectangle contains
the point. -/
theorem selectPath_first {rs : List (Option Rect)} {p : Point} {i : Nat} {r : Rect}
    (hi : rs[i]? = some (some r)) (hc : r.contains p = true)
    (hbefore : ∀ (j : Nat) (r' : Rect), j < i → rs[j]? = some (some r') → r'.contains p = false) :
    selectPath rs p = i := by
  unfold selectPath
  cases hf : firstMatch p rs with
  | none => rw [firstMatch_none hf i r hi] at hc; simp at hc
  | some k =>
    obtain ⟨r', h1, h2, h3⟩ := firstMatch_some hf
    simp only [Option.getD_some]
    rcases Nat.lt_trichotomy k i with hk | hk | hk
    · have := hbefore k r' hk h1
      rw [this] at h2; simp at h2
    · exact hk
    · have := h3 i r hk hi
      rw [this] at hc; simp at hc

/-- The result is the first match, so nothing before it contains the point. -/
theorem selectPath_no_earlier {rs : List (Option Rect)} {p : Point} {i : Nat} {r : Rect}
    (hi : rs[i]? = some (some r)) (hc : r.contains p = true) :
    ∀ (j : Nat) (r' : Rect), j < selectPath rs p → rs[j]? = some (some r') → r'.contains p = false := by
  unfold selectPath at *
  cases hf : firstMatch p rs with
  | none => rw [firstMatch_none hf i r hi] at hc; simp at hc
  | some k =>
    obtain ⟨_, _, _, h3⟩ := firstMatch_some hf
    simpa using h3

/-- Nothing contains the point: the documented fallback, path 0. -/
theorem selectPath_fallback {rs : List (Option Rect)} {p : Point}
    (h : ∀ (j : Nat) (r : Rect), rs[j]? = some (some r) → r.contains p = false) : selectPath rs p = 0 := by
  unfold selectPath
  cases hf : firstMatch p rs with
  | none => rfl
  | some k =>
    obtain ⟨r, h1, h2, _⟩ := firstMatch_some hf
    rw [h k r h1] at h2
    simp at h2

/-- The result is a valid index whenever there is at least one path. -/
theorem selectPath_lt {rs : List (Option Rect)} (hne : rs ≠ []) (p : Point) :
    selectPath rs p < rs.length := by
  unfold selectPath
  cases hf : firstMatch p rs with
  | none =>
    simp only [Option.getD_none]
    cases rs with
    | nil => exact absurd rfl hne
    | cons _ _ => simp
  | some k =>
    obtain ⟨r, h1, _, _⟩ := firstMatch_some hf
    have := (List.getElem?_eq_some_iff.mp h1).1
    simpa using this

/-- Two monitors side by side: the shared edge belongs to the right one. -/
theorem selectPath_shared_edge {r1 r2 : Rect} {y : Int} (hedge : r1.right = r2.left)
    (hy1 : r2.top ≤ y) (hy2 : y < r2.bottom) (hx : r2.left < r2.right) :
    selectPath [some r1, some r2] ⟨r2.left, y⟩ = 1 := by
  have h1 : r1.contains ⟨r2.left, y⟩ = false := by
    simp [Rect.contains, hedge]
  have h2 : r2.contains ⟨r2.left, y⟩ = true := by
    simp [Rect.contains, hx, hy1, hy2]
  simp [selectPath, firstMatch, h1, h2]

end Formal.Monitor
