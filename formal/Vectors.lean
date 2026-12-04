import Formal

/-!
# Conformance vectors

`lake exe vectors [DIR]` writes the outputs of the Lean definitions as JSON to
`DIR` (default `vectors`), one vector per line, for `src/lean_vectors.zig` to
compare `src/logic.zig` against (it is run by `zig build test-logic`).

* `orientation.json`: `Formal/Orientation.lean`;
* `monitor.json`: `Formal/Monitor.lean`.
-/

open Formal

namespace Json

def str (s : String) : String := "\"" ++ s ++ "\""
def bool (b : Bool) : String := if b then "true" else "false"
def nat (n : Nat) : String := toString n
def int (i : Int) : String := toString i
def list (xs : List String) : String := "[" ++ ", ".intercalate xs ++ "]"
def obj (kvs : List (String × String)) : String :=
  "{" ++ ", ".intercalate (kvs.map fun (k, v) => str k ++ ": " ++ v) ++ "}"
def opt (o : Option String) : String := o.getD "null"

/-- A document: a header object, then one entry per line in each array. -/
def doc (source : String) (arrays : List (String × List String)) : String :=
  let parts := arrays.map fun (k, items) =>
    str k ++ ": [\n" ++ ",\n".intercalate items ++ "\n]"
  "{" ++ str "source" ++ ": " ++ str source ++ ",\n" ++ ",\n".intercalate parts ++ "\n}\n"

end Json

/-! ## Orientation -/

namespace OrientationVectors

open Orientation

def dir : Direction → String
  | .cw => "cw"
  | .ccw => "ccw"

def directions : List Direction := [.cw, .ccw]

/-- Raw values: every one the OS can sensibly send, one past each end, and the
largest `u32`. -/
def raws : List Nat := List.range 8 ++ [0xFFFFFFFF]

def nextEntries : List String :=
  directions.flatMap fun d => raws.map fun o =>
    Json.obj [("dir", Json.str (dir d)), ("from", Json.nat o), ("to", Json.nat (nextOrientation d o))]

def fromEntries : List String :=
  raws.map fun r => Json.obj [("raw", Json.nat r), ("dmdo", Json.nat (fromDisplayConfig r))]

def toEntries : List String :=
  raws.map fun o => Json.obj [("dmdo", Json.nat o), ("raw", Json.nat (toDisplayConfig o))]

def stepEntries : List String :=
  directions.flatMap fun d => raws.map fun r =>
    Json.obj [("dir", Json.str (dir d)), ("raw", Json.nat r), ("next_raw", Json.nat (rotationStep d r))]

def swapEntries : List String :=
  raws.flatMap fun a => raws.map fun b =>
    Json.obj [("from", Json.nat a), ("to", Json.nat b), ("swap", Json.bool (swapsDimensions a b))]

def hotkeyEntries : List String :=
  [-1, 0, 1, 2, 3, 100, 2147483647, -2147483648].map fun (id : Int) =>
    Json.obj [("id", Json.int id), ("dir", Json.opt ((directionForHotkey id).map (Json.str ∘ dir)))]

def document : String :=
  Json.doc "formal/Formal/Orientation.lean"
    [("next_orientation", nextEntries), ("from_displayconfig", fromEntries),
      ("to_displayconfig", toEntries), ("rotation_step", stepEntries),
      ("swaps_dimensions", swapEntries), ("hotkey", hotkeyEntries)]

end OrientationVectors

/-! ## Monitor selection -/

namespace MonitorVectors

open Monitor

def rect (r : Rect) : String :=
  Json.list [Json.int r.left, Json.int r.top, Json.int r.right, Json.int r.bottom]

def point (p : Point) : String := Json.list [Json.int p.x, Json.int p.y]

def R (l t r b : Int) : Option Rect := some ⟨l, t, r, b⟩

structure SelectCase where
  name : String
  rects : List (Option Rect)
  point : Point

/-- Hand-picked layouts: edges, negative coordinates, overlaps, skipped paths. -/
def handCases : List SelectCase := [
  ⟨"single monitor, inside", [R 0 0 1920 1080], ⟨960, 540⟩⟩,
  ⟨"two side by side, second", [R 0 0 1920 1080, R 1920 0 3840 1080], ⟨2000, 10⟩⟩,
  ⟨"shared edge belongs to the right monitor", [R 0 0 1920 1080, R 1920 0 3840 1080], ⟨1920, 10⟩⟩,
  ⟨"last column of the left monitor", [R 0 0 1920 1080, R 1920 0 3840 1080], ⟨1919, 10⟩⟩,
  ⟨"bottom edge belongs to the monitor below", [R 0 0 1920 1080, R 0 1080 1920 2160], ⟨5, 1080⟩⟩,
  ⟨"left monitor at negative x", [R 0 0 1920 1080, R (-1920) 0 0 1080], ⟨-1, 0⟩⟩,
  ⟨"negative x, left edge inclusive", [R 0 0 1920 1080, R (-1920) 0 0 1080], ⟨-1920, 0⟩⟩,
  ⟨"negative x, just outside", [R 0 0 1920 1080, R (-1920) 0 0 1080], ⟨-1921, 0⟩⟩,
  ⟨"monitor above at negative y", [R 0 0 1920 1080, R 0 (-1080) 1920 0], ⟨100, -500⟩⟩,
  ⟨"portrait monitor beside landscape", [R 0 0 1920 1080, R 1920 (-420) 3000 1500], ⟨2500, 1400⟩⟩,
  ⟨"overlap: first match wins", [R 0 0 1000 1000, R 500 500 1500 1500], ⟨700, 700⟩⟩,
  ⟨"overlap: second only outside the first", [R 0 0 1000 1000, R 500 500 1500 1500], ⟨1200, 1200⟩⟩,
  ⟨"overlap: duplicate rects", [none, R 0 0 10 10, R 0 0 10 10], ⟨3, 3⟩⟩,
  ⟨"skipped path never matches", [none, R 0 0 100 100], ⟨1, 1⟩⟩,
  ⟨"no match falls back to 0", [R 0 0 100 100, R 100 0 200 100], ⟨5000, 5000⟩⟩,
  ⟨"no match falls back to 0 even when path 0 is skipped", [none, R 100 0 200 100], ⟨-5, -5⟩⟩,
  ⟨"all skipped", [none, none], ⟨0, 0⟩⟩,
  ⟨"empty list", [], ⟨0, 0⟩⟩,
  ⟨"zero-sized monitor contains nothing", [R 0 0 0 0, R 0 0 10 10], ⟨0, 0⟩⟩,
  ⟨"inverted monitor contains nothing", [R 10 10 0 0, R 0 0 20 20], ⟨5, 5⟩⟩,
  ⟨"three monitors, middle at origin", [R (-1280) 0 0 1024, R 0 0 1920 1080, R 1920 0 3840 1080], ⟨3839, 1079⟩⟩,
  ⟨"hit point origin (no foreground window)", [R (-1920) 0 0 1080, R 0 0 1920 1080], origin⟩]

/-- A 64-bit LCG (Knuth's MMIX constants): the same stream every run. -/
def lcg (x : Nat) : Nat := (x * 6364136223846793005 + 1442695040888963407) % 18446744073709551616

/-- `n` pseudo-random values in `[lo, lo + span)`, and the state after them. -/
def draws (seed n : Nat) (lo : Int) (span : Nat) : List Int × Nat := Id.run do
  let mut x := seed
  let mut out := []
  for _ in [0:n] do
    x := lcg x
    out := out ++ [lo + ((x / 8589934592) % span : Nat)]
  return (out, x)

/-- Random layouts on a small grid, so that shared edges, overlaps, negative
coordinates and skipped paths are all common. -/
def randomCases : List SelectCase := Id.run do
  let mut x := 20240607
  let mut out := []
  for k in [0:400] do
    let (c, x1) := draws x 1 0 7
    let n := (c.headD 0).toNat
    let mut rs : List (Option Rect) := []
    x := x1
    for _ in [0:n] do
      let (v, x2) := draws x 5 0 10
      x := x2
      match v with
      | [skip, l, t, w, h] =>
        if skip.toNat % 5 == 0 then rs := rs ++ [none]
        else rs := rs ++ [R (l - 4) (t - 4) (l - 4 + (w - 1)) (t - 4 + (h - 1))]
      | _ => pure ()
    let (pv, x3) := draws x 2 0 10
    x := x3
    out := out ++ [⟨s!"random {k}", rs, ⟨pv.headD 0 - 2, (pv.getD 1 0) - 2⟩⟩]
  return out

def selectEntries : List String :=
  (handCases ++ randomCases).map fun c =>
    Json.obj [("name", Json.str c.name), ("rects", Json.list (c.rects.map fun r => Json.opt (r.map rect))),
      ("point", point c.point), ("index", Json.nat (selectPath c.rects c.point))]

def windowRects : List Rect := [
  ⟨0, 0, 100, 80⟩, ⟨0, 0, 3, 3⟩, ⟨-1920, 0, 0, 1080⟩, ⟨-5, -5, 0, 0⟩, ⟨10, 10, 10, 10⟩,
  ⟨-2147483648, 0, 2147483647, 0⟩, ⟨100, 100, 41, 31⟩, ⟨-1, -1, 1, 1⟩]

def centerEntries : List String :=
  windowRects.map fun r => Json.obj [("rect", rect r), ("center", point (windowCenter r))]

def hitEntries : List String :=
  (windowRects.map some ++ [none]).map fun (r : Option Rect) =>
    Json.obj [("rect", Json.opt (r.map rect)), ("point", point (hitPoint r))]

def containsEntries : List String :=
  let rs : List Rect := [⟨10, 20, 30, 60⟩, ⟨-5, -5, 5, 5⟩, ⟨5, 5, 5, 9⟩, ⟨9, 0, 1, 9⟩]
  let ps : List Point := [⟨10, 20⟩, ⟨29, 59⟩, ⟨30, 59⟩, ⟨29, 60⟩, ⟨9, 20⟩, ⟨10, 19⟩, ⟨-5, -5⟩,
    ⟨4, 4⟩, ⟨5, 5⟩, ⟨-6, 0⟩, ⟨5, 6⟩, ⟨5, 5⟩]
  rs.flatMap fun r => ps.map fun p =>
    Json.obj [("rect", rect r), ("point", point p), ("result", Json.bool (r.contains p))]

def desktopEntries : List String :=
  [((0 : Int), (0 : Int), 1920, 1080), (-1920, 100, 1920, 1080), (1920, -420, 1080, 1920), (5, 5, 0, 10),
    (2147483647, -2147483648, 4294967295, 1)].map fun (x, y, w, h) =>
    Json.obj [("x", Json.int x), ("y", Json.int y), ("width", Json.nat w), ("height", Json.nat h),
      ("rect", rect (desktopRect x y w h))]

def pathRectEntries : List String :=
  let sources : List (Option SourceMode) := [none, some ⟨-1920, 100, 1920, 1080⟩, some ⟨0, 0, 2560, 1440⟩]
  let targets : List (Option Size) := [none, some ⟨1080, 1920⟩]
  let flags : List Nat := [0, 1, 2, 3, 0xFFFFFFFE, 0xFFFFFFFF]
  flags.flatMap fun f => sources.flatMap fun s => targets.map fun t =>
    Json.obj [("flags", Json.nat f),
      ("source", Json.opt (s.map fun s => Json.list [Json.int s.x, Json.int s.y, Json.nat s.width, Json.nat s.height])),
      ("target", Json.opt (t.map fun t => Json.list [Json.nat t.width, Json.nat t.height])),
      ("rect", Json.opt ((pathRect f s t).map rect))]

def modeIndexEntries : List String :=
  [((0 : Nat), (1 : Nat)), (3, 4), (4, 4), (0, 0), (0xFFFFFFFF, 10), (0xFFFFFFFF, 0xFFFFFFFF), (7, 100)].map
    fun (i, c) =>
      Json.obj [("idx", Json.nat i), ("count", Json.nat c), ("result", Json.opt ((modeIndex i c).map Json.nat))]

def document : String :=
  Json.doc "formal/Formal/Monitor.lean"
    [("window_center", centerEntries), ("hit_point", hitEntries), ("contains", containsEntries),
      ("desktop_rect", desktopEntries), ("path_rect", pathRectEntries), ("mode_index", modeIndexEntries),
      ("select_path", selectEntries)]

end MonitorVectors

def main (args : List String) : IO Unit := do
  let dir : System.FilePath := args.headD "vectors"
  IO.FS.createDirAll dir
  for (name, text) in [("orientation.json", OrientationVectors.document),
      ("monitor.json", MonitorVectors.document)] do
    IO.FS.writeFile (dir / name) text
    IO.println s!"wrote {dir / name}"
